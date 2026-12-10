import 'package:shared_preferences/shared_preferences.dart';

/// Sesión guardada en el dispositivo: el token y la hora de la última actividad de la persona.
class StoredSession {
  const StoredSession({required this.token, required this.lastActivity});

  final String token;
  final DateTime lastActivity;
}

/// Dónde se guarda la sesión para que recargar la página (o reabrir la aplicación) no obligue a iniciar sesión otra vez.
/// El token solo se conserva mientras no pasen 30 minutos sin actividad; después se descarta y se pide el acceso.
abstract class SessionStorage {
  Future<StoredSession?> read();

  Future<void> save(String token, DateTime lastActivity);

  /// Actualiza solo la hora de la última actividad.
  Future<void> touch(DateTime lastActivity);

  Future<void> clear();
}

/// Guarda la sesión con `shared_preferences` (en la web usa el almacenamiento local del navegador).
class PreferencesSessionStorage implements SessionStorage {
  static const _tokenKey = 'motorix.session.token';
  static const _activityKey = 'motorix.session.lastActivity';

  @override
  Future<StoredSession?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    final millis = prefs.getInt(_activityKey);
    if (token == null || token.isEmpty || millis == null) return null;
    return StoredSession(token: token, lastActivity: DateTime.fromMillisecondsSinceEpoch(millis));
  }

  @override
  Future<void> save(String token, DateTime lastActivity) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    await prefs.setInt(_activityKey, lastActivity.millisecondsSinceEpoch);
  }

  @override
  Future<void> touch(DateTime lastActivity) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_activityKey, lastActivity.millisecondsSinceEpoch);
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_activityKey);
  }
}

/// Almacenamiento en memoria: para pruebas.
class MemorySessionStorage implements SessionStorage {
  MemorySessionStorage([this.session]);

  StoredSession? session;

  @override
  Future<StoredSession?> read() async => session;

  @override
  Future<void> save(String token, DateTime lastActivity) async {
    session = StoredSession(token: token, lastActivity: lastActivity);
  }

  @override
  Future<void> touch(DateTime lastActivity) async {
    final current = session;
    if (current != null) session = StoredSession(token: current.token, lastActivity: lastActivity);
  }

  @override
  Future<void> clear() async {
    session = null;
  }
}
