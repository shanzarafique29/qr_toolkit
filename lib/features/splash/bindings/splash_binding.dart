import 'package:get/get.dart';
import '../controllers/splash_controller.dart';

class SplashBinding extends Bindings {
  @override
  // put (lazyPut nahi): controller turant start hona chahiye
  void dependencies() => Get.put(SplashController());
}