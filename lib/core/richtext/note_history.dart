import 'rich_text_document.dart';

/// A local index of visible note lines. The expense query supplies the most
/// recent dates first, so the first spelling wins for duplicate notes.
class NoteHistory {
  NoteHistory(Iterable<String?> notes) {
    final seen = <String>{};
    for (final note in notes) {
      for (final block in parseRichText(note)) {
        final line = block.spans.map((span) => span.text).join().trim();
        final key = line.toLowerCase();
        if (key.length <= 2 || !seen.add(key)) continue;
        (_lines[key.substring(0, 2)] ??= []).add((key: key, text: line));
      }
    }
  }

  final _lines = <String, List<({String key, String text})>>{};

  /// Return only what is missing, keeping the user's prefix and its styling.
  List<String> suffixes(String prefix) {
    if (prefix.runes.length < 2) return const [];
    final lower = prefix.toLowerCase();
    final candidates = _lines[lower.substring(0, 2)];
    if (candidates == null) return const [];
    return [
      for (final line in candidates)
        if (line.key.startsWith(lower) && line.text.length > prefix.length)
          line.text.substring(prefix.length),
    ];
  }
}
