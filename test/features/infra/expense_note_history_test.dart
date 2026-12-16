import 'package:fleather/fleather.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerpro_mobile/app/theme/infra_theme.dart';
import 'package:ledgerpro_mobile/core/richtext/note_history.dart';
import 'package:ledgerpro_mobile/core/richtext/rich_text_document.dart';
import 'package:ledgerpro_mobile/core/richtext/rich_text_editor.dart';
import 'package:ledgerpro_mobile/data/repositories/infra_repository.dart';
import 'package:ledgerpro_mobile/features/infra/presentation/infra_forms.dart';
import 'package:ledgerpro_mobile/shared/models/infra_models.dart';

void main() {
  const project = InfraProject(id: 'p', organizationId: 'org', name: 'Site');
  const note = ProjectExpense(
    id: '1',
    projectId: 'p',
    notes: r'[{"insert":"ras","attributes":{"b":true}},{"insert":"si etc\n"}]',
  );
  test(
    'matches whole visible lines, merging rich spans and ignoring duplicate notes',
    () {
      final history = NoteHistory([
        null,
        '',
        note.notes,
        '  RASSI ETC  ',
        '**rack** hire\n- ramp work',
        'राम कुमार',
        'other',
      ]);
      expect(history.suffixes('r'), isEmpty);
      expect(history.suffixes('Ra'), ['ssi etc', 'ck hire', 'mp work']);
      expect(history.suffixes('rassi '), ['etc']);
      expect(history.suffixes('rassi etc'), isEmpty);
      expect(history.suffixes('रा'), ['म कुमार']);
      expect(history.suffixes('in'), isEmpty);
    },
  );

  testWidgets(
    'Add Expense completes saved notes while keeping the keyboard and project boundaries',
    (tester) async {
      final mobile = defaultTargetPlatform != TargetPlatform.windows;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = mobile
          ? const Size(390, 844)
          : const Size(1024, 490);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentOrgRoleProvider.overrideWith(
              (ref) async => OrgMemberRole.owner,
            ),
            currentOrgPermissionsProvider.overrideWithValue(
              const OrgPermissions(OrgMemberRole.owner),
            ),
            projectExpensesProvider('p').overrideWith(
              (ref) async => [
                note,
                note.copyWith(id: '2', notes: 'rail tickets'),
                note.copyWith(id: '3', notes: 'rassi etc'),
                note.copyWith(
                  id: '4',
                  notes: 'rare deleted',
                  deletedAt: DateTime(2025),
                ),
                note.copyWith(
                  id: '5',
                  notes: 'random foreign',
                  projectId: 'other',
                ),
              ],
            ),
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
      if (mobile) {
        tester.view.viewInsets = const FakeViewPadding(bottom: 320);
        await tester.pumpAndSettle();
      }
      final input =
          tester.state(find.byType(RawEditor)) as DeltaTextInputClient;
      for (var i = 0; i < 2; i++) {
        input.updateEditingValueWithDeltas([
          TextEditingDeltaInsertion(
            oldText: field.controller.document.toPlainText(),
            textInserted: 'ra'[i],
            insertionOffset: i,
            selection: TextSelection.collapsed(offset: i + 1),
            composing: mobile
                ? TextRange(start: 0, end: i + 1)
                : TextRange.empty,
          ),
        ]);
        await tester.pumpAndSettle();
        if (i == 0) expect(find.text('rassi etc'), findsNothing);
      }
      expect(find.text('rassi etc'), findsOneWidget);
      expect(find.text('rail tickets'), findsOneWidget);
      expect(find.text('rare deleted'), findsNothing);
      expect(find.text('random foreign'), findsNothing);
      expect(
        tester.getBottomLeft(find.text('rail tickets')).dy,
        lessThan(mobile ? 524 : 490),
      );
      expect(find.text('rassi etc').hitTestable(), findsOneWidget);
      await tester.tap(find.text('rassi etc'));
      await tester.pumpAndSettle();
      expect(field.controller.document.toPlainText(), 'rassi etc\n');
      expect(field.controller.selection.extentOffset, 9);
      expect(field.focusNode!.hasFocus, isTrue);
      expect(tester.testTextInput.hasAnyClients, isTrue);
      final keyboard = TextEditingValue.fromJSON(
        tester.testTextInput.editingState!,
      );
      expect(keyboard.composing, TextRange.empty);
      expect(keyboard.selection.extentOffset, 9);
      final stored = tester
          .widget<RichTextEditorField>(find.byType(RichTextEditorField))
          .controller
          .text;
      expect(richTextToPlain(stored), 'rassi etc');
      await tester.pumpWidget(const SizedBox());
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets(
    'edit form refreshes matches and completes bold text at the cursor with Alt+2',
    (tester) async {
      final current = note.copyWith(
        notes:
            r'[{"insert":"Paid "},{"insert":"ra","attributes":{"b":true}},{"insert":", today\n"}]',
      );
      var rows = [note];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            currentOrgRoleProvider.overrideWith(
              (ref) async => OrgMemberRole.owner,
            ),
            currentOrgPermissionsProvider.overrideWithValue(
              const OrgPermissions(OrgMemberRole.owner),
            ),
            projectExpensesProvider('p').overrideWith((ref) async => rows),
          ],
          child: MaterialApp(
            theme: InfraTheme.light(),
            localizationsDelegates: const [FleatherLocalizations.delegate],
            home: ExpenseFormScreen(project: project, expense: current),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final editor = find.byType(FleatherField);
      final field = tester.widget<FleatherField>(editor);
      field.focusNode!.requestFocus();
      field.controller.updateSelection(
        const TextSelection.collapsed(offset: 7),
      );
      await tester.pumpAndSettle();
      expect(find.text('rassi etc'), findsOneWidget);
      rows = [
        for (var i = 1; i <= 8; i++) note.copyWith(id: '$i', notes: 'rack $i'),
      ];
      ProviderScope.containerOf(
        tester.element(editor),
        listen: false,
      ).invalidate(projectExpensesProvider('p'));
      await tester.pumpAndSettle();
      expect(find.text('rassi etc'), findsNothing);
      expect(find.text('rack 2'), findsOneWidget);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      expect(field.controller.document.toPlainText(), 'Paid rack 2, today\n');
      final stored = tester
          .widget<RichTextEditorField>(find.byType(RichTextEditorField))
          .controller
          .text;
      expect(
        parseRichText(
          stored,
        ).single.spans.where((s) => s.bold).map((s) => s.text).join(),
        'rack 2',
      );
      await tester.pumpWidget(const SizedBox());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );
}
