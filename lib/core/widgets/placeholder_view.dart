import 'package:flutter/material.dart';
import 'app_scaffold.dart';
import 'gap.dart';

class PlaceholderView extends StatelessWidget {
  const PlaceholderView({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AppScaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: t.headlineMedium),
            const Gap(8),
            Text('Coming in the next step', style: t.bodySmall),
          ],
        ),
      ),
    );
  }
}