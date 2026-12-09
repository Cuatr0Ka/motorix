import 'package:flutter/material.dart';

import '../utils/tokens.dart';

/// Encabezado de una pantalla de contenido: título, botón de regreso opcional y acciones a la derecha.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.onBack, this.actions = const []});

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // En celular el subtítulo se omite: el título ya dice de qué trata la pantalla y el espacio vertical es escaso.
    Widget titleBlock({required bool narrow}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.headlineMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
            if (subtitle != null && !narrow) Text(subtitle!, style: theme.textTheme.bodySmall),
          ],
        );
    final back = onBack == null
        ? null
        : IconButton(tooltip: 'Volver', onPressed: onBack, icon: const Icon(Icons.arrow_back));

    return LayoutBuilder(
      builder: (context, constraints) {
        // En celular el título necesita todo el ancho: las acciones pasan debajo, en una fila que se acomoda sola.
        if (constraints.maxWidth < 560 && actions.isNotEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (back != null) ...[back, const SizedBox(width: AppSpacing.sm)],
                  Expanded(child: titleBlock(narrow: true)),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: actions),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (back != null) ...[back, const SizedBox(width: AppSpacing.sm)],
            Expanded(child: titleBlock(narrow: false)),
            for (final action in actions) ...[const SizedBox(width: AppSpacing.sm), action],
          ],
        );
      },
    );
  }
}

/// Fila de "etiqueta: valor" para los detalles.
class DetailRow extends StatelessWidget {
  const DetailRow({super.key, required this.label, required this.value});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 140, child: Text(label, style: theme.textTheme.bodySmall)),
          Expanded(
            child: Text(
              (value == null || value!.isEmpty) ? '—' : value!,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
