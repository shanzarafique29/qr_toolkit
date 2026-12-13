import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_service.dart';

/// Profile photo and display name, kept on this device per account.
class ProfileService extends GetxService {
  final _auth = Get.find<AuthService>();

  final photo = Rxn<Uint8List>();
  final customName = ''.obs;
  SharedPreferences? _prefs;

  String get _id => _auth.user.value?.email ?? 'guest';
  String get _photoKey => 'profile_photo_$_id';
  String get _nameKey => 'profile_name_$_id';

  /// The edited name, or the account name when none was set.
  String get displayName =>
      customName.value.isNotEmpty ? customName.value : _auth.displayName;

  @override
  void onInit() {
    super.onInit();
    _load();
    // A different account logged in: load its photo and name.
    ever(_auth.user, (_) => _load());
  }

  Future<SharedPreferences> get _store async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<void> _load() async {
    final prefs = await _store;
    final raw = prefs.getString(_photoKey);
    Uint8List? bytes;
    if (raw != null) {
      try {
        bytes = base64Decode(raw);
      } catch (_) {
        bytes = null; // damaged data: fall back to the initial letter
      }
    }
    photo.value = bytes;
    customName.value = prefs.getString(_nameKey) ?? '';
  }

  Future<void> pickPhoto(ImageSource source) async {
    try {
      final x = await ImagePicker().pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (x == null) return; // cancelled
      final bytes = await x.readAsBytes();
      final prefs = await _store;
      await prefs.setString(_photoKey, base64Encode(bytes));
      photo.value = bytes;
    } on PlatformException {
      Get.snackbar('Photo', 'Could not open it. Check the camera or gallery permission.');
    } catch (_) {
      Get.snackbar('Photo', 'Could not save the photo.');
    }
  }

  Future<void> removePhoto() async {
    final prefs = await _store;
    await prefs.remove(_photoKey);
    photo.value = null;
  }

  /// Empty name resets to the account name.
  Future<void> setName(String name) async {
    final n = name.trim();
    final prefs = await _store;
    if (n.isEmpty) {
      await prefs.remove(_nameKey);
    } else {
      await prefs.setString(_nameKey, n);
    }
    customName.value = n;
  }
}