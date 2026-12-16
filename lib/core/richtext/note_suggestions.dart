import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'note_history.dart';

/// Completes only the suffix, leaving existing text and inline styles intact.
class NoteSuggestions extends StatelessWidget {
  const NoteSuggestions({
    super.key,
    required this.controller,
    required this.readValue,
    required this.insert,
    this.caretRect,
    this.history,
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

  final Rect? Function(RenderObject overlay)? caretRect;
  final NoteHistory? history;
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

  static final _prefix = RegExp(
    r'(?:^|[\s(,;:])([\p{L}\p{M}\p{N}]+)$',
    unicode: true,
  );
  static final _boundary = RegExp(r'[\s.,!?;:)]');

  static String _currentLine(TextEditingValue value) {
    final selection = value.selection;
    final end = selection.extentOffset;
    if (!selection.isValid ||
        !selection.isCollapsed ||
        end > value.text.length ||
        !value.composing.isCollapsed ||
        (end < value.text.length && !_boundary.hasMatch(value.text[end]))) {
      return '';
    }
    if (end == 0) return '';
    final start = value.text.lastIndexOf('\n', end - 1) + 1;
    return value.text.substring(start, end).trimLeft();
  }

  static List<String> _suffixes(
    String prefix,
    Map<String, List<String>>? index,
  ) {
    if (prefix.length < 2 || index == null) return const [];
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
    final windows = defaultTargetPlatform == TargetPlatform.windows;
    final mobile =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    if (kIsWeb || (!windows && !(mobile && history != null))) return child;
    return Focus(
      canRequestFocus: false,
      child: FutureBuilder(
        future: windows
            ? DefaultAssetBundle.of(context).loadStructuredBinaryData(
                'assets/notes/english.txt',
                _indexWords,
              )
            : null,
        builder: (context, snapshot) {
          final index = snapshot.data;
          final focused = Focus.of(context).hasFocus;
          return ListenableBuilder(
            listenable: controller,
            child: child,
            builder: (context, field) {
              final value = readValue();
              final line = focused ? _currentLine(value) : '';
              final word = _prefix.firstMatch(line)?.group(1) ?? '';
              var prefix = line;
              var matches = history?.suffixes(line) ?? const <String>[];
              // A saved phrase can also start at the current word in a sentence.
              if (matches.isEmpty && word != line) {
                prefix = word;
                matches = history?.suffixes(word) ?? const <String>[];
              }
              final suffixes = matches.isNotEmpty
                  ? matches
                  : _suffixes(word, index);
              void accept(int i) {
                if (readValue() == value) {
                  insert(value.selection.extentOffset, suffixes[i]);
                }
              }

              return _SuggestionHost(
                value: value,
                caretRect: caretRect,
                suggestions: suffixes.isEmpty
                    ? null
                    : matches.isNotEmpty
                    ? _historyList(prefix, matches, accept, windows)
                    : _strip(word, suffixes, accept),
                bindings: {
                  for (var i = 0; i < suffixes.length && i < _keys.length; i++)
                    SingleActivator(_keys[i], alt: true): () => accept(i),
                },
                child: field!,
              );
            },
          );
        },
      ),
    );
  }

  Widget _historyList(
    String prefix,
    List<String> matches,
    ValueChanged<int> accept,
    bool windows,
  ) {
    return TextFieldTapRegion(
      child: ExcludeFocus(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 156),
          child: ListView.builder(
            key: ValueKey(prefix),
            primary: false,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: matches.length,
            itemBuilder: (context, i) {
              final phrase = prefix + matches[i];
              return ListTile(
                dense: true,
                leading: const Icon(Icons.history, size: 20),
                title: Text(
                  phrase,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: windows && i < _keys.length
                    ? Text('Alt+${i + 1}')
                    : null,
                onTap: () => accept(i),
              );
            },
          ),
        ),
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

/// Keep the editor in place as matches appear and disappear. Recalculate
/// popup placement during layout so it follows scrolling and window resizing.
class _SuggestionHost extends StatefulWidget {
  const _SuggestionHost({
    required this.value,
    required this.caretRect,
    required this.suggestions,
    required this.bindings,
    required this.child,
  });
  final TextEditingValue value;
  final Rect? Function(RenderObject overlay)? caretRect;
  final Widget? suggestions;
  final Map<ShortcutActivator, VoidCallback> bindings;
  final Widget child;

  @override
  State<_SuggestionHost> createState() => _SuggestionHostState();
}

class _SuggestionHostState extends State<_SuggestionHost> {
  final _portal = OverlayPortalController();
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    if (widget.suggestions != null) _portal.show();
  }

  @override
  void didUpdateWidget(_SuggestionHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value || widget.suggestions == null) {
      _dismissed = false;
    }
    if (_visible != _portal.isShowing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _visible == _portal.isShowing) return;
        if (_visible) {
          _portal.show();
        } else {
          _portal.hide();
        }
      });
    }
  }

  bool get _visible => widget.suggestions != null && !_dismissed;

  void _dismiss() {
    setState(() => _dismissed = true);
    _portal.hide();
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        if (_visible) ...{
          ...widget.bindings,
          const SingleActivator(LogicalKeyboardKey.escape): _dismiss,
        },
      },
      child: OverlayPortal.overlayChildLayoutBuilder(
        controller: _portal,
        overlayChildBuilder: (context, info) {
          if (!_visible) return const SizedBox.shrink();
          final field = MatrixUtils.transformRect(
            info.childPaintTransform,
            Offset.zero & info.childSize,
          );
          final overlay = Overlay.of(context).context.findRenderObject()!;
          final anchor = widget.caretRect?.call(overlay) ?? field;
          final keyboard = MediaQuery.viewInsetsOf(context).bottom;
          final visibleHeight = info.overlaySize.height - keyboard;
          if (!anchor.overlaps(
            Rect.fromLTWH(0, 0, info.overlaySize.width, visibleHeight),
          )) {
            return const SizedBox.shrink();
          }
          return CustomSingleChildLayout(
            delegate: _PopupPosition(anchor, visibleHeight),
            child: Material(
              elevation: 6,
              color: Theme.of(context).colorScheme.surface,
              shape: RoundedRectangleBorder(
                side: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: widget.suggestions,
            ),
          );
        },
        child: widget.child,
      ),
    );
  }
}

class _PopupPosition extends SingleChildLayoutDelegate {
  const _PopupPosition(this.anchor, this.visibleHeight);
  final double visibleHeight;
  final Rect anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints.tightFor(
        width: (constraints.maxWidth - 16).clamp(0.0, 360.0),
      ).copyWith(
        maxHeight:
            (anchor.top > visibleHeight - anchor.bottom
                    ? anchor.top - 14
                    : visibleHeight - anchor.bottom - 14)
                .clamp(0.0, double.infinity),
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final below = anchor.bottom + 6;
    final above = anchor.top - childSize.height - 6;
    final top = below + childSize.height <= visibleHeight - 8 ? below : above;
    return Offset(
      (anchor.left - 12).clamp(
        8.0,
        (size.width - childSize.width - 8).clamp(8.0, double.infinity),
      ),
      top.clamp(
        0.0,
        (visibleHeight - childSize.height).clamp(0.0, double.infinity),
      ),
    );
  }

  @override
  bool shouldRelayout(_PopupPosition oldDelegate) =>
      anchor != oldDelegate.anchor ||
      visibleHeight != oldDelegate.visibleHeight;
}
