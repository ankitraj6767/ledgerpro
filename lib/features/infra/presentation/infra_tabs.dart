import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/constants/app_constants.dart';
import '../../../app/theme/infra_theme.dart';
import '../../../core/money/money.dart';
import '../../../core/security/app_session_controller.dart';
import '../../../core/refresh/pull_to_refresh.dart';
import '../../../core/update/presentation/update_prompt.dart';
import '../../../core/update/update_controller.dart';
import '../../../core/update/update_service.dart';
import '../../../data/repositories/infra_repository.dart';
import '../../../shared/components/infra_components.dart';
import '../../../shared/components/navdream_logo.dart';
import '../../../shared/models/infra_models.dart';

/// Global expenses tab: pick a project to view/add expenses.
class GlobalExpensesScreen extends ConsumerWidget {
  const GlobalExpensesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(projectsProvider);
    final cachedProjects = ref.watch(cachedDashboardProvider)?.projects;
    return Scaffold(
      appBar: AppBar(title: const Text('Expenses')),
      body: projectsAsync.when(
        loading: () => cachedProjects == null
            ? const Center(child: CircularProgressIndicator())
            : _projectExpenseList(context, ref, cachedProjects),
        error: (e, _) => cachedProjects == null
            ? ErrorStateView(
                message: 'Could not load projects: $e',
                onRetry: () => ref.invalidate(projectsProvider),
              )
            : _projectExpenseList(context, ref, cachedProjects),
        data: (projects) => _projectExpenseList(context, ref, projects),
      ),
    );
  }

  Widget _projectExpenseList(
    BuildContext context,
    WidgetRef ref,
    List<InfraProject> projects,
  ) {
    if (projects.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ref.refreshWorkspace(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No projects yet',
              message: 'Create a project to start tracking expenses.',
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.refreshWorkspace(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: InfraSpacing.screen,
        children: [
          const Text(
            'Select a project to view or add expenses',
            style: InfraType.supporting,
          ),
          const SizedBox(height: InfraSpacing.sm),
          ...projects.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: InfraSpacing.sm),
              child: Card(
                child: ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: InfraColors.royalBlue.withValues(alpha: 0.1),
                      borderRadius: InfraRadius.mdAll,
                    ),
                    child: const Icon(
                      Icons.business_outlined,
                      color: InfraColors.royalBlue,
                    ),
                  ),
                  title: Text(p.name, style: InfraType.cardTitle),
                  subtitle: Text(
                    'Total expenses: ${Money.fromPaise(p.totalExpensePaise).formatInr()}',
                    style: InfraType.supporting.copyWith(
                      fontFeatures: InfraType.tabular,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(
                    AppRoutes.projectDetail(
                      p.id,
                      tab: AppRoutes.projectDetailExpensesTab,
                    ),
                    extra: p,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Global reports tab.
class GlobalReportsScreen extends ConsumerWidget {
  const GlobalReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(projectsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: projectsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorStateView(
          message: 'Could not load projects: $e',
          onRetry: () => ref.invalidate(projectsProvider),
        ),
        data: (projects) {
          if (projects.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => ref.refreshWorkspace(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 120),
                  EmptyState(
                    icon: Icons.bar_chart_outlined,
                    title: 'No data for reports yet',
                    message: 'Create a project to generate financial reports.',
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () => ref.refreshWorkspace(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: InfraSpacing.screen,
              children: [
                const Text('Project reports', style: InfraType.section),
                const SizedBox(height: InfraSpacing.sm),
                ...projects.map(
                  (p) => Padding(
                    padding: const EdgeInsets.only(bottom: InfraSpacing.sm),
                    child: Card(
                      child: ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: InfraColors.royalBlue.withValues(alpha: 0.1),
                            borderRadius: InfraRadius.mdAll,
                          ),
                          child: const Icon(
                            Icons.picture_as_pdf_outlined,
                            color: InfraColors.royalBlue,
                          ),
                        ),
                        title: Text(p.name, style: InfraType.cardTitle),
                        subtitle: const Text('PDF reports'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push(
                          AppRoutes.projectReports(p.id),
                          extra: p,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Profile / settings tab.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orgAsync = ref.watch(organizationProfileProvider);
    final permissions = ref.watch(currentOrgPermissionsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: RefreshIndicator(
        onRefresh: () => ref.refreshWorkspace(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: InfraSpacing.screen,
          children: [
            Card(
              child: Padding(
                padding: InfraSpacing.card,
                child: Row(
                  children: [
                    const NavdreamLogo(
                      size: 56,
                      borderRadius: BorderRadius.all(Radius.circular(16)),
                      showBorder: true,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            orgAsync.value?.name ?? AppConstants.appName,
                            style: InfraType.section.copyWith(fontSize: 18),
                          ),
                          Text(
                            orgAsync.value?.ownerName ?? 'Owner',
                            style: InfraType.supporting,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: InfraSpacing.md),
            const Padding(
              padding: EdgeInsets.only(bottom: InfraSpacing.xs, left: 4),
              child: Text('Workspace', style: InfraType.caption),
            ),
            if (permissions.canEditSettings)
              _tile(
                context,
                Icons.settings_outlined,
                'Settings',
                AppRoutes.settings,
              ),
            if (permissions.canManageUsers)
              _tile(
                context,
                Icons.group_outlined,
                'Customers',
                AppRoutes.customers,
              ),
            if (permissions.canViewAuditLogs)
              _tile(
                context,
                Icons.manage_search_outlined,
                'Audit logs',
                AppRoutes.auditLogs,
              ),
            _tile(context, Icons.lock_outline, 'App lock', AppRoutes.appLock),
            const _AppUpdateTile(),
            const SizedBox(height: InfraSpacing.md),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: InfraColors.red,
                side: BorderSide(color: InfraColors.red.withValues(alpha: 0.35)),
              ),
              onPressed: () async {
                await ref.read(appSessionControllerProvider).signOut();
                if (context.mounted) context.go(AppRoutes.login);
              },
              icon: const Icon(Icons.logout),
              label: const Text('Sign out'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String label, String route) {
    return Padding(
      padding: const EdgeInsets.only(bottom: InfraSpacing.xs),
      child: Card(
        child: ListTile(
          leading: Icon(icon, color: InfraColors.navy),
          title: Text(label, style: InfraType.cardTitle),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(route),
        ),
      ),
    );
  }
}

/// Profile row showing the installed version and a manual "check for updates"
/// action. Tapping it runs a check and either opens the update prompt or
/// confirms the app is current.
class _AppUpdateTile extends ConsumerWidget {
  const _AppUpdateTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versionAsync = ref.watch(currentAppVersionProvider);
    final state = ref.watch(updateControllerProvider);

    final versionLabel = versionAsync.maybeWhen(
      data: (version) => version.displayLabel,
      orElse: () => '',
    );
    final hasUpdate = state.hasUpdate;
    final checking = state.isChecking;

    final subtitle = hasUpdate
        ? 'Update available — version ${state.release?.version ?? ''}'
        : versionLabel.isEmpty
        ? 'Check for updates'
        : 'Version $versionLabel';

    return Padding(
      padding: const EdgeInsets.only(bottom: InfraSpacing.xs),
      child: Card(
        child: ListTile(
          leading: Icon(
            Icons.system_update_alt,
            color: hasUpdate ? InfraColors.royalBlue : InfraColors.navy,
          ),
          title: const Text('App updates', style: InfraType.cardTitle),
          subtitle: Text(subtitle),
          trailing: checking
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  hasUpdate ? Icons.download : Icons.refresh,
                  color: hasUpdate ? InfraColors.royalBlue : null,
                ),
          onTap: checking ? null : () => _check(context, ref),
        ),
      ),
    );
  }

  Future<void> _check(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(updateControllerProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);

    final result = await controller.checkNow();
    if (!context.mounted) return;

    final checkError = ref.read(updateControllerProvider).checkError;
    if (checkError != null) {
      messenger.showSnackBar(SnackBar(content: Text(checkError)));
      return;
    }

    if (result != null && result.hasUpdate) {
      await showUpdateDialog(context);
    } else if (result?.status == UpdateStatus.unsupportedPlatform) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('In-app updates aren\'t supported on this platform.'),
        ),
      );
    } else {
      messenger.showSnackBar(
        const SnackBar(content: Text('You\'re on the latest version.')),
      );
    }
  }
}
