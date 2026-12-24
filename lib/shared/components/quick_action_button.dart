import 'package:flutter/material.dart';

import '../../app/theme/infra_theme.dart';

class QuickActionButton extends StatelessWidget {
  const QuickActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: 92,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: label,
            child: Material(
              color: effectiveColor.withValues(alpha: 0.1),
              borderRadius: InfraRadius.mdAll,
              child: InkWell(
                borderRadius: InfraRadius.mdAll,
                onTap: onPressed,
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: Icon(icon, color: effectiveColor),
                ),
              ),
            ),
          ),
          const SizedBox(height: InfraSpacing.xs),
          Text(
            label,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: InfraType.caption.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
