import 'package:flutter/material.dart';

import '../theme/week06_style.dart';
import '../theme/week09_style.dart';
import 'movielog_button.dart';

class MovieArchiveState extends StatelessWidget {
  const MovieArchiveState({
    super.key,
    required this.message,
    this.description,
    this.icon,
    this.onRetry,
    this.alignment = const Alignment(0, -.24),
  });

  final String message;
  final String? description;
  final Widget? icon;
  final VoidCallback? onRetry;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon case final symbol?) ...[symbol, const SizedBox(height: 40)],
          Text(
            message,
            textAlign: TextAlign.center,
            style: Week06Style.text(
              16,
              color: Week06Style.muted,
              weight: FontWeight.w700,
            ),
          ),
          if (description case final text?) ...[
            const SizedBox(height: 14),
            Text(
              text,
              textAlign: TextAlign.center,
              style: Week06Style.text(13, color: Week06Style.muted),
            ),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: 28),
            MovieLogButton(
              label: '다시 시도',
              width: 222,
              color: Week09Style.accent,
              onPressed: onRetry,
            ),
          ],
        ],
      ),
    ),
  );
}
