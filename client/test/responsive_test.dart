import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motorix_client/main.dart';
import 'package:motorix_client/models/dashboard.dart';
import 'package:motorix_client/widgets/dashboard_charts.dart';

import 'helpers/data.dart';
import 'dashboard_test.dart' show dashboardHandler, dashboardJson;
import 'helpers/fake_api.dart';
import 'users_screens_test.dart' show usersHandler;

/// Pruebas de ventana angosta y de reducción de movimiento (docs/design-system.md §10 y §11).
FakeHandler allHandler() {
  final users = usersHandler();
  final orders = ordersHandler();
  return (r) => users(r) ?? orders(r);
}

void main() {
  for (final width in [760.0, 1000.0, 1400.0]) {
    testWidgets('test_las_secciones_se_muestran_sin_desbordes_con_una_ventana_de_${width.toInt()}_px', (tester) async {
      useDesktopWindow(tester, width: width, height: 700);
      await pumpAppSignedIn(tester, FakeApi(role: 'ADMIN', handler: allHandler()));

      for (final section in ['Clientes', 'Vehículos', 'Citas', 'Órdenes', 'Usuarios', 'Inicio']) {
        await openSection(tester, section);
        expect(tester.takeException(), isNull, reason: 'sin desbordes en "$section" a $width px');
      }
    });
  }

  testWidgets('test_los_formularios_caben_en_una_ventana_angosta_y_con_poca_altura', (tester) async {
    useDesktopWindow(tester, width: 760, height: 560);
    await pumpAppSignedIn(tester, FakeApi(role: 'ADMIN', handler: allHandler()));

    for (final (section, button) in [
      ('Clientes', 'Nuevo cliente'),
      ('Vehículos', 'Nuevo vehículo'),
      ('Citas', 'Nueva cita'),
      ('Órdenes', 'Nueva orden'),
      ('Usuarios', 'Nuevo usuario'),
    ]) {
      await openSection(tester, section);
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'formulario de "$section"');
      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancelar'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('test_los_detalles_de_cita_y_orden_caben_en_una_ventana_angosta', (tester) async {
    useDesktopWindow(tester, width: 760, height: 560);
    await pumpAppSignedIn(tester, FakeApi(role: 'ADMIN', handler: allHandler()));

    await openSection(tester, 'Citas');
    await tester.tap(find.text('Servicio de 50 000 km'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'detalle de cita');
    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();

    await openSection(tester, 'Órdenes');
    await tester.tap(find.text('OS-000002'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'detalle de orden');
  });

  testWidgets('test_mis_ordenes_cabe_en_una_ventana_angosta', (tester) async {
    useDesktopWindow(tester, width: 760, height: 560);
    await pumpAppSignedIn(tester, FakeApi(role: 'MECHANIC', handler: allHandler()));

    await openSection(tester, 'Mis órdenes');
    expect(tester.takeException(), isNull, reason: 'Mis órdenes');
  });

  group('celular (menos de 720 px)', () {
    testWidgets('test_en_celular_el_menu_es_un_cajon_y_no_una_franja_fija', (tester) async {
      useDesktopWindow(tester, width: 390, height: 780);
      await pumpAppSignedIn(tester, FakeApi(role: 'ADMIN', handler: allHandler()));

      expect(find.byType(NavigationRail), findsNothing, reason: 'sin franja de íconos al abrir');
      expect(find.byTooltip('Abrir el menú'), findsOneWidget, reason: 'botón de menú en el encabezado');
      expect(find.byTooltip('Opciones de la cuenta'), findsOneWidget);

      await tester.tap(find.byTooltip('Abrir el menú'));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget, reason: 'el cajón muestra el menú completo');
      for (final label in ['Inicio', 'Clientes', 'Vehículos', 'Citas', 'Órdenes', 'Inventario']) {
        expect(find.descendant(of: find.byType(NavigationRail), matching: find.text(label)), findsOneWidget,
            reason: '$label en el cajón');
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('test_elegir_una_seccion_en_el_cajon_navega_y_lo_cierra', (tester) async {
      useDesktopWindow(tester, width: 390, height: 780);
      await pumpAppSignedIn(tester, FakeApi(role: 'ADMIN', handler: allHandler()));

      await tester.tap(find.byTooltip('Abrir el menú'));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text('Clientes')));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsNothing, reason: 'el cajón se cierra al elegir una sección');
      expect(find.text('Clientes'), findsWidgets, reason: 'el encabezado muestra la sección elegida');
      expect(tester.takeException(), isNull);
    });

    testWidgets('test_en_celular_el_titulo_del_encabezado_no_se_parte_en_varias_lineas', (tester) async {
      useDesktopWindow(tester, width: 360, height: 700);
      await pumpAppSignedIn(tester, FakeApi(role: 'ADMIN', handler: allHandler()));

      final titulo = tester.getSize(find.descendant(of: find.byType(AppBar).evaluate().isEmpty ? find.byType(Scaffold).first : find.byType(AppBar), matching: find.text('Inicio')).first);
      expect(titulo.height, lessThan(40), reason: 'el título cabe en una sola línea');
    });


    testWidgets('test_la_leyenda_de_ordenes_por_estado_cabe_completa_en_la_tarjeta_angosta', (tester) async {
      // Mismas condiciones del panel de control: ancho de celular y alto fijo de 340 px menos el encabezado.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                height: 340,
                child: OrdersByStatusDonut(data: const [
                  OrderStatusCount(status: 'RECIBIDO', total: 4),
                  OrderStatusCount(status: 'DIAGNOSTICO', total: 3),
                  OrderStatusCount(status: 'EN_REPARACION', total: 5),
                  OrderStatusCount(status: 'ESPERANDO_REFACCION', total: 2),
                  OrderStatusCount(status: 'TERMINADO', total: 6),
                  OrderStatusCount(status: 'ENTREGADO', total: 30),
                ]),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull, reason: 'sin desbordes en la tarjeta de órdenes por estado');
      final tarjeta = tester.getRect(find.byType(OrdersByStatusDonut));
      final entregado = tester.getRect(find.text('Entregado'));
      expect(entregado.bottom, lessThanOrEqualTo(tarjeta.bottom), reason: 'el texto "Entregado" queda dentro de la tarjeta');
    });

    for (final width in [360.0, 390.0, 430.0]) {
      testWidgets('test_en_el_panel_de_control_la_tarjeta_de_ordenes_por_estado_muestra_toda_su_leyenda_a_${width.toInt()}_px', (tester) async {
        useDesktopWindow(tester, width: width, height: 780);
        final api = FakeApi(role: 'ADMIN', handler: dashboardHandler(() => dashboardJson()));
        await pumpAppSignedIn(tester, api);
        await tester.tap(find.byTooltip('Abrir el menú'));
        await tester.pumpAndSettle();
        await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text('Panel de control')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Entregado'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'sin desbordes en el panel de control');

        // La tarjeta debe medir lo suficiente para contener la dona y las seis filas de la leyenda.
        final tarjeta = tester.getRect(find.ancestor(of: find.text('Órdenes por estado'), matching: find.byType(Container)).first);
        final entregado = tester.getRect(find.text('Entregado'));
        expect(tarjeta.height, greaterThan(300), reason: 'la tarjeta no queda recortada a un pedazo');
        expect(entregado.bottom, lessThanOrEqualTo(tarjeta.bottom), reason: '"Entregado" queda dentro de la tarjeta');
      });
    }

    for (final width in [360.0, 390.0, 600.0]) {
      testWidgets('test_las_secciones_se_muestran_sin_desbordes_con_celular_de_${width.toInt()}_px', (tester) async {
        useDesktopWindow(tester, width: width, height: 780);
        await pumpAppSignedIn(tester, FakeApi(role: 'ADMIN', handler: allHandler()));

        for (final section in ['Clientes', 'Vehículos', 'Citas', 'Órdenes', 'Inicio']) {
          await tester.tap(find.byTooltip('Abrir el menú'));
          await tester.pumpAndSettle();
          await tester.tap(find.descendant(of: find.byType(NavigationRail), matching: find.text(section)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'sin desbordes en "$section" a $width px');
        }
      });
    }
  });

  testWidgets('test_con_reducir_movimiento_activado_la_navegacion_no_anima', (tester) async {
    useDesktopWindow(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    final api = FakeApi(handler: allHandler());
    await tester.pumpWidget(MotorixApp(apiClient: api.client, useGoogleFonts: false));
    await tester.enterText(find.widgetWithText(TextFormField, 'Usuario o correo'), 'usuario');
    await tester.enterText(find.widgetWithText(TextFormField, 'Contraseña'), 'Correcta2026');
    await tester.tap(find.widgetWithText(FilledButton, 'Iniciar sesión'));
    await tester.pump(); // procesa el toque
    await tester.pump(); // respuesta simulada
    await tester.pump(const Duration(milliseconds: 1));

    // Sin animación, la pantalla de inicio ya está visible tras un solo fotograma (no tras 250 ms).
    expect(find.byKey(const ValueKey('saludo')), findsOneWidget);
  });
}
