import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/app_spacing.dart';
import '../theme/app_palette.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.bottomNav,
    this.padding = const EdgeInsets.fromLTRB(
        AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
  });

  final Widget body;
  final Widget? bottomNav;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: p.isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: p.isDark ? Brightness.dark : Brightness.light,
      ),
      child: Scaffold(
        extendBody: true,
        bottomNavigationBar: bottomNav,
        body: Stack(
          children: [
            Positioned.fill(
              child: _Glow(top: p.glow, bottom: p.glowBottom),
            ),
            SafeArea(child: Padding(padding: padding, child: body)),
          ],
        ),
      ),
    );
  }
}

/// Background of every screen (matches the splash design):
/// violet halo from the top-right, teal halo from the bottom-left,
/// on top of the plain theme background.
class _Glow extends StatelessWidget {
  const _Glow({required this.top, required this.bottom});
  final Color top;
  final Color bottom;

  /// Same colour with its opacity multiplied by [f] (0 to 1).
  Color _fade(Color c, double f) => c.withValues(alpha: c.a * f);

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Violet: strongest at the top-right, fades out around mid-screen.
        // Stops follow the colours measured from the design image.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.9, -1.05),
              radius: 1.1,
              colors: [
                _fade(top, 1.0),
                _fade(top, 0.925),
                _fade(top, 0.675),
                _fade(top, 0.325),
                _fade(top, 0.05),
                _fade(top, 0.0),
              ],
              stops: const [0.0, 0.2, 0.45, 0.74, 0.93, 1.0],
            ),
          ),
        ),
        // Teal: from the bottom-left corner, fades out towards the right.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.bottomLeft,
              radius: 1.02,
              colors: [bottom, _fade(bottom, 0.0)],
            ),
          ),
        ),
      ],
    );
  }
}