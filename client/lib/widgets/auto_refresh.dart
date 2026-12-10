import 'dart:async';

import 'package:flutter/material.dart';

/// Ejecuta [onTick] cada [interval] mientras la pantalla está a la vista, para que los datos se actualicen solos
/// (por ejemplo, la recepción ve que el mecánico terminó una orden sin recargar). Se pausa cuando la aplicación pasa
/// a segundo plano o la pestaña se oculta, mientras hay un diálogo abierto o mientras otra pantalla está encima.
class AutoRefresh extends StatefulWidget {
  const AutoRefresh({super.key, required this.onTick, required this.child, this.interval = const Duration(seconds: 5)});

  final VoidCallback onTick;
  final Widget child;
  final Duration interval;

  @override
  State<AutoRefresh> createState() => _AutoRefreshState();
}

class _AutoRefreshState extends State<AutoRefresh> with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(widget.interval, (_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    // Otra pantalla o un diálogo está encima: no tiene caso actualizar lo que no se ve.
    if (ModalRoute.of(context)?.isCurrent == false) return;
    widget.onTick();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Al volver a la pestaña se actualiza de inmediato y se reanuda el ciclo.
      _tick();
      _start();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
