import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/data.dart';
import 'helpers/fake_api.dart';

Finder menuItem(String label) => find.descendant(of: find.byType(NavigationRail), matching: find.text(label));

void main() {
  group('menú lateral según el rol', () {
    for (final entry in {
      'ADMIN': ['Inicio', 'Clientes', 'Vehículos', 'Citas', 'Órdenes', 'Inventario'],
      'RECEPTIONIST': ['Inicio', 'Clientes', 'Vehículos', 'Citas', 'Órdenes'],
      'MECHANIC': ['Inicio', 'Clientes', 'Vehículos', 'Mis órdenes'],
    }.entries) {
      testWidgets('test_el_rol_${entry.key}_ve_solo_sus_opciones', (tester) async {
        useDesktopWindow(tester);
        await pumpAppSignedIn(tester, FakeApi(role: entry.key));

        for (final label in entry.value) {
          expect(menuItem(label), findsOneWidget, reason: '$label debe aparecer para ${entry.key}');
        }
        // La administración ya no va en el menú lateral sino en el menú de la cuenta.
        for (final label in ['Usuarios', 'Reportes', 'Configuración', 'Términos y privacidad', 'Bitácora']) {
          expect(menuItem(label), findsNothing, reason: '$label no debe estar en el menú lateral');
        }
        await tester.tap(find.byTooltip('Opciones de la cuenta'));
        await tester.pumpAndSettle();
        for (final label in ['Usuarios', 'Reportes', 'Configuración', 'Términos y privacidad', 'Bitácora']) {
          expect(find.descendant(of: find.byType(PopupMenuItem<String>), matching: find.text(label)),
              entry.key == 'ADMIN' ? findsOneWidget : findsNothing,
              reason: '$label en el menú de la cuenta para ${entry.key}');
        }
        if (entry.key == 'MECHANIC') {
          expect(menuItem('Citas'), findsNothing);
          expect(menuItem('Órdenes'), findsNothing);
        } else {
          expect(menuItem('Mis órdenes'), findsNothing);
        }
      });
    }
  });

  testWidgets('test_cerrar_sesion_pide_confirmacion_y_cancelar_conserva_la_sesion', (tester) async {
    useDesktopWindow(tester);
    await pumpAppSignedIn(tester, FakeApi());

    await hoverMenu(tester);
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.text('¿Seguro que quieres cerrar sesión?'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancelar'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('saludo')), findsOneWidget);
  });

  testWidgets('test_confirmar_cierra_la_sesion_y_vuelve_al_acceso', (tester) async {
    useDesktopWindow(tester);
    await pumpAppSignedIn(tester, FakeApi());

    await hoverMenu(tester);
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirmar'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, 'Usuario o correo'), findsOneWidget);
    expect(find.byKey(const ValueKey('saludo')), findsNothing);
  });

  testWidgets('test_el_menu_arranca_pequeno_se_despliega_con_el_mouse_y_vuelve_a_achicarse', (tester) async {
    useDesktopWindow(tester);
    await pumpAppSignedIn(tester, FakeApi());

    expect(tester.getSize(find.byType(NavigationRail)).width, closeTo(72, 1), reason: 'en reposo solo muestra íconos');

    final gesture = await hoverMenu(tester);
    // El ancho mínimo desplegado es 280; con la fuente de pruebas (Ahem, más ancha que la real) puede ser un poco mayor.
    expect(tester.getSize(find.byType(NavigationRail)).width, greaterThanOrEqualTo(279), reason: 'con el mouse encima se despliega');

    await gesture.moveTo(const Offset(900, 400));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(NavigationRail)).width, closeTo(72, 1), reason: 'al salir el mouse se achica');
  });

  testWidgets('test_el_boton_del_menu_lo_deja_fijo_desplegado', (tester) async {
    useDesktopWindow(tester);
    await pumpAppSignedIn(tester, FakeApi());

    await tester.tap(find.byTooltip('Dejar el menú fijo'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(NavigationRail)).width, greaterThanOrEqualTo(279));

    await tester.tap(find.byTooltip('Soltar el menú'));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(NavigationRail)).width, closeTo(72, 1));
  });

  testWidgets('test_los_accesos_directos_de_inicio_llevan_a_la_seccion', (tester) async {
    useDesktopWindow(tester);
    await pumpAppSignedIn(tester, FakeApi());

    await tester.tap(find.byKey(const ValueKey('atajo-clients')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('saludo')), findsNothing);
  });
}
