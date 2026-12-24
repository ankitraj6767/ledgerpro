import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/infra_theme.dart';
import '../../../core/refresh/pull_to_refresh.dart';
import '../../../data/repositories/infra_repository.dart';
import '../../../shared/components/infra_components.dart';
import '../../../shared/widgets/access_denied_screen.dart';

class AuditLogsScreen extends ConsumerWidget {
  const AuditLogsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roleAsync = ref.watch(currentOrgRoleProvider);
    if (roleAsync.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!ref.watch(currentOrgPermissionsProvider).canViewAuditLogs) {
      return const AccessDeniedScreen();
    }

    final logsAsync = ref.watch(infraAuditLogsProvider);
    final dateFormat = DateFormat('dd MMM yyyy HH:mm');

    return Scaffold(
      appBar: AppBar(title: const Text('Audit logs')),
      body: logsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorStateView(
          message: 'Could not load audit logs: $e',
          onRetry: () => ref.invalidate(infraAuditLogsProvider),
        ),
        data: (logs) {
          if (logs.isEmpty) {
            return RefreshIndicator(
              onRefresh: () {
                ref.invalidate(infraAuditLogsProvider);
                return ref.awaitRefresh(ref.read(infraAuditLogsProvider.future));
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 120),
                  EmptyState(
                    icon: Icons.manage_search_outlined,
                    title: 'No audit activity yet',
                    message: 'Project changes will be recorded here.',
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () {
              ref.invalidate(infraAuditLogsProvider);
              return ref.awaitRefresh(ref.read(infraAuditLogsProvider.future));
            },
            child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: InfraSpacing.screen,
            itemCount: logs.length,
            itemBuilder: (context, index) {
              final log = logs[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: InfraSpacing.xs),
                child: Card(
                  child: ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: InfraColors.navy.withValues(alpha: 0.08),
                        borderRadius: InfraRadius.mdAll,
                      ),
                      child: const Icon(
                        Icons.manage_search_outlined,
                        color: InfraColors.navy,
                      ),
                    ),
                    title: Text(
                      '${log.action} · ${log.entityTable}',
                      style: InfraType.cardTitle,
                    ),
                    subtitle: Text(dateFormat.format(log.createdAt.toLocal())),
                  ),
                ),
              );
            },
            ),
          );
        },
      ),
    );
  }
}
