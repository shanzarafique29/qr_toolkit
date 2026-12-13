import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_toolkit/core/services/app_lock_service.dart';
import 'package:qr_toolkit/core/services/auth_service.dart';
import 'package:qr_toolkit/core/services/settings_service.dart';
import 'package:qr_toolkit/core/widgets/app_lock_gate.dart';
import 'package:qr_toolkit/data/repositories/collection_repository.dart';
import 'package:qr_toolkit/data/repositories/created_repository.dart';
import 'package:qr_toolkit/data/repositories/scan_repository.dart';
import 'app/routes/app_pages.dart';
import 'core/services/storage_service.dart';
import 'core/theme/app_theme.dart';

// Top-level final lazy hote hain: pehli baar use par ek hi baar ban'te hain
// (tab tak Flutter binding ready ho chuki hoti hai).
final ThemeData _lightTheme = AppTheme.light;
final ThemeData _darkTheme = AppTheme.dark;
final ThemeData _amoledTheme = AppTheme.amoled;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

   await Firebase.initializeApp();

  await Get.putAsync<StorageService>(
    () => StorageService().init(),
    permanent: true,
  );

  // Firebase login. If Firebase is not set up yet the app still starts and
  // the login screen explains what is missing.
  await Get.putAsync(() => AuthService().init(), permanent: true);

  await Get.putAsync(() => ScanRepository().init(), permanent: true);

  await Get.putAsync(() => SettingsService().init(), permanent: true);

  await Get.putAsync(() => AppLockService().init(), permanent: true);

  await Get.putAsync(() => CreatedRepository().init());

  await Get.putAsync(() => CollectionRepository().init());

  runApp(const QrToolkitApp());
}

class QrToolkitApp extends StatelessWidget {
  const QrToolkitApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsService>();

    return Obx(() {
      final mode = settings.themeMode.value;

      return GetMaterialApp(
        title: 'QR Toolkit',
        debugShowCheckedModeBanner: false,
        theme: _lightTheme,
        darkTheme: mode == AppThemeMode.amoled ? _amoledTheme : _darkTheme,
        themeMode: mode == AppThemeMode.light
            ? ThemeMode.light
            : ThemeMode.dark,

        // Screen transitions (theme animation se alag cheez hai)
        defaultTransition: Transition.fadeIn,
        transitionDuration: const Duration(milliseconds: 250),

        initialRoute: AppPages.initial,
        getPages: AppPages.pages,

        builder: (context, child) {
          return AppLockGate(child: child ?? const SizedBox.shrink());
        },
      );
    });
  }
}