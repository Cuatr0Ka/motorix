import 'package:flutter/material.dart';

import '../models/order_work.dart';
import '../utils/formatters.dart';
import '../utils/status_labels.dart';
import '../utils/tokens.dart';
import 'confirm_dialog.dart';
import 'panel_card.dart';
import 'status_chip.dart';

/// Acciones de la sección de refacciones de la orden. [onAdd] abre el selector; [onUpdate] y [onRemove]
/// devuelven el mensaje de error del servidor (o null si salió bien).
class OrderPartsActions {
  const OrderPartsActions({required this.onAdd, required this.onUpdate, required this.onRemove});

  final Future<void> Function() onAdd;
  final Future<String?> Function(OrderPart line, int quantity) onUpdate;
  final Future<void> Function(OrderPart line) onRemove;
}

/// Tarjeta «Refacciones utilizadas» del detalle de la orden. [actions] llega solo si el rol puede
/// modificarlas (mecánico asignado y administración, con la orden no entregada); sin él, es de consulta.
class OrderPartsSection extends StatelessWidget {
  const OrderPartsSection({super.key, required this.parts, this.actions, this.busy = false, this.locked = false});

  final List<OrderPart> parts;
  final OrderPartsActions? actions;
  final bool busy;

  /// Verdadero si la orden ya tiene un pago Pagado: agregar, quitar y cambiar cantidades quedan deshabilitados.
  final bool locked;

  Future<void> _edit(BuildContext context, OrderPart line) async {
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _QuantityDialog(line: line, onSubmit: (quantity) => actions!.onUpdate(line, quantity)),
    );
  }

  Future<void> _remove(BuildContext context, OrderPart line) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Quitar refacción',
      message: '¿Seguro que quieres quitar "${line.name}" (${line.quantity} ${line.unit}) de la orden? '
          'La cantidad regresa al inventario.',
      confirmLabel: 'Quitar',
    );
    if (!confirmed || !context.mounted) return;
    await actions!.onRemove(line);
  }

  /// Suma de los importes de las líneas con precio, en centavos enteros (null si ninguna lo trae: mecánico).
  String? _subtotal() {
    final priced = parts.where((line) => line.amount != null).toList();
    if (priced.isEmpty) return null;
    final cents = priced.fold<int>(0, (sum, line) => sum + (double.parse(line.amount!) * 100).round());
    return (cents / 100).toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final subtotal = _subtotal();
    return PanelCard(
      title: 'Refacciones utilizadas',
      trailing: actions == null
          ? null
          : TextButton.icon(
              key: const ValueKey('agregar-refaccion'),
              onPressed: busy || locked ? null : () => actions!.onAdd(),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Agregar refacción'),
            ),
      child: parts.isEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sin refacciones registradas.', style: theme.textTheme.bodyMedium),
                if (locked)
                  Text(
                    'La orden ya está cobrada: no se pueden modificar las refacciones.',
                    key: const ValueKey('refacciones-bloqueadas'),
                    style: theme.textTheme.bodySmall?.copyWith(color: AppColors.warning),
                  ),
              ],
            )
          : Column(
              children: [
                if (locked)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'La orden ya está cobrada: no se pueden modificar las refacciones.',
                        key: const ValueKey('refacciones-bloqueadas'),
                        style: theme.textTheme.bodySmall?.copyWith(color: AppColors.warning),
                      ),
                    ),
                  ),
                for (final line in parts)
                  Padding(
                    key: ValueKey('refaccion-orden-${line.id}'),
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                    child: Row(
                      children: [
                        Expanded(child: Text('${line.code} · ${line.name}', overflow: TextOverflow.ellipsis)),
                        Text('${line.quantity} ${line.unit}', key: ValueKey('cantidad-orden-${line.id}')),
                        if (line.hasPrice) ...[
                          const SizedBox(width: AppSpacing.lg),
                          if (line.legacy)
                            const StatusChip(label: 'Anterior a los precios', tone: StatusTone.neutral)
                          else
                            Text('× ${formatMoney(line.unitPrice!)}', key: ValueKey('precio-orden-${line.id}')),
                          const SizedBox(width: AppSpacing.lg),
                          SizedBox(
                            width: 96,
                            child: Text(
                              formatMoney(line.amount ?? '0.00'),
                              key: ValueKey('importe-orden-${line.id}'),
                              textAlign: TextAlign.right,
                              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                        if (actions != null) ...[
                          IconButton(
                            key: ValueKey('editar-refaccion-orden-${line.id}'),
                            tooltip: 'Corregir cantidad',
                            visualDensity: VisualDensity.compact,
                            onPressed: busy || locked ? null : () => _edit(context, line),
                            icon: const Icon(Icons.edit_outlined, size: 18),
                          ),
                          IconButton(
                            key: ValueKey('quitar-refaccion-orden-${line.id}'),
                            tooltip: 'Quitar',
                            visualDensity: VisualDensity.compact,
                            onPressed: busy || locked ? null : () => _remove(context, line),
                            icon: const Icon(Icons.delete_outline, size: 18),
                          ),
                        ],
                      ],
                    ),
                  ),
                if (subtotal != null) ...[
                  const Divider(),
                  Row(
                    children: [
                      Expanded(child: Text('Subtotal de refacciones', style: theme.textTheme.bodyMedium)),
                      Text(
                        formatMoney(subtotal),
                        key: const ValueKey('subtotal-refacciones'),
                        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ],
            ),
    );
  }
}

/// Diálogo para corregir la cantidad total de una línea. Conserva lo capturado si el servidor rechaza el
/// cambio (por ejemplo, por stock insuficiente) y muestra su mensaje.
class _QuantityDialog extends StatefulWidget {
  const _QuantityDialog({required this.line, required this.onSubmit});

  final OrderPart line;
  final Future<String?> Function(int quantity) onSubmit;

  @override
  State<_QuantityDialog> createState() => _QuantityDialogState();
}

class _QuantityDialogState extends State<_QuantityDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: '${widget.line.quantity}');
  String? _error;
  bool _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'La cantidad es obligatoria.';
    final number = int.tryParse(text);
    if (number == null) return 'La cantidad debe ser un número entero.';
    if (number < 1) return 'La cantidad debe ser al menos 1.';
    if (number > 100000) return 'La cantidad no puede pasar de 100,000.';
    return null;
  }

  Future<void> _save() async {
    if (_submitting || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final failure = await widget.onSubmit(int.parse(_controller.text.trim()));
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _submitting = false;
        _error = failure;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true, // con el teclado abierto el contenido se desplaza en lugar de quedar tapado
      title: Text('Corregir cantidad · ${widget.line.name}'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                key: const ValueKey('cantidad-corregida'),
                controller: _controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: 'Cantidad total *', suffixText: widget.line.unit),
                validator: _validate,
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    _error!,
                    key: const ValueKey('error-corregir-refaccion'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.danger),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        OutlinedButton(onPressed: _submitting ? null : () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        FilledButton(onPressed: _submitting ? null : _save, child: Text(_submitting ? 'Guardando…' : 'Guardar')),
      ],
    );
  }
}
