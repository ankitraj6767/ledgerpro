import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/constants/app_constants.dart';
import '../components/infra_components.dart';

class AccessDeniedScreen extends StatelessWidget {
  const AccessDeniedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Access denied')),
      body: EmptyState(
        icon: Icons.lock_outline,
        title: 'You do not have permission to perform this action.',
        action: FilledButton.icon(
          onPressed: () => context.go(AppRoutes.home),
          icon: const Icon(Icons.home_outlined),
          label: const Text('Go home'),
        ),
      ),
    );
  }
}
