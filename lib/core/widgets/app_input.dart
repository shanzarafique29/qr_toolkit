import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_palette.dart';

/// One look for every text field in the app.
InputDecoration appInputDecoration(
  BuildContext context, {
  String? label,
  String? hint,
  Widget? prefix,
  Widget? suffix,
  double radius = 16,
}) {
  final p = context.palette;
  OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    hintStyle: TextStyle(color: p.textFaint),
    prefixIcon: prefix,
    suffixIcon: suffix,
    filled: true,
    fillColor: p.glassFill,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: border(p.glassBorder),
    enabledBorder: border(p.glassBorder),
    focusedBorder: border(AppColors.violet, 1.6),
    errorBorder: border(AppColors.danger),
    focusedErrorBorder: border(AppColors.danger, 1.6),
  );
}