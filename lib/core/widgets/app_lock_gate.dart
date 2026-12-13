import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_toolkit/core/services/app_lock_service.dart';
import 'package:qr_toolkit/core/theme/app_palette.dart';
import '../theme/app_colors.dart';

/// Wraps the whole app and covers it with a lock screen while locked.
class AppLockGate extends StatefulWidget {
  const AppLockGate({super.key, required this.child});
  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> {
  final _lock = Get.find<AppLockService>();

  @override
  void initState() {
    super.initState();
    // At cold start, show the prompt once the first frame is ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_lock.locked.value) _lock.unlock();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        Obx(() => _lock.locked.value
            ? _LockScreen(lock: _lock)
            : const SizedBox.shrink()),
      ],
    );
  }
}

class _LockScreen extends StatelessWidget {
  const _LockScreen({required this.lock});
  final AppLockService lock;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.bg,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: lock.unlock,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.accent.withAlpha(25),
                  border: Border.all(color: p.accent.withAlpha(120)),
                ),
                child: Icon(Icons.fingerprint_rounded,
                    size: 60, color: p.accent),
              ),
            ),
            const SizedBox(height: 20),
            Text('QR Toolkit is locked',
                style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Obx(() => lock.message.value.isEmpty
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(lock.message.value,
                        style: const TextStyle(color: AppColors.danger)),
                  )),
            FilledButton(
              onPressed: lock.unlock,
              child: const Text('Unlock'),
            ),
          ],
        ),
      ),
    );
  }
}