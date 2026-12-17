import 'package:flutter/material.dart';

import '../../app/cadence_theme.dart';
import 'lavendays_panel.dart';

class LavendaysPlanReview extends StatelessWidget {
  const LavendaysPlanReview({
    super.key,
    required this.message,
    required this.onReview,
  });

  final String message;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    return LavendaysPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message, style: CadenceTextStyles.formInput),
          const SizedBox(height: CadenceSpacing.sm),
          FilledButton(onPressed: onReview, child: const Text('Review plan')),
        ],
      ),
    );
  }
}
