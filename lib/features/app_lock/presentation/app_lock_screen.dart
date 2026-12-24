import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/constants/app_constants.dart';
import '../../../app/theme/infra_theme.dart';
import '../../../core/security/app_session_controller.dart';
import '../../../shared/components/infra_components.dart';

class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  final _pinController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _biometric = true;
  bool _biometricSupported = false;
  bool _checkingBiometric = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadBiometricSupport();
  }

  @override
  void dispose() {
    _pinController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.read(appSessionControllerProvider);
    // When there is no PIN yet and the user is signed in, this screen is the
    // mandatory one-time setup step, so we hide the back button.
    final isMandatorySetup = controller.isAuthenticated && !controller.hasPin;

    return Scaffold(
      appBar: AppBar(
        title: Text(isMandatorySetup ? 'Set up app lock' : 'App lock'),
        automaticallyImplyLeading: !isMandatorySetup,
      ),
      body: ResponsiveFormArea(
        child: ListView(
          padding: const EdgeInsets.all(InfraSpacing.lg),
          children: [
            Text(
              'Protect local ledger data',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: InfraSpacing.xs),
            Text(
              isMandatorySetup
                  ? 'Create a PIN so you can quickly unlock next time without signing in again.'
                  : 'PIN is stored as a salted hash on this device.',
              style: InfraType.supporting,
            ),
            const SizedBox(height: InfraSpacing.lg),
            TextField(
              controller: _pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 8,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Set PIN (4 to 8 digits)',
                prefixIcon: Icon(Icons.password_outlined),
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 8,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Confirm PIN',
                prefixIcon: Icon(Icons.password_outlined),
                counterText: '',
              ),
            ),
            SwitchListTile(
              value: _biometricSupported && _biometric,
              onChanged: _biometricSupported
                  ? (value) => setState(() => _biometric = value)
                  : null,
              title: Text('Enable $_biometricLabel unlock'),
              subtitle: Text(_biometricSubtitle),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.lock_outline),
              label: Text(
                isMandatorySetup ? 'Save and continue' : 'Save app lock',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(appSessionControllerProvider);
    final pin = _pinController.text.trim();
    final confirm = _confirmController.text.trim();

    if (pin != confirm) {
      messenger.showSnackBar(
        const SnackBar(content: Text('PINs do not match.')),
      );
      return;
    }

    setState(() => _saving = true);
    final wasMandatorySetup = controller.isAuthenticated && !controller.hasPin;

    try {
      await controller.lockService.setPin(pin);
      await controller.lockService.setBiometricEnabled(
        enabled: _biometricSupported && _biometric,
      );
      await controller.refreshLockSettings();
      // Setting a PIN implicitly unlocks the current session.
      controller.markUnlocked();

      if (!mounted) return;
      messenger.showSnackBar(const SnackBar(content: Text('App lock saved')));

      if (wasMandatorySetup) {
        context.go(AppRoutes.home);
      } else if (context.canPop()) {
        context.pop();
      }
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _loadBiometricSupport() async {
    final controller = ref.read(appSessionControllerProvider);
    final supported = await controller.lockService.canUseBiometrics();
    if (!mounted) return;
    setState(() {
      _biometricSupported = supported;
      _biometric = supported;
      _checkingBiometric = false;
    });
  }

  String get _biometricLabel {
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => 'Touch ID / Face ID',
      TargetPlatform.windows => 'Windows Hello',
      TargetPlatform.android => 'Biometric',
      _ => 'Biometric',
    };
  }

  String get _biometricSubtitle {
    if (_checkingBiometric) return 'Checking device support...';
    if (_biometricSupported) return 'Uses $_biometricLabel when available.';
    return 'Biometric unlock is not available on this device.';
  }
}
