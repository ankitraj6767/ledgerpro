import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Completes only the suffix, leaving existing text and inline styles intact.
class NoteSuggestions extends StatelessWidget {
  const NoteSuggestions({
    super.key,
    required this.controller,
    required this.readValue,
    required this.insert,
    required this.child,
  });

  factory NoteSuggestions.plain({
    required TextEditingController controller,
    required Widget child,
  }) => NoteSuggestions(
    controller: controller,
    readValue: () => controller.value,
    insert: (offset, suffix) {
      controller.value = controller.value
          .replaced(TextRange.collapsed(offset), suffix)
          .copyWith(
            selection: TextSelection.collapsed(offset: offset + suffix.length),
          );
    },
    child: child,
  );

  final Listenable controller;
  final TextEditingValue Function() readValue;
  final void Function(int offset, String suffix) insert;
  final Widget child;

  // Keep the frequency order within each bucket. Load once, only on Windows.
  static Map<String, List<String>> _indexWords(ByteData bytes) {
    final data = String.fromCharCodes(Uint8List.sublistView(bytes));
    final index = <String, List<String>>{};
    for (final word in data.split(RegExp(r'\s+'))) {
      if (word.length > 2) {
        (index[word.substring(0, 2)] ??= []).add(word);
      }
    }
    return index;
  }

  static final _prefix = RegExp(r'(?:^|[\s(,;:])([a-zA-Z]{2,})$');
  static final _boundary = RegExp(r'[\s.,!?;:)]');

  static String _currentPrefix(TextEditingValue value) {
    final selection = value.selection;
    final end = selection.extentOffset;
    if (!selection.isValid ||
        !selection.isCollapsed ||
        end > value.text.length ||
        !value.composing.isCollapsed ||
        (end < value.text.length && !_boundary.hasMatch(value.text[end]))) {
      return '';
    }
    return _prefix.firstMatch(value.text.substring(0, end))?.group(1) ?? '';
  }

  static List<String> _suffixes(
    String prefix,
    Map<String, List<String>>? index,
  ) {
    if (prefix.isEmpty || index == null) return const [];
    final lower = prefix.toLowerCase();
    final uppercase = prefix == prefix.toUpperCase();
    final words = index[lower.substring(0, 2)] ?? const <String>[];
    return words
        .where((word) => word.length > lower.length && word.startsWith(lower))
        .take(3)
        .map(
          (word) =>
              (uppercase ? word.toUpperCase() : word).substring(prefix.length),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.windows) return child;
    return Focus(
      canRequestFocus: false,
      child: FutureBuilder(
        future: DefaultAssetBundle.of(
          context,
        ).loadStructuredBinaryData('assets/notes/english.txt', _indexWords),
        builder: (context, snapshot) {
          final index = snapshot.data;
          final focused = Focus.of(context).hasFocus;
          return ListenableBuilder(
            listenable: controller,
            child: child,
            builder: (context, field) {
              final value = readValue();
              final prefix = focused ? _currentPrefix(value) : '';
              final suffixes = _suffixes(prefix, index);
              void accept(int i) {
                if (readValue() == value) {
                  insert(value.selection.extentOffset, suffixes[i]);
                }
              }

              return CallbackShortcuts(
                bindings: {
                  for (var i = 0; i < suffixes.length; i++)
                    SingleActivator(_keys[i], alt: true): () => accept(i),
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    field!,
                    if (suffixes.isNotEmpty) _strip(prefix, suffixes, accept),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _strip(
    String prefix,
    List<String> suffixes,
    ValueChanged<int> accept,
  ) {
    return TextFieldTapRegion(
      child: ExcludeFocus(
        child: Row(
          children: List.generate(suffixes.length, (i) {
            final word = prefix + suffixes[i];
            return Expanded(
              child: Tooltip(
                message: '$word (Alt+${i + 1})',
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  onPressed: () => accept(i),
                  child: Text(
                    word,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  static const _keys = [
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
  ];
}
