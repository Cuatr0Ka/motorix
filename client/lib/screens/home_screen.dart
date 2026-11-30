import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user.dart';
import '../providers/navigation_provider.dart';
import '../providers/session_provider.dart';
import '../providers/stock_alerts_provider.dart';
import '../utils/formatters.dart';
import '../utils/tokens.dart';
import '../widgets/app_shell.dart' show iconForSection;
import '../widgets/stock_alerts_banner.dart';

/// Pantalla de inicio: bienvenida con el nombre, el rol y la fecha, y unos accesos rápidos según el rol. La
/// administración suma un acceso destacado al panel de control. No muestra indicadores ni estadísticas.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.now});

  /// Fecha y hora para el saludo. Solo se indica en pruebas; por omisión es el momento actual.
  final DateTime? now;

  static const Map<AppSection, String> _descriptions = {
    AppSection.clients: 'Registrar y consultar a los propietarios',
    AppSection.vehicles: 'Consultar los vehículos atendidos',
    AppSection.appointments: 'Programar y consultar la llegada de los vehículos',
    AppSection.orders: 'Crear y dar seguimiento a las órdenes de servicio',
    AppSection.myOrders: 'Consultar y trabajar las órdenes que tienes asignadas',
    AppSection.payments: 'Cobros de las órdenes y estado de Mercado Pago',
    AppSection.clientNotices: 'Clientes a quienes hay que avisar por teléfono o en persona',
    AppSection.inventory: 'Existencias de refacciones y alertas de stock bajo',
  };

  /// Accesos rápidos de cada rol (pocos, los de uso diario; el resto está en el menú).
  static List<AppSection> _quickActionsFor(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return [AppSection.orders, AppSection.appointments, AppSection.payments, AppSection.inventory];
      case UserRole.receptionist:
        return [AppSection.appointments, AppSection.orders, AppSection.clients, AppSection.payments];
      case UserRole.mechanic:
        return [AppSection.myOrders, AppSection.vehicles];
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionProvider>().user;
    if (user == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final moment = now ?? DateTime.now();
    final navigation = context.read<NavigationProvider>();
    final actions = _quickActionsFor(user.role);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${greetingFor(moment)}, ${user.name}', key: const ValueKey('saludo'), style: theme.textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.xs),
          Text('${user.role.label} · ${formatLongDate(moment)}', style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          if (user.role == UserRole.admin) ...[
            const SizedBox(height: AppSpacing.xl),
            _FeaturedDashboardLink(onTap: () => navigation.goTo(AppSection.dashboard)),
            const _StockAlertNotice(),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text('Accesos rápidos', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          // Las tarjetas se reparten todo el ancho: una sola fila en pantallas anchas y dos por fila en las estrechas.
          LayoutBuilder(
            builder: (context, constraints) {
              // Tantas tarjetas por fila como quepan con un ancho mínimo cómodo; todas se estiran al ancho completo.
              const minTileWidth = 240.0;
              final perRow = ((constraints.maxWidth + AppSpacing.lg) / (minTileWidth + AppSpacing.lg))
                  .floor()
                  .clamp(1, actions.length);
              final tiles = [
                for (final section in actions)
                  _QuickTile(
                    key: ValueKey('atajo-${section.name}'),
                    icon: iconForSection(section),
                    title: section.title,
                    description: _descriptions[section] ?? '',
                    onTap: () => navigation.goTo(section),
                  ),
              ];
              return Column(
                children: [
                  for (var start = 0; start < tiles.length; start += perRow) ...[
                    if (start > 0) const SizedBox(height: AppSpacing.lg),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < perRow; i++) ...[
                            if (i > 0) const SizedBox(width: AppSpacing.lg),
                            Expanded(child: start + i < tiles.length ? tiles[start + i] : const SizedBox.shrink()),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Acceso destacado al panel de control, solo para la administración.
class _FeaturedDashboardLink extends StatelessWidget {
  const _FeaturedDashboardLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: AppColors.primary.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.panel),
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('acceso-panel-control'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(AppRadius.control)),
                child: const Icon(Icons.dashboard_outlined, color: Colors.white, size: 32),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Panel de control', style: theme.textTheme.titleMedium),
                    Text('Indicadores, gráficas y actividad reciente del taller', style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Acceso rápido a una sección: ícono, nombre y una línea que explica para qué sirve.
class _QuickTile extends StatelessWidget {
  const _QuickTile({super.key, required this.icon, required this.title, required this.description, required this.onTap});

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 170),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.panel),
          side: const BorderSide(color: AppColors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: AppColors.primary, size: 36),
                const SizedBox(height: AppSpacing.lg),
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(description, style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Aviso de stock bajo para la administración: aparece solo si hay refacciones en alerta y lleva a Inventario.
class _StockAlertNotice extends StatelessWidget {
  const _StockAlertNotice();

  @override
  Widget build(BuildContext context) {
    final alerts = context.watch<StockAlertsProvider>();
    if (!alerts.loaded || alerts.count == 0) return const SizedBox.shrink();
    final color = alerts.outOfStock > 0 ? AppColors.danger : AppColors.warning;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: InkWell(
        key: const ValueKey('aviso-stock-bajo'),
        borderRadius: BorderRadius.circular(AppRadius.panel),
        onTap: () => context.read<NavigationProvider>().goTo(AppSection.inventory),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.panel),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              Icon(Icons.warning_amber_outlined, color: color, size: 26),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: Text(stockAlertsSummary(alerts.count, alerts.outOfStock))),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
