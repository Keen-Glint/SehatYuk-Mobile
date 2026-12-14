import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum BadgeTone { primary, emerald, amber, rose, neutral }

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = BadgeTone.primary,
    this.showDot = false,
  });

  final String label;
  final BadgeTone tone;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color border, Color text, Color dot) = switch (tone) {
      BadgeTone.primary => (
          AppColors.primarySoft,
          AppColors.primaryBorder,
          AppColors.primary,
          AppColors.primaryAction,
        ),
      BadgeTone.emerald => (
          AppColors.emeraldBg,
          AppColors.emeraldBorder,
          AppColors.emeraldText,
          AppColors.emeraldText,
        ),
      BadgeTone.amber => (
          AppColors.amberBg,
          AppColors.amberBorder,
          AppColors.amberText,
          AppColors.amberDot,
        ),
      BadgeTone.rose => (
          AppColors.roseBg,
          AppColors.roseBorder,
          AppColors.roseText,
          AppColors.roseText,
        ),
      BadgeTone.neutral => (
          AppColors.surfaceMuted,
          AppColors.border,
          AppColors.textSecondary,
          AppColors.textMuted,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (showDot) ...<Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dot,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
