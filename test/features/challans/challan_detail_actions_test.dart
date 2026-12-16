import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerpro_mobile/data/repositories/infra_repository.dart';
import 'package:ledgerpro_mobile/features/challans/application/challan_providers.dart';
import 'package:ledgerpro_mobile/features/challans/data/challan_repository.dart';
import 'package:ledgerpro_mobile/features/challans/domain/challan_models.dart';
import 'package:ledgerpro_mobile/features/challans/domain/challan_status.dart';
import 'package:ledgerpro_mobile/features/challans/presentation/challan_detail_screen.dart';
import 'package:ledgerpro_mobile/shared/models/infra_models.dart';
import 'package:mocktail/mocktail.dart';

class _MockChallanRepository extends Mock implements ChallanRepository {}

/// Actions available on the challan detail screen.
///
/// Downloading a PDF is a read-only action, so unlike deleting it must be
/// offered to every role that can open the screen at all.
void main() {
  final challan = EPassChallan(
    id: 'challan-1',
    organizationId: 'org',
    projectId: 'project-1',
    financialYear: '2026-2027',
    challanNumber: '241381260603123853167',
    normalizedChallanNumber: '241381260603123853167',
    portalMineralName: 'SAND',
    quantity: 39.23,
    quantityUnit: 'INMT',
    vehicleNumber: 'BR09PB4263',
    normalizedVehicleNumber: 'BR09PB4263',
    verificationStatus: ChallanVerificationStatus.portalCaptured,
    verificationMethod: ChallanVerificationMethod.webviewHumanVerification,
    challanDate: DateTime.utc(2026, 6, 3, 7, 8),
    projectName: 'Madhubani Bus Stand',
    createdAt: DateTime.utc(2026, 6, 3, 8),
  );

  Future<void> pumpDetail(
    WidgetTester tester, {
    OrgMemberRole role = OrgMemberRole.owner,
    EPassChallan? record,
    ChallanRepository? repository,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(430, 1400);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentOrgPermissionsProvider.overrideWithValue(
            OrgPermissions(role, currentUserId: 'user-1'),
          ),
          projectsProvider.overrideWith((ref) async => const []),
          if (repository != null)
            challanRepositoryProvider.overrideWithValue(repository),
          challanByIdProvider(
            'challan-1',
          ).overrideWith((ref) async => record ?? challan),
        ],
        child: const MaterialApp(
          home: ChallanDetailScreen(challanId: 'challan-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'portal detail keeps the challan and upload timestamps separate',
    (tester) async {
      await pumpDetail(
        tester,
        record: challan.copyWith(
          challanDate: DateTime.utc(2026, 10, 6, 18, 30),
          createdAt: DateTime.utc(2026, 12, 15, 18, 31),
        ),
      );
      expect(find.text('07 Oct 2026 IST'), findsOneWidget);
      expect(find.text('Uploaded to app'), findsOneWidget);
      expect(find.text('16 Dec 2026, 12:01 AM IST'), findsOneWidget);
      expect(find.text('Saved at'), findsNothing);
    },
  );

  testWidgets('the challan renders with a PDF download action', (tester) async {
    await pumpDetail(tester);

    expect(find.text('Challan Details'), findsOneWidget);
    expect(find.text('241381260603123853167'), findsWidgets);

    final download = find.widgetWithIcon(
      IconButton,
      Icons.picture_as_pdf_outlined,
    );
    expect(download, findsOneWidget);
    expect(tester.widget<IconButton>(download).onPressed, isNotNull);
  });

  testWidgets('a read-only role can still download the PDF but cannot delete', (
    tester,
  ) async {
    await pumpDetail(tester, role: OrgMemberRole.customer);

    expect(
      find.widgetWithIcon(IconButton, Icons.picture_as_pdf_outlined),
      findsOneWidget,
    );
    // No overflow menu means no delete entry.
    expect(find.byType(PopupMenuButton<String>), findsNothing);
  });

  testWidgets('an owner also gets delete alongside the download', (
    tester,
  ) async {
    await pumpDetail(tester);

    expect(find.byType(PopupMenuButton<String>), findsOneWidget);
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();

    expect(find.text('Download PDF'), findsOneWidget);
    expect(find.text('Delete challan'), findsOneWidget);
  });

  testWidgets('a missing challan offers no actions at all', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentOrgPermissionsProvider.overrideWithValue(
            OrgPermissions(OrgMemberRole.owner, currentUserId: 'user-1'),
          ),
          projectsProvider.overrideWith((ref) async => const []),
          challanByIdProvider('challan-1').overrideWith((ref) async => null),
        ],
        child: const MaterialApp(
          home: ChallanDetailScreen(challanId: 'challan-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Challan not found'), findsOneWidget);
    expect(
      find.widgetWithIcon(IconButton, Icons.picture_as_pdf_outlined),
      findsNothing,
    );
  });

  testWidgets('requires confirmation before unmarking paid royalty', (
    tester,
  ) async {
    final repository = _MockChallanRepository();
    final paidChallan = challan.copyWith(
      royaltyPaid: true,
      royaltyPaidAt: DateTime.utc(2026, 6, 3),
    );
    when(
      () => repository.updateRoyaltyPaid(
        challanId: any(named: 'challanId'),
        royaltyPaid: any(named: 'royaltyPaid'),
      ),
    ).thenAnswer((_) async => paidChallan.copyWith(royaltyPaid: false));

    await pumpDetail(tester, record: paidChallan, repository: repository);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(find.text('Unmark government royalty?'), findsOneWidget);
    expect(find.text('Keep marked paid'), findsOneWidget);
    expect(find.text('Unmark as unpaid'), findsOneWidget);
    verifyNever(
      () => repository.updateRoyaltyPaid(
        challanId: 'challan-1',
        royaltyPaid: false,
      ),
    );

    await tester.tap(find.text('Keep marked paid'));
    await tester.pumpAndSettle();
    verifyNever(
      () => repository.updateRoyaltyPaid(
        challanId: 'challan-1',
        royaltyPaid: false,
      ),
    );

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unmark as unpaid'));
    await tester.pumpAndSettle();

    verify(
      () => repository.updateRoyaltyPaid(
        challanId: 'challan-1',
        royaltyPaid: false,
      ),
    ).called(1);
  });
}
