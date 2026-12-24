import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../app/theme/infra_theme.dart';
import '../../core/money/money.dart';

/// KPI card used on the dashboard.
class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label $value',
      child: Container(
        padding: InfraSpacing.card,
        decoration: BoxDecoration(
          color: InfraColors.surface,
          borderRadius: InfraRadius.lgAll,
          border: Border.all(color: InfraColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: InfraRadius.mdAll,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: InfraSpacing.sm),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: InfraType.caption,
            ),
            const SizedBox(height: InfraSpacing.xxs),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: InfraType.amount.copyWith(fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }
}

/// Status pill for projects / funds.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.dbStatus});

  final String label;
  final String dbStatus;

  @override
  Widget build(BuildContext context) {
    final color = InfraTheme.statusColor(dbStatus);
    return Semantics(
      label: 'Status $label',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: InfraRadius.pillAll,
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Text(
          label,
          style: InfraType.caption.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Slim progress bar with percentage.
class ProjectProgressBar extends StatelessWidget {
  const ProjectProgressBar({super.key, required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final p = (percent.clamp(0, 100)) / 100.0;
    return Semantics(
      label: 'Financial progress $percent percent',
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: InfraRadius.xsAll,
              child: LinearProgressIndicator(
                value: p,
                minHeight: 6,
                backgroundColor: InfraColors.border,
                valueColor: AlwaysStoppedAnimation(
                  percent >= 100 ? InfraColors.green : InfraColors.royalBlue,
                ),
              ),
            ),
          ),
          const SizedBox(width: InfraSpacing.xs),
          Text(
            '$percent%',
            style: InfraType.caption.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: InfraType.tabular,
            ),
          ),
        ],
      ),
    );
  }
}

/// Money text helper with optional compact Cr/Lakh formatting.
class AmountText extends StatelessWidget {
  const AmountText({
    super.key,
    required this.paise,
    this.compact = false,
    this.color,
    this.size = 14,
    this.weight = FontWeight.w700,
  });

  final int paise;
  final bool compact;
  final Color? color;
  final double size;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    final money = Money.fromPaise(paise);
    final formatted = compact ? money.formatCompactInr() : money.formatInr();
    return Semantics(
      label: formatted,
      child: Text(
        formatted,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color ?? InfraColors.textPrimary,
          fontSize: size,
          fontWeight: weight,
          fontFeatures: InfraType.tabular,
          height: 1.2,
        ),
      ),
    );
  }
}

/// Generic section card with a title and content.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.trailing,
  });

  final String title;
  final Widget child;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: InfraSpacing.card,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: InfraColors.navy),
                  const SizedBox(width: InfraSpacing.xs),
                ],
                Expanded(child: Text(title, style: InfraType.section)),
                ?trailing,
              ],
            ),
            const SizedBox(height: InfraSpacing.sm),
            child,
          ],
        ),
      ),
    );
  }
}

/// Quick action card (icon + label).
class QuickActionCard extends StatelessWidget {
  const QuickActionCard({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: InfraColors.surface,
      borderRadius: InfraRadius.mdAll,
      child: InkWell(
        borderRadius: InfraRadius.mdAll,
        onTap: onTap,
        child: Ink(
          width: 92,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: InfraRadius.mdAll,
            border: Border.all(color: InfraColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: InfraRadius.mdAll,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: InfraSpacing.xs),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: InfraType.metadata.copyWith(
                  color: InfraColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Empty state placeholder.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(InfraSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: InfraColors.surfaceMuted,
                borderRadius: InfraRadius.lgAll,
                border: Border.all(color: InfraColors.border),
              ),
              child: Icon(icon, size: 28, color: InfraColors.textSecondary),
            ),
            const SizedBox(height: InfraSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: InfraType.section.copyWith(fontSize: 16),
            ),
            if (message != null) ...[
              const SizedBox(height: InfraSpacing.xs),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: InfraType.supporting,
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: InfraSpacing.md),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Error state with retry.
class ErrorStateView extends StatelessWidget {
  const ErrorStateView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(InfraSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: InfraColors.red.withValues(alpha: 0.08),
                borderRadius: InfraRadius.lgAll,
              ),
              child: const Icon(
                Icons.cloud_off_outlined,
                size: 26,
                color: InfraColors.red,
              ),
            ),
            const SizedBox(height: InfraSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: InfraType.body,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: InfraSpacing.sm),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Centers and width-constrains content on wide (desktop/laptop) windows so
/// auth, lock and setup pages don't stretch their fields edge-to-edge. On
/// narrow (phone) widths the [ConstrainedBox] simply yields full width, so the
/// mobile layout is unchanged.
class ResponsiveFormArea extends StatelessWidget {
  const ResponsiveFormArea({
    super.key,
    required this.child,
    this.maxWidth = 460,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// A shimmering placeholder used to build loading skeletons that mirror the
/// real layout. Shown only on the very first load, before any live data or
/// cached snapshot is available, so the user sees a clear loading state instead
/// of placeholder defaults (e.g. the app name or zero values).
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height = 14, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: InfraColors.shimmerBase,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
    if (reduceMotion) return box;
    return Shimmer.fromColors(
      baseColor: InfraColors.shimmerBase,
      highlightColor: InfraColors.shimmerHighlight,
      child: box,
    );
  }
}

/// Loading skeleton shaped like a KPI card (used by both the mobile and desktop
/// dashboards while the summary is first loading).
class KpiCardSkeleton extends StatelessWidget {
  const KpiCardSkeleton({super.key, this.radius = 16});

  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: InfraSpacing.card,
      decoration: BoxDecoration(
        color: InfraColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: InfraColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SkeletonBox(width: 36, height: 36, radius: 12),
          SizedBox(height: 12),
          SkeletonBox(width: 72, height: 10),
          SizedBox(height: 8),
          SkeletonBox(width: 52, height: 16),
        ],
      ),
    );
  }
}
