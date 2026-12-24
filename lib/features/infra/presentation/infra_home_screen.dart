import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/constants/app_constants.dart';
import '../../../app/theme/infra_theme.dart';
import '../../../core/money/money.dart';
import '../../../core/refresh/pull_to_refresh.dart';
import '../../../data/repositories/infra_repository.dart';
import '../../../shared/components/infra_components.dart';
import '../../../shared/components/navdream_logo.dart';
import '../../../shared/models/infra_models.dart';

class InfraHomeScreen extends ConsumerWidget {
  const InfraHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Persist fresh dashboard data so the next cold start can render instantly.
    ref.watch(dashboardCacheWriterProvider);

    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final projectsAsync = ref.watch(projectsProvider);
    final workspaceAsync = ref.watch(infraWorkspaceProvider);
    final permissions = ref.watch(currentOrgPermissionsProvider);
    final cached = ref.watch(cachedDashboardProvider);

    // Prefer live data, then the last-known cached snapshot. A null value means
    // this is the very first load with nothing cached yet: the widgets below
    // render a loading skeleton for that part instead of placeholder defaults.
    // On error we fall back to a sensible value so it never shimmers forever.
    final orgName =
        workspaceAsync.value?.name ??
        cached?.orgName ??
        (workspaceAsync.hasError ? AppConstants.appName : null);
    final summary =
        summaryAsync.value ??
        cached?.summary ??
        (summaryAsync.hasError ? const InfraDashboardSummary() : null);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1000) {
          return _DesktopDashboard(
            orgName: orgName,
            summary: summary,
            projectsAsync: projectsAsync,
            cachedProjects: cached?.projects,
            canCreateProjects: permissions.canManageProjects,
            onRefresh: () => ref.refreshWorkspace(),
          );
        }
        return Scaffold(
          backgroundColor: InfraColors.background,
          body: RefreshIndicator(
            onRefresh: () => ref.refreshWorkspace(),
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _HeroHeader(orgName: orgName),
                Padding(
                  padding: InfraSpacing.screen,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _KpiRow(summary: summary),
                      const SizedBox(height: InfraSpacing.lg),
                      Row(
                        children: [
                          const Expanded(
                            child: Text('My Projects', style: InfraType.section),
                          ),
                          if (permissions.canManageProjects)
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: InfraColors.navy,
                                minimumSize: const Size(0, 40),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                              ),
                              onPressed: () =>
                                  context.push(AppRoutes.newProject),
                              icon: const Icon(Icons.add, size: 18),
                              label: const Text('Add Project'),
                            ),
                        ],
                      ),
                      const SizedBox(height: InfraSpacing.sm),
                      _ProjectsList(
                        projectsAsync: projectsAsync,
                        cachedProjects: cached?.projects,
                        canCreateProjects: permissions.canManageProjects,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DesktopDashboard extends StatelessWidget {
  const _DesktopDashboard({
    required this.orgName,
    required this.summary,
    required this.projectsAsync,
    required this.cachedProjects,
    required this.canCreateProjects,
    required this.onRefresh,
  });

  final String? orgName;
  final InfraDashboardSummary? summary;
  final AsyncValue<List<InfraProject>> projectsAsync;
  final List<InfraProject>? cachedProjects;
  final bool canCreateProjects;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final name = orgName;
    final summaryData = summary;
    final projectsData = projectsAsync.value ?? cachedProjects;
    final projectsLoading = projectsData == null && !projectsAsync.hasError;
    final projects = projectsData ?? const <InfraProject>[];

    return Scaffold(
      backgroundColor: InfraColors.background,
      body: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          padding: InfraSpacing.screenWide,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (name == null)
                        const SkeletonBox(width: 240, height: 28, radius: 6)
                      else
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: InfraType.display,
                        ),
                      const SizedBox(height: InfraSpacing.xxs),
                      const Text(
                        'Finance and infrastructure operations',
                        style: InfraType.supporting,
                      ),
                    ],
                  ),
                ),
                if (canCreateProjects)
                  FilledButton.icon(
                    onPressed: () => context.push(AppRoutes.newProject),
                    icon: const Icon(Icons.add_business_outlined),
                    label: const Text('New project'),
                  ),
              ],
            ),
            const SizedBox(height: InfraSpacing.lg),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 1100
                    ? 5
                    : constraints.maxWidth >= 820
                    ? 3
                    : 2;
                return GridView.count(
                  crossAxisCount: columns,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: InfraSpacing.sm,
                  mainAxisSpacing: InfraSpacing.sm,
                  childAspectRatio: columns == 5 ? 1.55 : 1.7,
                  children: summaryData == null
                      ? List.generate(
                          5,
                          (_) => const KpiCardSkeleton(radius: 16),
                        )
                      : [
                          _DesktopKpi(
                            label: 'Total Projects',
                            value: '${summaryData.totalProjects}',
                            icon: Icons.business_outlined,
                            color: InfraColors.royalBlue,
                          ),
                          _DesktopKpi(
                            label: 'Active',
                            value: '${summaryData.activeProjects}',
                            icon: Icons.construction_outlined,
                            color: InfraColors.green,
                          ),
                          _MoneyKpi(
                            label: 'Net Investments',
                            paise: summaryData.totalInvestmentPaise,
                            icon: Icons.savings_outlined,
                            color: InfraColors.gold,
                          ),
                          _MoneyKpi(
                            label: 'Expenses',
                            paise: summaryData.totalExpensePaise,
                            icon: Icons.receipt_long_outlined,
                            color: InfraColors.red,
                          ),
                          _MoneyKpi(
                            label: 'Govt Pending',
                            paise: summaryData.pendingGovtFundsPaise,
                            icon: Icons.pending_actions_outlined,
                            color: InfraColors.orange,
                          ),
                        ],
                );
              },
            ),
            const SizedBox(height: InfraSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: _DashboardPanel(
                    title: 'My Projects',
                    icon: Icons.apartment_outlined,
                    child: projectsLoading
                        ? const _ProjectsSkeleton(count: 4, height: 40)
                        : projects.isEmpty
                        ? const EmptyState(
                            icon: Icons.business_outlined,
                            title: 'No projects yet',
                          )
                        : Column(
                            children: [
                              for (final project in projects)
                                _ProjectSummaryRow(project: project),
                            ],
                          ),
                  ),
                ),
                const SizedBox(width: InfraSpacing.md),
                Expanded(
                  flex: 2,
                  child: _DashboardPanel(
                    title: 'Government Funds',
                    icon: Icons.account_balance_outlined,
                    child: summaryData == null
                        ? const _MoneyLinesSkeleton()
                        : Column(
                            children: [
                              _MoneyLine(
                                label: 'Sanctioned',
                                paise: summaryData.totalGovtSanctionedPaise,
                                color: InfraColors.royalBlue,
                              ),
                              _MoneyLine(
                                label: 'Received',
                                paise: summaryData.totalGovtReceivedPaise,
                                color: InfraColors.green,
                              ),
                              const Divider(),
                              _MoneyLine(
                                label: 'Pending',
                                paise: summaryData.pendingGovtFundsPaise,
                                color: InfraColors.orange,
                              ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardPanel extends StatelessWidget {
  const _DashboardPanel({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: InfraSpacing.card,
      decoration: BoxDecoration(
        color: InfraColors.surface,
        borderRadius: InfraRadius.lgAll,
        border: Border.all(color: InfraColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: InfraColors.navy),
              const SizedBox(width: InfraSpacing.xs),
              Expanded(child: Text(title, style: InfraType.section)),
            ],
          ),
          const SizedBox(height: InfraSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _ProjectSummaryRow extends StatelessWidget {
  const _ProjectSummaryRow({required this.project});

  final InfraProject project;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: InfraRadius.mdAll,
      onTap: () =>
          context.push(AppRoutes.projectDetail(project.id), extra: project),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: InfraType.cardTitle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Estimated ${Money.fromPaise(project.totalEstimatedCostPaise).formatCompactInr()} · Expenses ${Money.fromPaise(project.totalExpensePaise).formatCompactInr()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: InfraType.metadata,
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: ProjectProgressBar(
                percent: project.financialProgressPercent,
              ),
            ),
            const SizedBox(width: InfraSpacing.sm),
            SizedBox(
              width: 116,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Net Invested', style: InfraType.metadata),
                  AmountText(
                    paise: project.netInvestmentPaise,
                    compact: true,
                    color: InfraColors.gold,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoneyLine extends StatelessWidget {
  const _MoneyLine({
    required this.label,
    required this.paise,
    required this.color,
  });

  final String label;
  final int paise;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: InfraType.label)),
          AmountText(paise: paise, compact: true, color: color, size: 15),
        ],
      ),
    );
  }
}

class _DesktopKpi extends StatelessWidget {
  const _DesktopKpi({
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
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: InfraColors.surface,
          borderRadius: InfraRadius.lgAll,
          border: Border.all(color: InfraColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const Spacer(),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: InfraType.amount.copyWith(color: color, fontSize: 22),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: InfraType.caption.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoneyKpi extends StatelessWidget {
  const _MoneyKpi({
    required this.label,
    required this.paise,
    required this.icon,
    required this.color,
  });

  final String label;
  final int paise;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return _DesktopKpi(
      label: label,
      value: Money.fromPaise(paise).formatCompactInr(),
      icon: icon,
      color: color,
    );
  }
}

class _HeroHeader extends StatelessWidget {
  const _HeroHeader({required this.orgName});

  final String? orgName;

  @override
  Widget build(BuildContext context) {
    final name = orgName;
    return Container(
      padding: EdgeInsets.fromLTRB(
        InfraSpacing.lg,
        MediaQuery.of(context).padding.top + InfraSpacing.lg,
        InfraSpacing.lg,
        InfraSpacing.xl,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [InfraColors.navy, InfraColors.navyMid],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(InfraRadius.xl),
          bottomRight: Radius.circular(InfraRadius.xl),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const NavdreamLogo(
                size: 42,
                borderRadius: BorderRadius.all(Radius.circular(12)),
                showBorder: true,
              ),
              const SizedBox(width: InfraSpacing.sm),
              Expanded(
                child: name == null
                    ? const SkeletonBox(width: 150, height: 20, radius: 6)
                    : FittedBox(
                        alignment: Alignment.centerLeft,
                        fit: BoxFit.scaleDown,
                        child: Text(
                          name,
                          maxLines: 1,
                          style: InfraType.screenTitle.copyWith(
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
              ),
            ],
          ),
          const SizedBox(height: InfraSpacing.lg),
          Text(
            'Welcome to',
            style: InfraType.supporting.copyWith(color: Colors.white70),
          ),
          if (name == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: SkeletonBox(width: 210, height: 26, radius: 6),
            )
          else
            Text(
              name,
              style: InfraType.display.copyWith(
                color: InfraColors.gold,
                fontSize: 26,
              ),
            ),
          const SizedBox(height: InfraSpacing.xxs),
          Text(
            AppConstants.appTagline,
            style: InfraType.caption.copyWith(color: Colors.white70),
          ),
        ],
      ),
    );
  }
}

class _KpiRow extends StatelessWidget {
  const _KpiRow({required this.summary});

  final InfraDashboardSummary? summary;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: InfraSpacing.sm,
      mainAxisSpacing: InfraSpacing.sm,
      childAspectRatio: 1.5,
      children: s == null
          ? const [
              KpiCardSkeleton(),
              KpiCardSkeleton(),
              KpiCardSkeleton(),
              KpiCardSkeleton(),
            ]
          : [
              KpiCard(
                label: 'Total Projects',
                value: '${s.totalProjects}',
                icon: Icons.business_outlined,
                color: InfraColors.royalBlue,
              ),
              KpiCard(
                label: 'Active Projects',
                value: '${s.activeProjects}',
                icon: Icons.construction_outlined,
                color: InfraColors.green,
              ),
              KpiCard(
                label: 'Total Net Investment',
                value: _compact(s.totalInvestmentPaise),
                icon: Icons.savings_outlined,
                color: InfraColors.gold,
              ),
              KpiCard(
                label: 'Total Received',
                value: _compact(s.totalGovtReceivedPaise),
                icon: Icons.account_balance_outlined,
                color: InfraColors.orange,
              ),
            ],
    );
  }

  String _compact(int paise) {
    // Reuse Money compact formatting through AmountText would need a widget;
    // here we format inline for the KPI value string.
    final rupees = paise / 100.0;
    if (rupees >= 10000000) {
      return '₹${(rupees / 10000000).toStringAsFixed(2)} Cr';
    }
    if (rupees >= 100000) {
      return '₹${(rupees / 100000).toStringAsFixed(2)} Lakh';
    }
    return '₹${rupees.toStringAsFixed(0)}';
  }
}

class _ProjectsList extends StatelessWidget {
  const _ProjectsList({
    required this.projectsAsync,
    required this.cachedProjects,
    required this.canCreateProjects,
  });

  final AsyncValue<List<InfraProject>> projectsAsync;
  final List<InfraProject>? cachedProjects;
  final bool canCreateProjects;

  @override
  Widget build(BuildContext context) {
    // Prefer live data, fall back to cached projects while loading so the list
    // is never blank on a cold start. Only show the spinner/error when there is
    // nothing to display yet.
    final projects = projectsAsync.value ?? cachedProjects;
    if (projects == null) {
      return projectsAsync.hasError
          ? ErrorStateView(
              message: 'Could not load projects: ${projectsAsync.error}',
            )
          : const _ProjectsSkeleton();
    }
    if (projects.isEmpty) {
      return EmptyState(
        icon: Icons.business_outlined,
        title: 'No projects yet',
        message: canCreateProjects
            ? 'Tap "Add Project" to create your first infrastructure project.'
            : 'No infrastructure projects are available yet.',
      );
    }
    return Column(
      children: projects
          .map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: InfraSpacing.sm),
              child: ProjectCard(project: p),
            ),
          )
          .toList(),
    );
  }
}

class _ProjectsSkeleton extends StatelessWidget {
  const _ProjectsSkeleton({this.count = 3, this.height = 88});

  final int count;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < count; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: InfraSpacing.sm),
            child: SkeletonBox(height: height, radius: 16),
          ),
      ],
    );
  }
}

class _MoneyLinesSkeleton extends StatelessWidget {
  const _MoneyLinesSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < 3; i++)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Expanded(child: SkeletonBox(height: 12)),
                SizedBox(width: 16),
                SkeletonBox(width: 70, height: 12),
              ],
            ),
          ),
      ],
    );
  }
}

class ProjectCard extends StatelessWidget {
  const ProjectCard({super.key, required this.project});

  final InfraProject project;

  @override
  Widget build(BuildContext context) {
    final location = [
      project.locationCity,
      project.locationState,
    ].where((e) => (e ?? '').isNotEmpty).join(', ');
    return Card(
      child: InkWell(
        borderRadius: InfraRadius.lgAll,
        onTap: () =>
            context.push(AppRoutes.projectDetail(project.id), extra: project),
        child: Padding(
          padding: InfraSpacing.card,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 340;
              final identity = Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      project.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: InfraType.cardTitle,
                    ),
                    if (location.isNotEmpty)
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: InfraColors.textSecondary,
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: InfraType.caption,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: InfraSpacing.xs),
                    ProjectProgressBar(
                      percent: project.financialProgressPercent,
                    ),
                  ],
                ),
              );
              final amounts = Column(
                crossAxisAlignment: stacked
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.end,
                children: [
                  const Text('Estimated Cost', style: InfraType.metadata),
                  AmountText(
                    paise: project.totalEstimatedCostPaise,
                    compact: true,
                    size: 13,
                    color: InfraColors.navy,
                  ),
                  const SizedBox(height: InfraSpacing.xxs),
                  const Text('Net Invested', style: InfraType.metadata),
                  AmountText(
                    paise: project.netInvestmentPaise,
                    compact: true,
                    size: 13,
                    color: InfraColors.gold,
                  ),
                  const SizedBox(height: InfraSpacing.xxs),
                  const Text('Received', style: InfraType.metadata),
                  AmountText(
                    paise: project.totalGovtReceivedPaise,
                    compact: true,
                    size: 13,
                    color: InfraColors.green,
                  ),
                ],
              );

              if (stacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _ProjectGlyph(),
                        const SizedBox(width: InfraSpacing.sm),
                        identity,
                      ],
                    ),
                    const SizedBox(height: InfraSpacing.sm),
                    amounts,
                  ],
                );
              }

              return Row(
                children: [
                  _ProjectGlyph(),
                  const SizedBox(width: InfraSpacing.sm),
                  identity,
                  const SizedBox(width: 10),
                  amounts,
                  const Icon(
                    Icons.chevron_right,
                    color: InfraColors.textSecondary,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ProjectGlyph extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: InfraColors.royalBlue.withValues(alpha: 0.1),
        borderRadius: InfraRadius.mdAll,
      ),
      child: const Icon(Icons.apartment, color: InfraColors.royalBlue),
    );
  }
}
