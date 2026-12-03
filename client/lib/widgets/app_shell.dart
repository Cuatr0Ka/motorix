import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/notice.dart';
import '../models/user.dart';
import '../providers/client_notices_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/notifications_provider.dart';
import '../providers/session_provider.dart';
import '../providers/sidebar_provider.dart';
import '../providers/stock_alerts_provider.dart';
import '../utils/tokens.dart';
import 'confirm_dialog.dart';
import 'notification_bell.dart';

/// Construye la pantalla de una sección del menú.
typedef SectionBuilder = Widget Function(BuildContext context, AppSection section);

/// Construye la pantalla de detalle a la que lleva un aviso.
typedef NoticeTargetBuilder = Widget Function(BuildContext context, NoticeTarget target);

/// Ícono del menú de cada sección (contorno). También lo usa la pantalla de Inicio.
IconData iconForSection(AppSection section) {
  switch (section) {
    case AppSection.home:
      return Icons.home_outlined;
    case AppSection.clients:
      return Icons.people_outline;
    case AppSection.vehicles:
      return Icons.directions_car_outlined;
    case AppSection.appointments:
      return Icons.event_outlined;
    case AppSection.orders:
      return Icons.assignment_outlined;
    case AppSection.myOrders:
      return Icons.build_outlined;
    case AppSection.maintenance:
      return Icons.event_repeat_outlined;
    case AppSection.clientNotices:
      return Icons.phone_callback_outlined;
    case AppSection.inventory:
      return Icons.inventory_2_outlined;
    case AppSection.dashboard:
      return Icons.dashboard_outlined;
    case AppSection.payments:
      return Icons.payments_outlined;
    case AppSection.tickets:
      return Icons.receipt_long_outlined;
    case AppSection.users:
      return Icons.admin_panel_settings_outlined;
    case AppSection.settings:
      return Icons.settings_outlined;
    case AppSection.terms:
      return Icons.gavel_outlined;
    case AppSection.auditLog:
      return Icons.history_outlined;
    case AppSection.reports:
      return Icons.bar_chart_outlined;
    case AppSection.changePassword:
      return Icons.lock_outline;
  }
}

IconData _selectedIconFor(AppSection section) {
  switch (section) {
    case AppSection.home:
      return Icons.home;
    case AppSection.clients:
      return Icons.people;
    case AppSection.vehicles:
      return Icons.directions_car;
    case AppSection.appointments:
      return Icons.event;
    case AppSection.orders:
      return Icons.assignment;
    case AppSection.myOrders:
      return Icons.build;
    case AppSection.maintenance:
      return Icons.event_repeat;
    case AppSection.clientNotices:
      return Icons.phone_callback;
    case AppSection.inventory:
      return Icons.inventory_2;
    case AppSection.dashboard:
      return Icons.dashboard;
    case AppSection.payments:
      return Icons.payments;
    case AppSection.tickets:
      return Icons.receipt_long;
    case AppSection.users:
      return Icons.admin_panel_settings;
    case AppSection.settings:
      return Icons.settings;
    case AppSection.terms:
      return Icons.gavel;
    case AppSection.auditLog:
      return Icons.history;
    case AppSection.reports:
      return Icons.bar_chart;
    case AppSection.changePassword:
      return Icons.lock;
  }
}

/// Añade al ícono de Inventario una insignia con el número de refacciones en alerta (solo administración).
Widget _withBadge(BuildContext context, AppSection section, Widget icon) {
  if (section != AppSection.inventory) return icon;
  final count = context.watch<StockAlertsProvider>().count;
  if (count == 0) return icon;
  return Badge(key: const ValueKey('insignia-alertas'), label: Text('$count'), child: icon);
}

/// Estructura general: sidebar oscuro colapsable, encabezado y contenido con navegación propia.
/// Los permisos se validan en el servidor; aquí solo se muestran las opciones del rol.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.sectionBuilder, required this.targetBuilder});

  final SectionBuilder sectionBuilder;

  /// Construye la pantalla de detalle a la que lleva un aviso (orden, cita, vehículo o refacción).
  final NoticeTargetBuilder targetBuilder;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<NavigatorState> _contentNavigator = GlobalKey<NavigatorState>();
  late AppSection _shown;

  // Se guarda para detener la actualización periódica al desmontarse (no se puede leer el contexto en dispose).
  late final NotificationsProvider _notifications;

  @override
  void initState() {
    super.initState();
    _shown = context.read<NavigationProvider>().current;
    _notifications = context.read<NotificationsProvider>();
    // Los avisos se consultan al iniciar la sesión, al cambiar de sección y cada 60 segundos.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Se limpia antes de empezar para no mostrar avisos de otra persona que usó el equipo antes.
      _notifications
        ..clear()
        ..start();
      // La lista de clientes por avisar (con teléfonos) tampoco se conserva de una sesión a otra.
      context.read<ClientNoticesProvider>().clear();
    });
    // Solo la administración consulta las alertas de stock bajo (el servidor rechaza a los demás roles).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final alerts = context.read<StockAlertsProvider>();
      if (context.read<SessionProvider>().user?.role == UserRole.admin) {
        alerts.refresh();
      } else {
        alerts.clear();
      }
    });
  }

  @override
  void dispose() {
    // Al cerrar la sesión (o al desmontar el shell) se detiene la actualización periódica.
    _notifications.stop();
    super.dispose();
  }

  Route<void> _routeFor(AppSection section) {
    // Respeta la preferencia del sistema de reducir el movimiento (docs/design-system.md §10).
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppDurations.navigation;
    return PageRouteBuilder<void>(
        settings: RouteSettings(name: section.name),
        transitionDuration: duration,
        reverseTransitionDuration: duration,
        pageBuilder: (context, animation, secondaryAnimation) => widget.sectionBuilder(context, section),
        // La pantalla anterior se desvanece en la primera mitad y la nueva aparece en la segunda,
        // para que los títulos de ambas nunca se vean superpuestos.
        transitionsBuilder: (context, animation, secondaryAnimation, child) => FadeTransition(
          opacity: ReverseAnimation(CurvedAnimation(parent: secondaryAnimation, curve: const Interval(0, 0.5))),
          child: FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: const Interval(0.5, 1, curve: Curves.easeOutCubic)),
            child: child,
          ),
        ),
      );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Cerrar sesión',
      message: '¿Seguro que quieres cerrar sesión?',
    );
    if (confirmed && mounted) {
      context.read<NavigationProvider>().reset();
      context.read<SessionProvider>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final navigation = context.watch<NavigationProvider>();
    final user = context.watch<SessionProvider>().user;
    if (user == null) return const SizedBox.shrink();

    // Al cambiar de sección se reinicia la pila de pantallas del contenido.
    if (navigation.current != _shown) {
      _shown = navigation.current;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _contentNavigator.currentState?.pushAndRemoveUntil(_routeFor(_shown), (route) => false);
        // Al cambiar de sección se actualiza el contador de la campana.
        if (mounted) _notifications.refresh();
      });
    }

    // Un aviso pidió abrir un detalle: se abre sobre la sección que ya se mostró (o se está mostrando).
    if (navigation.pendingTarget != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final target = context.read<NavigationProvider>().takePendingTarget();
        if (target == null) return;
        _contentNavigator.currentState?.push(
          MaterialPageRoute<void>(builder: (routeContext) => widget.targetBuilder(routeContext, target)),
        );
      });
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // En celular no hay franja de íconos: el menú vive en un cajón que se abre con el botón de menú.
        if (constraints.maxWidth < AppLayout.compactBreakpoint) {
          return Scaffold(
            drawer: Drawer(
              width: AppLayout.sidebarExpanded,
              backgroundColor: AppColors.sidebar,
              shape: const RoundedRectangleBorder(),
              child: SafeArea(
                child: _Sidebar(
                  user: user,
                  expanded: true,
                  pinned: false,
                  compact: true,
                  windowWidth: constraints.maxWidth,
                  onLogout: _confirmLogout,
                ),
              ),
            ),
            body: SafeArea(
              child: Column(
                children: [
                  _Header(user: user, title: navigation.current.title, compact: true),
                  const Divider(),
                  Expanded(
                    child: Navigator(
                      key: _contentNavigator,
                      onGenerateInitialRoutes: (navigator, initialRoute) => [_routeFor(_shown)],
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        final sidebar = context.watch<SidebarProvider>();
        final expanded = sidebar.isExpanded();
        return Scaffold(
          // El menú se dibuja encima del contenido: al desplegarse con el mouse no empuja ni reacomoda las pantallas.
          // Solo si se deja fijo (botón de menú) el contenido cede el espacio.
          body: Stack(
            children: [
              Row(
                children: [
                  AnimatedContainer(
                    duration: AppDurations.sidebar,
                    curve: AppCurves.standard,
                    width: sidebar.pinned ? AppLayout.sidebarExpanded : AppLayout.sidebarCollapsed,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        _Header(user: user, title: navigation.current.title),
                        const Divider(),
                        Expanded(
                          child: Navigator(
                            key: _contentNavigator,
                            onGenerateInitialRoutes: (navigator, initialRoute) => [_routeFor(_shown)],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: MouseRegion(
                  key: const ValueKey('menu-lateral'),
                  onEnter: (_) => context.read<SidebarProvider>().setHovering(true),
                  onExit: (_) => context.read<SidebarProvider>().setHovering(false),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      boxShadow: expanded && !sidebar.pinned
                          ? const [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(4, 0))]
                          : const [],
                    ),
                    child: _Sidebar(
                      user: user,
                      expanded: expanded,
                      pinned: sidebar.pinned,
                      windowWidth: constraints.maxWidth,
                      onLogout: _confirmLogout,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.user,
    required this.expanded,
    required this.pinned,
    required this.windowWidth,
    required this.onLogout,
    this.compact = false,
  });

  final AppUser user;
  final bool expanded;
  final bool pinned;

  /// Dentro del cajón de celular: sin botón para fijar el menú y se cierra al elegir una sección.
  final bool compact;
  final double windowWidth;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final navigation = context.watch<NavigationProvider>();
    final sections = NavigationProvider.sectionsFor(user.role);
    final selected = sections.indexOf(navigation.current);

    final rail = NavigationRail(
          extended: expanded,
          minExtendedWidth: AppLayout.sidebarExpanded,
          minWidth: AppLayout.sidebarCollapsed,
          selectedIndex: selected < 0 ? null : selected,
          onDestinationSelected: (index) {
            navigation.goTo(sections[index]);
            if (compact) Scaffold.maybeOf(context)?.closeDrawer();
          },
          labelType: NavigationRailLabelType.none,
          leading: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (compact)
                  const Padding(
                    padding: EdgeInsets.only(left: AppSpacing.md),
                    child: Icon(Icons.build_circle_outlined, color: AppColors.onSidebar),
                  )
                else
                  Tooltip(
                    message: pinned ? 'Soltar el menú' : 'Dejar el menú fijo',
                    child: IconButton(
                      onPressed: () => context.read<SidebarProvider>().toggle(windowWidth),
                      icon: Icon(pinned ? Icons.menu_open : Icons.menu, color: AppColors.onSidebar),
                    ),
                  ),
                _RailLabel(
                  'Motorix',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.onSidebar),
                ),
              ],
            ),
          ),
          destinations: [
            for (final section in sections)
              NavigationRailDestination(
                icon: Tooltip(message: section.title, child: _withBadge(context, section, Icon(iconForSection(section)))),
                selectedIcon: _withBadge(context, section, Icon(_selectedIconFor(section))),
                label: Text(section.title),
              ),
          ],
        );

    // El propio NavigationRail anima su ancho (~200 ms) al cambiar `extended`. Con ventanas bajas y muchas secciones
    // (administración) el menú se desplaza en lugar de desbordarse.
    // "Cerrar sesión" queda fijo al fondo, fuera del área que se desplaza.
    return ColoredBox(
      color: AppColors.sidebar,
      child: ClipRect(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(child: IntrinsicHeight(child: rail)),
            ),
            AnimatedContainer(
              duration: AppDurations.sidebar,
              curve: AppCurves.standard,
              width: expanded ? AppLayout.sidebarExpanded : AppLayout.sidebarCollapsed,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Tooltip(
                message: expanded ? '' : 'Cerrar sesión',
                child: TextButton(
                  onPressed: () {
                    if (compact) Scaffold.maybeOf(context)?.closeDrawer();
                    onLogout();
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.logout, color: AppColors.onSidebarMuted),
                      if (expanded)
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.only(left: AppSpacing.sm),
                            child: Text(
                              'Cerrar sesión',
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.clip,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(color: AppColors.onSidebarMuted),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Texto que aparece de forma gradual al expandir el sidebar (sigue la animación del propio
/// NavigationRail), de modo que ocupa ancho solo a medida que hay espacio y no desborda.
class _RailLabel extends StatelessWidget {
  const _RailLabel(this.text, {this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final animation = NavigationRail.extendedAnimation(context);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) => ClipRect(
        child: Align(
          alignment: Alignment.centerLeft,
          widthFactor: animation.value,
          child: Opacity(opacity: animation.value, child: child),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: AppSpacing.sm),
        child: Text(text, maxLines: 1, softWrap: false, style: style),
      ),
    );
  }
}

/// Fila del menú de la cuenta: ícono y texto.
class _AccountMenuRow extends StatelessWidget {
  const _AccountMenuRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: AppSpacing.md),
        Flexible(child: Text(label)),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.user, required this.title, this.compact = false});

  final AppUser user;
  final String title;

  /// En celular: botón de menú a la izquierda, título en una línea y cuenta reducida a su inicial.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: AppColors.surface,
      padding: EdgeInsets.symmetric(horizontal: compact ? AppSpacing.sm : AppSpacing.xl, vertical: AppSpacing.sm),
      child: Row(
        children: [
          if (compact)
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Abrir el menú',
                onPressed: () => Scaffold.of(context).openDrawer(),
                icon: const Icon(Icons.menu),
              ),
            ),
          Expanded(
            child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium),
          ),
          const NotificationBell(),
          const SizedBox(width: AppSpacing.sm),
          // El nombre y la flecha son el botón del menú de la cuenta (administración y cambio de contraseña).
          PopupMenuButton<String>(
            tooltip: 'Opciones de la cuenta',
            color: AppColors.surface,
            surfaceTintColor: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (compact)
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.primary,
                      child: Text(
                        user.name.isEmpty ? '?' : user.name.characters.first.toUpperCase(),
                        style: theme.textTheme.labelLarge?.copyWith(color: Colors.white),
                      ),
                    )
                  else ...[
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(user.name, style: theme.textTheme.bodyLarge),
                        Text(user.role.label, style: theme.textTheme.bodySmall),
                      ],
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                  ],
                ],
              ),
            ),
            onSelected: (value) {
              final navigation = context.read<NavigationProvider>();
              if (value == 'password') {
                navigation.goTo(AppSection.changePassword);
              } else {
                navigation.goTo(AppSection.values.byName(value));
              }
            },
            itemBuilder: (context) {
              final adminSections = NavigationProvider.adminSectionsFor(user.role);
              return [
                if (adminSections.isNotEmpty) ...[
                  PopupMenuItem<String>(
                    enabled: false,
                    height: 32,
                    child: Text('ADMINISTRACIÓN', style: theme.textTheme.labelSmall),
                  ),
                  for (final section in adminSections)
                    PopupMenuItem<String>(
                      value: section.name,
                      child: _AccountMenuRow(icon: iconForSection(section), label: section.title),
                    ),
                  const PopupMenuDivider(),
                ],
                PopupMenuItem<String>(
                  value: 'password',
                  child: _AccountMenuRow(icon: iconForSection(AppSection.changePassword), label: 'Cambiar contraseña'),
                ),
              ];
            },
          ),
        ],
      ),
    );
  }
}
