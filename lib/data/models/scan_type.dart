import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// Kinds of scanned content. Each type knows its own icon and colors.
enum ScanType {
  url('Link', Icons.link_rounded, AppColors.violet, AppColors.violetTint),
  wifi('Wi-Fi', Icons.wifi_rounded, AppColors.amber, AppColors.amberTint),
  product('Product', Icons.shopping_bag_rounded, AppColors.mint, AppColors.mintTint),
  text('Text', Icons.notes_rounded, AppColors.cyan, AppColors.cyanTint),
  contact('Contact', Icons.person_rounded, AppColors.violet, AppColors.violetTint),
  email('Email', Icons.alternate_email_rounded, AppColors.amber, AppColors.amberTint),
  sms('SMS', Icons.sms_rounded, AppColors.cyan, AppColors.cyanTint),
  phone('Phone', Icons.call_rounded, AppColors.mint, AppColors.mintTint),
  location('Location', Icons.place_rounded, AppColors.mint, AppColors.mintTint),
  event('Event', Icons.event_rounded, AppColors.cyan, AppColors.cyanTint),
  payment('Payment', Icons.payments_rounded, AppColors.mint, AppColors.mintTint);

  const ScanType(this.label, this.icon, this.color, this.tint);
  final String label;
  final IconData icon;
  final Color color;
  final Color tint;
}