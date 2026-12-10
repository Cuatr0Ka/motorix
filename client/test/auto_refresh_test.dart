import 'package:flutter_test/flutter_test.dart';

import 'helpers/data.dart';
import 'helpers/fake_api.dart';

final _mecanico = {'id': 3, 'name': 'Mario Mecánico'};

/// Orden simulada cuyo estado puede cambiar "desde otro dispositivo" mientras la pantalla está abierta.
class OrdenCambiante {
  String status = 'EN_REPARACION';

  FakeHandler handler() => ordersHandler(
        items: [orderSummaryJson(1, status: status, mechanic: _mecanico)],
        extra: (r) {
          if (r.method == 'GET' && r.path == '/orders') {
            return ok([orderSummaryJson(1, status: status, mechanic: _mecanico)], meta: {'page': 1, 'pageSize': 20, 'total': 1});
          }
          if (r.method == 'GET' && r.path == '/orders/1') {
            return ok(orderDetailJson(1, status: status, mechanic: _mecanico));
          }
          return null;
        },
      );
}

int lecturas(FakeApi api, String path) => api.requests.where((r) => r.method == 'GET' && r.path == path).length;

void main() {
  group('actualización automática de órdenes', () {
    testWidgets('test_la_recepcion_ve_que_el_mecanico_termino_la_orden_sin_recargar', (tester) async {
      useDesktopWindow(tester);
      final orden = OrdenCambiante();
      await pumpAppSignedIn(tester, FakeApi(role: 'RECEPTIONIST', handler: orden.handler()));
      await openSection(tester, 'Órdenes');
      await tester.tap(find.text('OS-000001'));
      await tester.pumpAndSettle();
      expect(find.text('En reparación'), findsWidgets, reason: 'la orden abre en reparación');
      expect(find.text('Terminado'), findsNothing);

      // El mecánico la marca como terminada desde su celular.
      orden.status = 'TERMINADO';
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      expect(find.text('Terminado'), findsWidgets, reason: 'el detalle debe mostrar el cambio sin recargar');
    });

    testWidgets('test_la_lista_de_ordenes_se_actualiza_sola', (tester) async {
      useDesktopWindow(tester);
      final orden = OrdenCambiante();
      await pumpAppSignedIn(tester, FakeApi(role: 'RECEPTIONIST', handler: orden.handler()));
      await openSection(tester, 'Órdenes');
      expect(find.text('En reparación'), findsWidgets);

      orden.status = 'TERMINADO';
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      expect(find.text('Terminado'), findsWidgets, reason: 'la fila debe cambiar de estado sin recargar');
      expect(find.text('En reparación'), findsNothing);
    });

    testWidgets('test_no_actualiza_mientras_hay_otra_pantalla_encima', (tester) async {
      useDesktopWindow(tester);
      final orden = OrdenCambiante();
      final api = FakeApi(role: 'RECEPTIONIST', handler: orden.handler());
      await pumpAppSignedIn(tester, api);
      await openSection(tester, 'Órdenes');
      await tester.tap(find.text('OS-000001'));
      await tester.pumpAndSettle();
      final antes = lecturas(api, '/orders');

      // Con el detalle abierto, la lista que queda debajo no debe seguir consultando.
      await tester.pump(const Duration(seconds: 16));
      await tester.pumpAndSettle();

      expect(lecturas(api, '/orders'), antes, reason: 'la lista tapada no se actualiza');
      expect(lecturas(api, '/orders/1'), greaterThan(1), reason: 'el detalle visible sí se actualiza');
    });

    testWidgets('test_un_error_de_red_al_actualizar_conserva_lo_que_se_mostraba', (tester) async {
      useDesktopWindow(tester);
      final orden = OrdenCambiante();
      var caido = false;
      final base = orden.handler();
      final api = FakeApi(
        role: 'RECEPTIONIST',
        handler: (r) => caido && r.path == '/orders/1' ? failure(500, 'INTERNAL', 'Error del servidor.') : base(r),
      );
      await pumpAppSignedIn(tester, api);
      await openSection(tester, 'Órdenes');
      await tester.tap(find.text('OS-000001'));
      await tester.pumpAndSettle();

      caido = true;
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();

      expect(find.text('OS-000001'), findsWidgets, reason: 'la orden sigue visible');
      expect(find.text('Error del servidor.'), findsNothing, reason: 'una actualización fallida no muestra error');
    });
  });
}
