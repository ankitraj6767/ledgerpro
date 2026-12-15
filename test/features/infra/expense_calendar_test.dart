import 'dart:convert';

import 'package:fleather/fleather.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ledgerpro_mobile/app/theme/infra_theme.dart';
import 'package:ledgerpro_mobile/data/repositories/infra_repository.dart';
import 'package:ledgerpro_mobile/features/infra/domain/expense_calendar.dart';
import 'package:ledgerpro_mobile/features/infra/presentation/infra_forms.dart';
import 'package:ledgerpro_mobile/features/infra/presentation/project_detail_screen.dart';
import 'package:ledgerpro_mobile/shared/models/infra_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const project = InfraProject(id: 'p', organizationId: 'org', name: 'School');

ProjectExpense expense(String id, DateTime? date) => ProjectExpense(
  id: id,
  projectId: 'p',
  expenseDate: date,
  category: 'Site expenses',
  subcategory: 'Design & drawing',
  amountPaise: 12345,
);

void main() {
  test(
    'one recorded day per date, excluding deleted, undated, foreign and future expenses',
    () {
      final now = DateTime(2024, 3, 2, 2);
      final calendar =
          ExpenseCalendar(project.copyWith(startDate: DateTime(2024, 2, 28)), [
            expense('1', DateTime.utc(2024, 2, 29, 23)),
            expense('2', DateTime(2024, 2, 29, 9)),
            expense('3', now).copyWith(deletedAt: now),
            expense('4', null).copyWith(createdAt: now),
            expense('5', now).copyWith(projectId: 'other'),
            expense('6', DateTime(2024, 3, 3)),
          ], now);
      expect(calendar.latest, DateTime(2024, 2, 29));
      expect(calendar.entries[calendar.latest], hasLength(2));
      expect(calendar.recordedDays, 1);
      expect(calendar.emptyDays, [
        DateTime(2024, 3, 2),
        DateTime(2024, 3),
        DateTime(2024, 2, 28),
      ]);
    },
  );

  test('without a start date, keep earlier gaps and imported expenses', () {
    final now = DateTime(2025, 1, 2);
    final created = project.copyWith(createdAt: DateTime(2025, 1));
    expect(ExpenseCalendar(project, [], now).emptyDays, [now]);
    expect(ExpenseCalendar(created, [], now).emptyDays, hasLength(2));
    expect(ExpenseCalendar(created, [expense('1', now)], now).emptyDays, [
      DateTime(2025, 1),
    ]);
    final calendar = ExpenseCalendar(created, [
      expense('1', DateTime(2024, 12, 31)),
    ], now);
    expect(calendar.start, DateTime(2024, 12, 31));
    expect(calendar.emptyDays, hasLength(2));
    expect(
      ExpenseCalendar(
        project.copyWith(startDate: DateTime(2026)),
        [],
        now,
      ).emptyDays,
      isEmpty,
    );
  });

  test(
    'actual end stops tracking, outlying transactions remain accessible',
    () {
      final calendar = ExpenseCalendar(
        project.copyWith(
          startDate: DateTime(2025, 1, 2),
          actualEndDate: DateTime(2025, 1, 3),
        ),
        [
          expense('1', DateTime(2024, 12, 31)),
          expense('2', DateTime(2025, 1, 5)),
        ],
        DateTime(2025, 1, 8),
      );
      expect(calendar.emptyDays, [DateTime(2025, 1, 3), DateTime(2025, 1, 2)]);
      expect(calendar.selectable(DateTime(2025, 1, 4)), isFalse);
      expect(calendar.selectable(DateTime(2024, 12, 31)), isTrue);
      expect(calendar.last, DateTime(2025, 1, 5));
    },
  );

  test(
    'repository reads the older page even when the first 1,000 expenses share a day',
    () async {
      final offsets = <int>[];
      final client = SupabaseClient(
        'https://example.invalid',
        'test',
        httpClient: MockClient((request) async {
          final params = request.url.queryParameters;
          expect(params['project_id'], 'eq.p');
          expect(params['deleted_at'], 'is.null');
          expect(params['order'], contains('id.'));
          final offset = int.parse(params['offset']!);
          offsets.add(offset);
          final rows = List.generate(
            offset == 0 ? 1000 : 1,
            (i) => {
              'id': '${offset + i}',
              'project_id': 'p',
              'expense_date': offset == 0 ? '2025-01-02' : '2025-01-01',
            },
          );
          return http.Response(
            jsonEncode(rows),
            206,
            request: request,
            headers: {
              'content-type': 'application/json',
              'content-range': '$offset-${offset + rows.length - 1}/1001',
            },
          );
        }),
      );
      addTearDown(client.dispose);
      final rows = await InfraRepository(client).fetchExpenses('p');
      expect(offsets, [0, 1000]);
      expect(rows, hasLength(1001));
      expect(rows.last.expenseDate, DateTime(2025, 1));
    },
  );

  final dated = project.copyWith(
    startDate: DateTime(2024, 2, 28),
    actualEndDate: DateTime(2024, 3, 2),
  );
  final rows = [
    expense('1', DateTime(2024, 3, 2)),
    expense('2', DateTime(2024, 3, 2)),
  ];

  Future<void> open(
    WidgetTester tester, {
    OrgMemberRole role = OrgMemberRole.owner,
    double width = 390,
    double height = 844,
    List<ProjectExpense>? entries,
  }) async {
    await tester.binding.setSurfaceSize(Size(width, height));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectsProvider.overrideWith((ref) async => [dated]),
          currentOrgPermissionsProvider.overrideWithValue(OrgPermissions(role)),
          currentOrgRoleProvider.overrideWith((ref) async => role),
          projectExpensesProvider(
            'p',
          ).overrideWith((ref) async => List.of(entries ?? rows)),
        ],
        child: MaterialApp(
          theme: InfraTheme.light(),
          localizationsDelegates: const [FleatherLocalizations.delegate],
          home: ProjectDetailScreen(
            projectId: 'p',
            initialProject: dated,
            initialTabIndex: 5,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'calendar follows Reports and opens a missed day in Add Expense',
    (tester) async {
      await open(tester, width: 320, height: 640);
      final tabs = tester.widget<TabBar>(find.byType(TabBar)).tabs.cast<Tab>();
      expect(tabs.map((t) => t.text).skip(4), ['Reports', 'Expense Calendar']);
      expect(find.text('1 of 4 days recorded'), findsOneWidget);
      expect(find.text('2 expenses  •  ₹246.90'), findsOneWidget);
      await tester.tap(find.text('Review 3 empty days ›'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Thu, 29 Feb 2024'));
      await tester.pumpAndSettle();
      expect(find.text('February 2024'), findsOneWidget);
      final add = find.text('Add expense for 29 Feb');
      expect(add.hitTestable(), findsOneWidget);
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ExpenseFormScreen>(find.byType(ExpenseFormScreen))
            .initialDate,
        DateTime(2024, 2, 29),
      );
      expect(find.text('2024-02-29'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'refresh clears a gap and restores it after the last expense is deleted',
    (tester) async {
      final entries = [...rows];
      await open(tester, entries: entries);
      await tester.tap(find.text('1'));
      await tester.pumpAndSettle();
      expect(find.text('No expenses recorded for this date.'), findsOneWidget);
      entries.add(expense('3', DateTime(2024, 3, 1)));
      await tester.tap(find.byTooltip('Refresh expenses'));
      await tester.pumpAndSettle();
      expect(find.text('2 of 4 days recorded'), findsOneWidget);
      expect(find.text('1 expense  •  ₹123.45'), findsOneWidget);
      entries.removeLast();
      await tester.tap(find.byTooltip('Refresh expenses'));
      await tester.pumpAndSettle();
      expect(find.text('1 of 4 days recorded'), findsOneWidget);
      expect(find.text('No expenses recorded for this date.'), findsOneWidget);
    },
  );

  testWidgets(
    'desktop viewer can navigate months and inspect dates without write actions',
    (tester) async {
      await open(tester, role: OrgMemberRole.viewer, width: 1200);
      expect(find.textContaining('Add expense for'), findsNothing);
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(find.text('February 2024'), findsOneWidget);
      await tester.tap(find.text('28'));
      await tester.pumpAndSettle();
      expect(find.text('Wednesday, 28 Feb 2024'), findsOneWidget);
      await tester.tap(find.text('2 Mar 2024'));
      await tester.pumpAndSettle();
      expect(find.text('March 2024'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );
}
