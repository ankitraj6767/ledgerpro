import 'package:fleather/fleather.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerpro_mobile/core/richtext/note_suggestions.dart';
import 'package:ledgerpro_mobile/core/richtext/rich_text_editor.dart';

void main() {
  Widget host(TextEditingController controller) {
    return MaterialApp(
      localizationsDelegates: const [
        FleatherLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(
        body: SingleChildScrollView(
          child: RichTextEditorField(controller: controller, label: 'Notes'),
        ),
      ),
    );
  }

  testWidgets('builds cleanly for empty, legacy-plain and delta content', (
    tester,
  ) async {
    final cases = <String>['', 'legacy plain note', '[{"insert":"hi\\n"}]'];
    for (final initial in cases) {
      final controller = TextEditingController(text: initial);
      await tester.pumpWidget(host(controller));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'failed for "$initial"');
      controller.dispose();
    }
  });

  testWidgets('renders the formatting toolbar', (tester) async {
    final controller = TextEditingController();
    await tester.pumpWidget(host(controller));
    await tester.pumpAndSettle();
    // Fleather's basic toolbar exposes bold as an icon button.
    expect(find.byIcon(Icons.format_bold), findsOneWidget);
    controller.dispose();
  });

  testWidgets('builds inside an unbounded ListView (like the forms)', (
    tester,
  ) async {
    // The real forms place the editor inside a ListView, which gives children
    // unbounded height — guard against nested-scrollable layout crashes.
    final controller = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          FleatherLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: ListView(
            children: [
              const TextField(),
              RichTextEditorField(controller: controller, label: 'Notes'),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    controller.dispose();
  });
  testWidgets(
    'Windows completes only the current word and keeps bold and focus',
    (tester) async {
      final controller = TextEditingController(
        text:
            r'[{"insert":"Paid "},{"insert":"Off","attributes":{"b":true}},{"insert":", today\n"}]',
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(host(controller));
      await tester.pumpAndSettle();
      final field = tester.widget<FleatherField>(find.byType(FleatherField));
      field.focusNode!.requestFocus();
      field.controller.updateSelection(
        const TextSelection.collapsed(offset: 8),
      );
      await tester.pumpAndSettle();
      expect(find.text('Official'), findsOneWidget);
      await tester.tap(find.text('Office'));
      await tester.pumpAndSettle();
      expect(field.controller.document.toPlainText(), 'Paid Office, today\n');
      expect(field.controller.selection.extentOffset, 11);
      expect(field.focusNode!.hasFocus, isTrue);
      expect(controller.text, contains('"Office"'));
      expect(controller.text, contains('"b":true'));
      await tester.pumpWidget(const SizedBox());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'Windows customer dialog passes the completed note to the form',
    (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      String? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AlertDialog(
              content: Form(
                child: NoteSuggestions.plain(
                  controller: controller,
                  child: TextFormField(
                    controller: controller,
                    maxLines: 3,
                    onSaved: (value) => saved = value,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextFormField), 'Meet at Off');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Office'));
      await tester.pumpAndSettle();
      tester.state<FormState>(find.byType(Form)).save();
      expect(saved, 'Meet at Office');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  Widget plainHost(TextEditingController controller) => MaterialApp(
    home: Scaffold(
      body: NoteSuggestions.plain(
        controller: controller,
        child: TextField(controller: controller, maxLines: 3),
      ),
    ),
  );

  testWidgets(
    'Windows plain notes support shortcuts, case, click and focus loss',
    (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(plainHost(controller));
      final input = find.byType(TextField);
      await tester.enterText(input, 'Return\nOFF');
      await tester.pumpAndSettle();
      expect(find.text('OFFICIAL'), findsOneWidget);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      expect(controller.text, 'Return\nOFFICIAL');
      expect(controller.selection.extentOffset, controller.text.length);
      await tester.enterText(input, 'pay');
      await tester.pumpAndSettle();
      await tester.tap(find.text('payment'));
      await tester.pumpAndSettle();
      expect(controller.text, 'payment');
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.enterText(input, 'off');
      await tester.pumpAndSettle();
      expect(find.text('office'), findsOneWidget);
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      expect(find.text('office'), findsNothing);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'Windows skips selection, composing text, identifiers and partial edits',
    (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(plainHost(controller));
      await tester.enterText(find.byType(TextField), 'off');
      await tester.pumpAndSettle();
      expect(find.text('office'), findsOneWidget);
      for (final value in [
        controller.value.copyWith(
          selection: const TextSelection(baseOffset: 0, extentOffset: 3),
        ),
        controller.value.copyWith(composing: const TextRange(start: 0, end: 3)),
        controller.value.copyWith(text: 'offset'),
        controller.value.copyWith(
          text: 'a@off',
          selection: const TextSelection.collapsed(offset: 5),
        ),
      ]) {
        controller.value = value;
        await tester.pump();
        expect(find.text('office'), findsNothing);
      }
    },
    variant: TargetPlatformVariant.only(TargetPlatform.windows),
  );

  testWidgets(
    'mobile keeps native keyboard suggestions only',
    (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(plainHost(controller));
      await tester.enterText(find.byType(TextField), 'off');
      await tester.pumpAndSettle();
      expect(find.text('office'), findsNothing);
    },
    variant: TargetPlatformVariant.mobile(),
  );
}
