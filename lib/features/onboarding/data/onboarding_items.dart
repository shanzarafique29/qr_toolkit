import 'package:flutter/material.dart';

class OnboardingItem {
  const OnboardingItem(this.icon, this.title, this.subtitle);
  final IconData icon;
  final String title;
  final String subtitle;
}

const onboardingItems = [
  OnboardingItem(
    Icons.qr_code_scanner_rounded,
    'Scan anything instantly',
    'QR codes and barcodes, read in a blink with your camera.',
  ),
  OnboardingItem(
    Icons.shield_outlined,
    'Link Shield checks every URL',
    'Risky links get flagged before you open them.',
  ),
  OnboardingItem(
    Icons.lock_outline_rounded,
    'Your history stays private',
    'Everything is saved on your phone only. No account needed.',
  ),
];