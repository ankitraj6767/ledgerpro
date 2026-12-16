import 'package:fleather/fleather.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerpro_mobile/app/theme/infra_theme.dart';
import 'package:ledgerpro_mobile/data/repositories/infra_repository.dart';
import 'package:ledgerpro_mobile/features/infra/presentation/infra_forms.dart';
import 'package:ledgerpro_mobile/shared/models/infra_models.dart';

void main() {
  testWidgets(
    'expense form keeps category and subcategory as separate fields',
    (tester) async {
      const project = InfraProject(
        id: 'project-1',
        organizationId: 'org-1',
        name: 'Test Project',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentOrgRoleProvider.overrideWith(
              (ref) async => OrgMemberRole.owner,
            ),
            currentOrgPermissionsProvider.overrideWithValue(
              const OrgPermissions(OrgMemberRole.owner),
            ),
            projectExpensesProvider(project.id).overrideWith(
              (ref) async => const [
                ProjectExpense(
                  id: 'expense-1',
                  projectId: 'project-1',
                  category: 'Labor',
                  subcategory: 'Unskilled Labor',
                ),
                ProjectExpense(
                  id: 'expense-2',
                  projectId: 'project-1',
                  category: 'Labor',
                  subcategory: 'Skilled Labor',
                ),
              ],
            ),
          ],
          child: const MaterialApp(home: ExpenseFormScreen(project: project)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Category'), findsOneWidget);
      expect(find.text('Subcategory'), findsOneWidget);
      expect(find.text('Category / use case'), findsNothing);
    },
  );

  testWidgets(
    'Windows Add Expense shows clickable suggestions while typing on a short laptop screen',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1024, 490));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const project = InfraProject(
        id: 'p',
        organizationId: 'org',
        name: 'Test',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentOrgRoleProvider.overrideWith(
              (ref) async => OrgMemberRole.owner,
            ),
            currentOrgPermissionsProvider.overrideWithValue(
              const OrgPermissions(OrgMemberRole.owner),
            ),
            projectExpensesProvider('p').overrideWith((ref) async => []),
          ],
          child: MaterialApp(
            theme: InfraTheme.light(),
            localizationsDelegates: const [FleatherLocalizations.delegate],
            home: const ExpenseFormScreen(project: project),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final editor = find.byType(FleatherField);
      final field = tester.widget<FleatherField>(editor);
      await tester.tapAt(tester.getTopLeft(editor) + const Offset(22, 24));
      await tester.pumpAndSettle();
      for (final text in ['O', 'Of', 'Off']) {
        final input =
            tester.state(find.byType(RawEditor)) as DeltaTextInputClient;
        input.updateEditingValueWithDeltas([
          TextEditingDeltaInsertion(
            oldText: field.controller.document.toPlainText(),
            textInserted: text[text.length - 1],
            insertionOffset: text.length - 1,
            selection: TextSelection.collapsed(offset: text.length),
            composing: TextRange.empty,
          ),
        ]);
        await tester.pumpAndSettle();
      }
      expect(field.controller.document.toPlainText(), 'Off\n');
      expect(find.text('Office'), findsOneWidget);
      expect(find.text('Office').hitTestable(), findsOneWidget);
      await tester.binding.setSurfaceSize(const Size(1024, 448));
      await tester.pumpAndSettle();
      expect(find.text('Official').hitTestable(), findsOneWidget);
      expect(
        tester.getBottomLeft(find.text('Official')).dy,
        lessThan(tester.getTopLeft(editor).dy + 14),
      );
      await tester.tap(find.text('Official'));
      await tester.pumpAndSettle();
      expect(field.controller.document.toPlainText(), 'Official\n');
      expect(field.focusNode!.hasFocus, isTrue);
      expect(find.text('Officials'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Officials'), findsNothing);
      expect(field.controller.document.toPlainText(), 'Official\n');
      await tester.pumpWidget(const SizedBox());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );
}
