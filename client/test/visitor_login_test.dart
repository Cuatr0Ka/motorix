import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motorix_client/providers/session_provider.dart';
import 'package:motorix_client/screens/login_screen.dart';
import 'package:motorix_client/services/auth_service.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_api.dart';

Future<SessionProvider> montar(WidgetTester tester, FakeApi api, {required bool showDemo}) async {
  useDesktopWindow(tester);
  final sesion = SessionProvider(api.client, AuthService(api.client));
  await tester.pumpWidget(
    ChangeNotifierProvider<SessionProvider>.value(
      value: sesion,
      child: MaterialApp(home: LoginScreen(showDemo: showDemo)),
    ),
  );
  return sesion;
}

void main() {
  group('acceso de visita en el login', () {
    testWidgets('test_con_el_enlace_del_cartel_se_muestran_los_dos_botones_de_visita', (tester) async {
      await montar(tester, FakeApi(), showDemo: true);

      expect(find.byKey(const ValueKey('probar-recepcion')), findsOneWidget);
      expect(find.byKey(const ValueKey('probar-mecanico')), findsOneWidget);
    });

    testWidgets('test_sin_el_enlace_del_cartel_no_se_muestran_los_botones', (tester) async {
      await montar(tester, FakeApi(), showDemo: false);

      expect(find.byKey(const ValueKey('probar-recepcion')), findsNothing);
      expect(find.byKey(const ValueKey('probar-mecanico')), findsNothing);
    });

    testWidgets('test_probar_como_mecanico_pide_la_sesion_de_visita_y_entra', (tester) async {
      final api = FakeApi(
        role: 'MECHANIC',
        handler: (r) => r.method == 'POST' && r.path == '/auth/demo'
            ? ok({'token': 'token-visita', 'expiresIn': 28800, 'user': userJson('MECHANIC', username: 'visita-mecanico')})
            : null,
      );
      final sesion = await montar(tester, api, showDemo: true);

      await tester.ensureVisible(find.byKey(const ValueKey('probar-mecanico')));
      await tester.tap(find.byKey(const ValueKey('probar-mecanico')));
      await tester.pumpAndSettle();

      final peticion = api.requests.firstWhere((r) => r.path == '/auth/demo');
      expect(peticion.body['role'], 'MECHANIC', reason: 'se pide la sesión del rol elegido');
      expect(sesion.isSignedIn, isTrue, reason: 'la persona entra sin escribir contraseña');
      expect(sesion.user?.username, 'visita-mecanico');
    });
  });
}
