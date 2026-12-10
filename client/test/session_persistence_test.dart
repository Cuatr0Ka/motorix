import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motorix_client/main.dart';
import 'package:motorix_client/providers/session_provider.dart';
import 'package:motorix_client/services/auth_service.dart';
import 'package:motorix_client/services/session_storage.dart';

import 'helpers/fake_api.dart';

/// Servidor simulado que reconoce la sesión guardada: `GET /auth/me` devuelve a la persona del rol.
FakeApi apiConSesion({String role = 'RECEPTIONIST', FakeHandler? extra}) => FakeApi(
      role: role,
      handler: (r) {
        final custom = extra?.call(r);
        if (custom != null) return custom;
        if (r.method == 'GET' && r.path == '/auth/me') return ok(userJson(role));
        return null;
      },
    );

SessionProvider crearSesion(FakeApi api, MemorySessionStorage storage, DateTime Function() reloj) =>
    SessionProvider(api.client, AuthService(api.client), null, storage, const Duration(minutes: 30), reloj);

void main() {
  final inicio = DateTime(2026, 12, 9, 10, 0);

  group('sesión guardada al recargar la página', () {
    test('test_iniciar_sesion_guarda_el_token_y_la_hora_de_actividad', () async {
      final storage = MemorySessionStorage();
      final sesion = crearSesion(apiConSesion(), storage, () => inicio);

      final ok = await sesion.login('usuario', 'Correcta2026');
      await Future<void>.delayed(Duration.zero);

      expect(ok, isTrue, reason: 'el inicio de sesión debe salir bien');
      expect(storage.session?.token, 'token-de-prueba', reason: 'el token debe quedar guardado');
      expect(storage.session?.lastActivity, inicio, reason: 'debe guardarse la hora del inicio de sesión');
    });

    test('test_recupera_la_sesion_guardada_con_actividad_reciente', () async {
      final storage = MemorySessionStorage(StoredSession(token: 'token-guardado', lastActivity: inicio));
      final api = apiConSesion();
      final sesion = crearSesion(api, storage, () => inicio.add(const Duration(minutes: 10)));

      await sesion.restore();

      expect(sesion.isSignedIn, isTrue, reason: 'con 10 minutos de inactividad la sesión se recupera');
      expect(sesion.user?.role.name, 'receptionist', reason: 'el rol viene del servidor');
      expect(sesion.isRestoring, isFalse, reason: 'al terminar ya no está en espera');
      expect(api.requests.where((r) => r.method == 'GET' && r.path == '/auth/me'), hasLength(1),
          reason: 'se valida la sesión con el servidor');
      expect(sesion.idleSoFar, const Duration(minutes: 10), reason: 'conserva el tiempo que ya llevaba sin actividad');
    });

    test('test_no_recupera_la_sesion_tras_mas_de_30_minutos_sin_actividad', () async {
      final storage = MemorySessionStorage(StoredSession(token: 'token-guardado', lastActivity: inicio));
      final api = apiConSesion();
      final sesion = crearSesion(api, storage, () => inicio.add(const Duration(minutes: 31)));

      await sesion.restore();

      expect(sesion.isSignedIn, isFalse, reason: 'pasaron más de 30 minutos');
      expect(sesion.notice, 'Tu sesión se cerró por inactividad. Inicia sesión de nuevo.');
      expect(storage.session, isNull, reason: 'el token vencido se borra');
      expect(api.requests, isEmpty, reason: 'ni siquiera se consulta al servidor');
    });

    test('test_si_el_servidor_rechaza_la_sesion_guardada_se_descarta_con_aviso', () async {
      final storage = MemorySessionStorage(StoredSession(token: 'token-guardado', lastActivity: inicio));
      final api = apiConSesion(
        extra: (r) => r.path == '/auth/me' ? failure(401, 'SESSION_INACTIVE', 'Tu sesión se cerró por inactividad.') : null,
      );
      final sesion = crearSesion(api, storage, () => inicio.add(const Duration(minutes: 5)));

      await sesion.restore();

      expect(sesion.isSignedIn, isFalse);
      expect(sesion.notice, 'Tu sesión se cerró por inactividad. Inicia sesión de nuevo.');
      expect(storage.session, isNull, reason: 'una sesión que el servidor no acepta se borra');
    });

    test('test_sin_sesion_guardada_muestra_el_acceso_sin_aviso', () async {
      final storage = MemorySessionStorage();
      final sesion = crearSesion(apiConSesion(), storage, () => inicio);

      await sesion.restore();

      expect(sesion.isSignedIn, isFalse);
      expect(sesion.notice, isNull);
    });

    test('test_cerrar_sesion_borra_lo_guardado', () async {
      final storage = MemorySessionStorage();
      final sesion = crearSesion(apiConSesion(), storage, () => inicio);
      await sesion.login('usuario', 'Correcta2026');
      await Future<void>.delayed(Duration.zero);

      sesion.logout();
      await Future<void>.delayed(Duration.zero);

      expect(storage.session, isNull, reason: 'al cerrar sesión no debe quedar token guardado');
    });

    test('test_la_actividad_actualiza_la_hora_guardada_como_maximo_cada_15_segundos', () async {
      final storage = MemorySessionStorage();
      var ahora = inicio;
      final sesion = crearSesion(apiConSesion(), storage, () => ahora);
      await sesion.login('usuario', 'Correcta2026');
      await Future<void>.delayed(Duration.zero);

      ahora = inicio.add(const Duration(seconds: 5));
      sesion.recordActivity();
      await Future<void>.delayed(Duration.zero);
      expect(storage.session?.lastActivity, inicio, reason: 'a los 5 s todavía no se vuelve a escribir');

      ahora = inicio.add(const Duration(seconds: 20));
      sesion.recordActivity();
      await Future<void>.delayed(Duration.zero);
      expect(storage.session?.lastActivity, ahora, reason: 'a los 20 s se actualiza la hora guardada');
    });

    testWidgets('test_al_recargar_la_pagina_con_sesion_guardada_entra_directo_a_la_aplicacion', (tester) async {
      useDesktopWindow(tester);
      final storage = MemorySessionStorage(StoredSession(token: 'token-guardado', lastActivity: DateTime.now()));

      await tester.pumpWidget(MotorixApp(apiClient: apiConSesion().client, useGoogleFonts: false, sessionStorage: storage));
      expect(find.byKey(const ValueKey('recuperando-sesion')), findsOneWidget, reason: 'mientras se recupera hay una espera');
      await tester.pumpAndSettle();

      expect(find.text('Iniciar sesión'), findsNothing, reason: 'no debe regresar al acceso');
      expect(find.text('Inicio'), findsWidgets, reason: 'se muestra la aplicación');
    });

    testWidgets('test_al_recargar_la_pagina_con_sesion_vencida_pide_iniciar_sesion_con_aviso', (tester) async {
      useDesktopWindow(tester);
      final storage = MemorySessionStorage(
        StoredSession(token: 'token-guardado', lastActivity: DateTime.now().subtract(const Duration(minutes: 45))),
      );

      await tester.pumpWidget(MotorixApp(apiClient: apiConSesion().client, useGoogleFonts: false, sessionStorage: storage));
      await tester.pumpAndSettle();

      expect(find.text('Iniciar sesión'), findsWidgets);
      expect(find.text('Tu sesión se cerró por inactividad. Inicia sesión de nuevo.'), findsOneWidget);
    });
  });
}
