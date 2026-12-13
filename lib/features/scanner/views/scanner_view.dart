import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/theme/app_colors.dart';
import '../controllers/scanner_controller.dart';
import 'widgets/scan_frame.dart';

const _frame = 250.0;

class ScannerView extends StatelessWidget {
  const ScannerView({super.key});

  /// Opens the scanner screen. Use this from anywhere in the app.
  static void open({ScanMode mode = ScanMode.qr}) {
    Get.to(() => const ScannerView(), arguments: mode);
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.put(ScannerController());

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Live preview, pinch to zoom.
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onScaleStart: (_) => c.zoomStart(),
            onScaleUpdate: (d) => c.zoomUpdate(d.scale),
            child: MobileScanner(controller: c.camera, onDetect: c.onDetect),
          ),
          ValueListenableBuilder<MobileScannerState>(
            valueListenable: c.camera,
            builder: (context, state, _) {
              final err = state.error;
              if (err != null) return _CameraError(c: c, error: err);
              return _Overlay(c: c);
            },
          ),
        ],
      ),
    );
  }
}

/// Dimmed surroundings with a clear window where the frame sits.
class _MaskPainter extends CustomPainter {
  const _MaskPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    final hole = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: size.center(Offset.zero), width: _frame, height: _frame),
        const Radius.circular(22),
      ));
    canvas.drawPath(
      Path.combine(PathOperation.difference, full, hole),
      Paint()..color = const Color(0xA6000000),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _Overlay extends StatelessWidget {
  const _Overlay({required this.c});
  final ScannerController c;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const IgnorePointer(
          child: CustomPaint(painter: _MaskPainter(), size: Size.infinite),
        ),
        // Frame sits in the exact centre of the screen.
        Center(
          child: IgnorePointer(
            child: Obx(() => ScanFrame(
                  size: _frame,
                  locked: c.detected.value != null,
                )),
          ),
        ),
        // Pill / hint just under the frame.
        Align(
          child: Transform.translate(
            offset: const Offset(0, _frame / 2 + 46),
            child: _ResultPill(c: c),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _TopBar(c: c),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _ZoomBar(c: c),
              ),
              const SizedBox(height: 14),
              _ModeChips(c: c),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ],
    );
  }
}

/// Frosted glass container used by every control on the camera.
class _Glass extends StatelessWidget {
  const _Glass({
    required this.child,
    this.radius = 16,
    this.padding = EdgeInsets.zero,
  });
  final Widget child;
  final double radius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: r,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: r,
            border: Border.all(color: Colors.white.withOpacity(0.18)),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.c, required this.error});
  final ScannerController c;
  final MobileScannerException error;

  @override
  Widget build(BuildContext context) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return Container(
      color: Colors.black,
      child: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 8,
              left: 16,
              child: _RoundButton(
                icon: Icons.arrow_back_rounded,
                color: Colors.white,
                onTap: () => Get.back(),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.08),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.15)),
                      ),
                      child: Icon(
                        denied
                            ? Icons.no_photography_rounded
                            : Icons.videocam_off_rounded,
                        size: 38,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      denied
                          ? 'Camera access is off'
                          : 'Camera could not start',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      denied
                          ? 'Allow the camera in Settings to scan codes.'
                          : 'Close other apps that use the camera and try again.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 22),
                    if (denied)
                      FilledButton(
                        onPressed: openAppSettings,
                        child: const Text('Open settings'),
                      ),
                    TextButton(
                      onPressed: () async {
                        try {
                          await c.camera.start();
                        } catch (_) {}
                      },
                      child: const Text('Try again'),
                    ),
                    TextButton(
                      onPressed: c.pickFromGallery,
                      child: const Text('Scan from gallery instead'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.c});
  final ScannerController c;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _RoundButton(
          icon: Icons.arrow_back_rounded,
          color: Colors.white,
          onTap: () => Get.back(),
        ),
        Expanded(
          child: Center(
            child: Obx(() {
              final on = c.autoDetect.value;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  c.toggleAutoDetect();
                },
                child: _Glass(
                  radius: 20,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_awesome_rounded,
                          size: 14,
                          color: on ? AppColors.cyan : Colors.white54),
                      const SizedBox(width: 6),
                      Text(
                        on ? 'Auto-detect' : 'Manual',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
        Obx(() => _RoundButton(
              icon: c.torchOn.value
                  ? Icons.flash_on_rounded
                  : Icons.flash_off_rounded,
              color: c.torchOn.value ? AppColors.amber : Colors.white70,
              onTap: c.toggleTorch,
            )),
        const SizedBox(width: 8),
        _RoundButton(
          icon: Icons.image_rounded,
          color: Colors.white70,
          onTap: c.pickFromGallery,
        ),
      ],
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton(
      {required this.icon, required this.color, required this.onTap});
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: _Glass(
        radius: 15,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: color, size: 22),
        ),
      ),
    );
  }
}

class _ResultPill extends StatelessWidget {
  const _ResultPill({required this.c});
  final ScannerController c;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final item = c.detected.value;
      final Widget child;
      if (item == null) {
        child = Text(
          c.mode.value == ScanMode.barcode
              ? 'Align the barcode inside the frame'
              : 'Align the QR code inside the frame',
          key: const ValueKey('hint'),
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        );
      } else {
        child = GestureDetector(
          key: ValueKey(item.id),
          onTap: c.openDetected,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 290),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: item.type.color.withAlpha(190)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(item.type.icon, size: 16, color: item.type.color),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${item.type.label}  ${item.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: item.type.color,
                        fontSize: 13,
                        fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded,
                    size: 18, color: item.type.color),
              ],
            ),
          ),
        );
      }
      return AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: child,
      );
    });
  }
}

class _ZoomBar extends StatelessWidget {
  const _ZoomBar({required this.c});
  final ScannerController c;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      radius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      child: Row(
        children: [
          const Icon(Icons.zoom_out_rounded, color: Colors.white60, size: 18),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape:
                    const RoundSliderThumbShape(enabledThumbRadius: 8),
              ),
              child: Obx(() => Slider(
                    min: 1,
                    max: 5,
                    value: c.zoom.value,
                    activeColor: AppColors.cyan,
                    inactiveColor: Colors.white24,
                    onChanged: c.setZoom,
                  )),
            ),
          ),
          Obx(() => SizedBox(
                width: 34,
                child: Text(
                  '${c.zoom.value.toStringAsFixed(1)}x',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
              )),
        ],
      ),
    );
  }
}

class _ModeChips extends StatelessWidget {
  const _ModeChips({required this.c});
  final ScannerController c;

  @override
  Widget build(BuildContext context) {
    return _Glass(
      radius: 26,
      padding: const EdgeInsets.all(4),
      child: Obx(() => Row(
            mainAxisSize: MainAxisSize.min,
            children: ScanMode.values.map((m) {
              final selected = c.mode.value == m;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  c.setMode(m);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    gradient: selected ? AppColors.primaryGradient : null,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Text(
                    m.label,
                    style: TextStyle(
                      color: selected ? AppColors.onGradient : Colors.white70,
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
              );
            }).toList(),
          )),
    );
  }
}