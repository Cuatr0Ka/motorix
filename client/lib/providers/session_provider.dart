import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/terms.dart';
import '../models/user.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/session_storage.dart';
import '../services/terms_service.dart';

enum SessionStatus { signedOut, signingIn, signedIn }

/// Estado de la sesión. Con [storage] el token se guarda en el dispositivo y [restore] lo recupera al recargar la página,
/// siempre que no hayan pasado más de [inactivityLimit] sin actividad; sin [storage] (pruebas) el token vive solo en memoria.
class SessionProvider extends ChangeNotifier {
  SessionProvider(
    this._api,
    this._auth, [
    this._terms,
    this._storage,
    this.inactivityLimit = const Duration(minutes: 30),
    DateTime Function()? clock,
  ]) : _now = clock ?? DateTime.now {
    _api.onSessionExpired = _handleExpired;
    _api.onTermsRequired = _handleTermsRequired;
    _api.onSessionInactive = logoutInactive;
  }

  final ApiClient _api;
  final AuthService _auth;
  final TermsService? _terms;
  final SessionStorage? _storage;
  final DateTime Function() _now;

  /// Tiempo sin actividad tras el cual la sesión guardada ya no se recupera.
  final Duration inactivityLimit;

  /// Mínimo entre dos escrituras de la hora de actividad en el almacenamiento.
  static const _activityWriteEvery = Duration(seconds: 15);

  bool _restoring = false;
  DateTime? _lastActivity;
  DateTime? _lastActivityWrite;

  /// Se está recuperando la sesión guardada: se muestra una espera en lugar del acceso.
  bool get isRestoring => _restoring;

  /// Cuánto lleva la persona sin actividad (cero tras iniciar sesión).
  Duration get idleSoFar {
    final last = _lastActivity;
    if (last == null) return Duration.zero;
    final idle = _now().difference(last);
    return idle.isNegative ? Duration.zero : idle;
  }

  SessionStatus _status = SessionStatus.signedOut;
  AppUser? _user;
  String? _error;
  String? _notice;

  // Términos y condiciones (Sprint 7): mientras estén pendientes no se muestra la aplicación, solo su aceptación.
  bool _termsRequired = false;
  TermsDocument? _pendingTerms;
  String? _termsError;
  bool _termsBusy = false;

  /// La persona debe aceptar los términos vigentes antes de usar la aplicación.
  bool get termsPending => isSignedIn && _termsRequired;
  TermsDocument? get pendingTerms => _pendingTerms;
  String? get termsError => _termsError;
  bool get termsBusy => _termsBusy;

  SessionStatus get status => _status;
  AppUser? get user => _user;
  bool get isSignedIn => _status == SessionStatus.signedIn && _user != null;
  bool get isLoading => _status == SessionStatus.signingIn;

  /// Último error de inicio de sesión, listo para mostrar.
  String? get error => _error;

  /// Aviso informativo en la pantalla de acceso (por ejemplo, sesión vencida).
  String? get notice => _notice;

  /// Recupera la sesión guardada al abrir la aplicación o recargar la página. Si pasaron más de [inactivityLimit] sin
  /// actividad, o el servidor ya no la acepta, se descarta y se muestra el acceso con un aviso.
  Future<void> restore() async {
    final storage = _storage;
    if (storage == null) return;
    _restoring = true;
    try {
      final stored = await storage.read();
      if (stored == null) return;
      final idle = _now().difference(stored.lastActivity);
      if (idle > inactivityLimit) {
        await storage.clear();
        _notice = 'Tu sesión se cerró por inactividad. Inicia sesión de nuevo.';
        return;
      }
      _api.token = stored.token;
      try {
        _user = await _auth.me();
        await _checkTerms();
        _lastActivity = stored.lastActivity;
        _lastActivityWrite = stored.lastActivity;
        _status = SessionStatus.signedIn;
      } on ApiException catch (e) {
        _api.token = null;
        _user = null;
        // Sin conexión (status 0) se conserva lo guardado para reintentar al recargar; con cualquier otro error se descarta.
        if (e.status != 0) {
          await storage.clear();
          _notice = e.code == 'SESSION_INACTIVE'
              ? 'Tu sesión se cerró por inactividad. Inicia sesión de nuevo.'
              : 'Tu sesión expiró. Inicia sesión de nuevo.';
        }
      } catch (_) {
        _api.token = null;
        _user = null;
      }
    } finally {
      _restoring = false;
      notifyListeners();
    }
  }

  /// Registra actividad de la persona: actualiza la hora guardada (como máximo cada 15 segundos).
  void recordActivity() {
    if (!isSignedIn) return;
    final now = _now();
    _lastActivity = now;
    final storage = _storage;
    final lastWrite = _lastActivityWrite;
    if (storage == null || (lastWrite != null && now.difference(lastWrite) < _activityWriteEvery)) return;
    _lastActivityWrite = now;
    unawaited(storage.touch(now));
  }

  Future<bool> login(String identifier, String password) => _start(() => _auth.login(identifier, password));

  /// Entra como usuario de visita (rol «RECEPTIONIST» o «MECHANIC») sin escribir contraseña.
  Future<bool> loginAsVisitor(String role) => _start(() => _auth.demo(role));

  Future<bool> _start(Future<LoginResult> Function() request) async {
    _status = SessionStatus.signingIn;
    _error = null;
    _notice = null;
    notifyListeners();
    try {
      final result = await request();
      _api.token = result.token;
      _user = result.user;
      await _checkTerms();
      _lastActivity = _now();
      _lastActivityWrite = _lastActivity;
      final storage = _storage;
      if (storage != null) unawaited(storage.save(result.token, _lastActivity!));
      _status = SessionStatus.signedIn;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Ocurrió un error inesperado. Inténtalo de nuevo.';
    }
    _status = SessionStatus.signedOut;
    notifyListeners();
    return false;
  }

  void logout() {
    _clear();
    notifyListeners();
  }

  /// Actualiza los datos de la persona autenticada (por ejemplo, tras un cambio de rol).
  Future<void> refreshProfile() async {
    try {
      _user = await _auth.me();
      notifyListeners();
    } on ApiException {
      // Si la sesión ya no es válida, el cliente HTTP avisa mediante onSessionExpired.
    }
  }

  /// Consulta la versión vigente de los términos y marca si la persona debe aceptarla. Un error de red deja la
  /// aceptación como pendiente (con «Reintentar»): no se abre la aplicación sin comprobarlo.
  Future<void> _checkTerms() async {
    final terms = _terms;
    if (terms == null) return;
    _termsError = null;
    try {
      final current = await terms.current();
      _termsRequired = !current.accepted;
      _pendingTerms = current.accepted ? null : current;
    } on ApiException catch (e) {
      _termsRequired = true;
      _pendingTerms = null;
      _termsError = e.message;
    } catch (_) {
      _termsRequired = true;
      _pendingTerms = null;
      _termsError = 'No se pudo consultar los términos y condiciones.';
    }
  }

  /// Vuelve a consultar los términos (botón «Reintentar» de la pantalla de aceptación).
  Future<void> reloadTerms() async {
    _termsBusy = true;
    notifyListeners();
    await _checkTerms();
    _termsBusy = false;
    notifyListeners();
  }

  /// Acepta la versión pendiente y abre la aplicación. Si falla, conserva la pantalla con el error.
  Future<void> acceptTerms() async {
    final terms = _terms;
    final pending = _pendingTerms;
    if (terms == null || pending == null) return;
    _termsBusy = true;
    _termsError = null;
    notifyListeners();
    try {
      await terms.accept(pending.id);
      _termsRequired = false;
      _pendingTerms = null;
    } on ApiException catch (e) {
      _termsError = e.message;
      // 409: la versión cambió mientras se leía; se vuelve a cargar la vigente.
      if (e.code == 'TERMS_VERSION_OUTDATED') await _checkTerms();
    } catch (_) {
      _termsError = 'No se pudo registrar la aceptación. Inténtalo de nuevo.';
    }
    _termsBusy = false;
    notifyListeners();
  }

  /// Cierra la sesión por inactividad (a los 30 minutos sin actividad o cuando el servidor responde SESSION_INACTIVE).
  void logoutInactive() {
    if (!isSignedIn) return;
    _clear();
    _notice = 'Tu sesión se cerró por inactividad. Inicia sesión de nuevo.';
    notifyListeners();
  }

  /// Rechaza los términos: cierra la sesión con un aviso en el acceso.
  void rejectTerms() {
    _clear();
    _notice = 'Para usar Motorix debes aceptar los términos y condiciones.';
    notifyListeners();
  }

  /// Un 403 TERMS_NOT_ACCEPTED a mitad de sesión (se publicó una versión nueva): vuelve a pedir la aceptación.
  void _handleTermsRequired() {
    if (!isSignedIn || _termsRequired) return;
    _termsRequired = true;
    notifyListeners();
    reloadTerms();
  }

  void _handleExpired() {
    if (!isSignedIn) return;
    _clear();
    _notice = 'Tu sesión expiró o tu cuenta ya no está disponible. Inicia sesión de nuevo.';
    notifyListeners();
  }

  void _clear() {
    final storage = _storage;
    if (storage != null) unawaited(storage.clear());
    _lastActivity = null;
    _lastActivityWrite = null;
    _api.token = null;
    _user = null;
    _error = null;
    _notice = null;
    _termsRequired = false;
    _pendingTerms = null;
    _termsError = null;
    _termsBusy = false;
    _status = SessionStatus.signedOut;
  }
}
