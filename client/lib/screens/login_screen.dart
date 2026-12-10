import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/session_provider.dart';
import '../utils/tokens.dart';

/// Pantalla de acceso: un único campo para usuario o correo electrónico.
/// En pantallas anchas muestra un panel de marca junto al formulario.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.showDemo});

  /// Muestra los botones de visita. Sin valor, depende del enlace del cartel (`?demo=1`).
  final bool? showDemo;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const double _splitBreakpoint = 900;

  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  /// Los botones de visita solo salen con el enlace del cartel (`?demo=1`), para no estorbar al personal del taller.
  bool get _showDemo => widget.showDemo ?? Uri.base.queryParameters['demo'] == '1';

  Future<void> _enterAsVisitor(String role) => context.read<SessionProvider>().loginAsVisitor(role);

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await context.read<SessionProvider>().login(_identifier.text, _password.text);
  }

  /// Campo con ícono de prefijo y relleno vertical suficiente para que la
  /// etiqueta flotante no quede recortada por el borde.
  InputDecoration _fieldDecoration(String label, IconData icon) => InputDecoration(
        labelText: label,
        isDense: false,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.lg),
        prefixIcon: Icon(icon, color: AppColors.textSecondary),
      );

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final theme = Theme.of(context);

    final form = Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Acceso al taller', style: theme.textTheme.headlineMedium?.copyWith(fontSize: 34)),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Entra con tu usuario o correo.',
            style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xxl),
          if (session.notice != null) ...[
            _Message(text: session.notice!, color: AppColors.warning),
            const SizedBox(height: AppSpacing.lg),
          ],
          TextFormField(
            controller: _identifier,
            enabled: !session.isLoading,
            autofocus: true,
            textInputAction: TextInputAction.next,
            decoration: _fieldDecoration('Usuario o correo', Icons.person_outline),
            validator: (value) =>
                (value == null || value.trim().isEmpty) ? 'Escribe tu usuario o correo.' : null,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: _password,
            enabled: !session.isLoading,
            obscureText: _obscure,
            onFieldSubmitted: (_) => _submit(),
            decoration: _fieldDecoration('Contraseña', Icons.lock_outline).copyWith(
              suffixIcon: IconButton(
                tooltip: _obscure ? 'Mostrar contraseña' : 'Ocultar contraseña',
                icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
            validator: (value) => (value == null || value.isEmpty) ? 'Escribe tu contraseña.' : null,
          ),
          AnimatedSize(
            duration: AppDurations.appear,
            curve: AppCurves.enter,
            child: session.error == null
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    child: _Message(text: session.error!, color: AppColors.danger),
                  ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            onPressed: session.isLoading ? null : _submit,
            child: session.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text('Iniciar sesión'),
          ),
          if (_showDemo) ...[
            const SizedBox(height: AppSpacing.xl),
            const Divider(),
            const SizedBox(height: AppSpacing.lg),
            Text(
              '¿Solo quieres conocer el sistema? Entra sin cuenta:',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              key: const ValueKey('probar-recepcion'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: session.isLoading ? null : () => _enterAsVisitor('RECEPTIONIST'),
              icon: const Icon(Icons.support_agent_outlined),
              label: const Text('Probar como recepción'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              key: const ValueKey('probar-mecanico'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: session.isLoading ? null : () => _enterAsVisitor('MECHANIC'),
              icon: const Icon(Icons.build_outlined),
              label: const Text('Probar como mecánico'),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text(
            '¿Problemas para ingresar? Contacta al administrador.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= _splitBreakpoint;
          final formArea = Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: wide
                    ? form
                    : Container(
                        padding: const EdgeInsets.all(AppSpacing.xxl),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.panel),
                          border: Border.all(color: AppColors.outline),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Center(child: _Logo(size: 64)),
                            const SizedBox(height: AppSpacing.xl),
                            form,
                          ],
                        ),
                      ),
              ),
            ),
          );

          if (!wide) return formArea;
          return ColoredBox(
            color: AppColors.surface,
            child: Stack(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: FractionallySizedBox(widthFactor: 0.44, heightFactor: 1, child: formArea),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: 0.58,
                    heightFactor: 1,
                    child: ClipPath(clipper: _DiagonalClipper(), child: const _BrandPanel()),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Logo de Motorix (PNG recortado, con fondo transparente).
/// Con [light] se tiñe de crema para usarlo sobre fondos oscuros.
class _Logo extends StatelessWidget {
  const _Logo({required this.size, this.light = false});

  final double size;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      'assets/logo.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      semanticLabel: 'Logo de Motorix',
    );
    if (!light) return image;
    return ColorFiltered(
      colorFilter: const ColorFilter.mode(AppColors.onSidebar, BlendMode.srcIn),
      child: image,
    );
  }
}

/// Recorta el panel de marca con un borde derecho en diagonal
/// (más ancho arriba, más angosto abajo).
class _DiagonalClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..lineTo(size.width, 0)
    ..lineTo(size.width * 0.86, size.height)
    ..lineTo(0, size.height)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Panel de marca visible en pantallas anchas: el nombre y el recorrido que sigue cada orden en el taller.
class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.sidebar, AppColors.sidebarActive],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xxl * 2, AppSpacing.xxl + AppSpacing.lg, AppSpacing.xxl * 3, AppSpacing.xxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _Logo(size: 72, light: true),
                const SizedBox(width: AppSpacing.lg),
                Text(
                  'Motorix',
                  style: theme.textTheme.headlineMedium?.copyWith(color: AppColors.onSidebar, fontSize: 40),
                ),
              ],
            ),
            // El recorrido se centra en el espacio libre y, si la ventana es muy baja, se reduce en lugar de desbordarse.
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: SizedBox(width: 580, child: _OrderJourney(compact: MediaQuery.sizeOf(context).height < 680)),
                ),
              ),
            ),
            Text(
              '© 2026 Motorix',
              style: theme.textTheme.bodySmall?.copyWith(color: AppColors.onSidebarMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Los estados por los que pasa una orden de servicio, de la recepción a la entrega.
/// Es el recorrido real del sistema (ver `OrderStatus`), no un adorno.
class _OrderJourney extends StatelessWidget {
  const _OrderJourney({this.compact = false});

  /// En ventanas bajas se muestran solo los nombres de los estados.
  final bool compact;

  static const _steps = [
    ('Recibido', 'El vehículo llega al taller'),
    ('Diagnóstico', 'Se revisa el vehículo'),
    ('En reparación', 'El mecánico trabaja en él'),
    ('Terminado', 'Listo para cobrar'),
    ('Entregado', 'Se entrega con su ticket'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cada orden, de la recepción a la entrega',
            style: theme.textTheme.titleMedium?.copyWith(color: AppColors.onSidebar, fontSize: 26, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.xxl),
          for (var i = 0; i < _steps.length; i++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 24,
                    child: Column(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          margin: const EdgeInsets.only(top: 5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == _steps.length - 1 ? AppColors.primary : Colors.transparent,
                            border: Border.all(color: AppColors.primary, width: 2),
                          ),
                        ),
                        if (i < _steps.length - 1)
                          Expanded(
                            child: Container(width: 2, color: AppColors.primary.withValues(alpha: 0.45)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_steps[i].$1, style: theme.textTheme.bodyLarge?.copyWith(color: AppColors.onSidebar, fontSize: 20)),
                          if (!compact)
                            Text(
                              _steps[i].$2,
                              style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.onSidebarMuted),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color)),
    );
  }
}
