import 'package:equatable/equatable.dart';

/// A piece of a message: plain text, or a link when [uri] is set.
class LinkSegment extends Equatable {
  final String text;
  final Uri? uri;

  const LinkSegment(this.text, [this.uri]);

  @override
  List<Object?> get props => [text, uri];
}

/// Finds the web links in a message: `https://…`, `www.…` and bare domains
/// with a common ending, such as `nusa.id/promo` or `wa.me/62812`.
class LinkParser {
  const LinkParser._(); // coverage:ignore-line

  // No lookbehind: Safari before 16.4 cannot compile it.
  static final _link = RegExp(
    r'https?://[^\s<>"]+'
    r'|www\.[a-z0-9-]+\.[^\s<>"]+'
    r'|(?:[a-z0-9-]+\.)+(?:com|net|org|id|co|io|app|dev|me|ly)(?![\w@-]|\.\w)(?:[:/?#][^\s<>"]*)?',
    caseSensitive: false,
  );
  static final _scheme = RegExp('^https?://', caseSensitive: false);

  /// Before a bare domain these make it part of something else, e.g. an email.
  static final _joined = RegExp(r'[\w@./-]');

  static const _closing = {')': '(', ']': '[', '}': '{'};

  /// Splits [text] into segments that together spell it out unchanged.
  static List<LinkSegment> parse(String text) {
    final segments = <LinkSegment>[];
    var plainStart = 0;
    for (final match in _link.allMatches(text)) {
      final link = _trimEnd(match[0]!);
      final hasScheme = _scheme.hasMatch(link);
      if (!hasScheme && match.start > 0 && _joined.hasMatch(text[match.start - 1])) continue;
      final uri = Uri.tryParse(hasScheme ? link : 'https://$link');
      if (uri == null || !uri.host.contains(RegExp('[a-z0-9]', caseSensitive: false))) continue;
      if (match.start > plainStart) segments.add(LinkSegment(text.substring(plainStart, match.start)));
      segments.add(LinkSegment(link, uri));
      plainStart = match.start + link.length;
    }
    if (plainStart < text.length) segments.add(LinkSegment(text.substring(plainStart)));
    return segments;
  }

  /// Drops the punctuation of the sentence around a link, but keeps a bracket
  /// that the link itself opened.
  static String _trimEnd(String link) {
    var end = link.length;
    while (end > 0) {
      final last = link[end - 1];
      final opening = _closing[last];
      if (opening != null) {
        final kept = link.substring(0, end);
        if (opening.allMatches(kept).length >= last.allMatches(kept).length) break;
      } else if (!'.,!?;:\'"*_~’”'.contains(last)) {
        break;
      }
      end--;
    }
    return link.substring(0, end);
  }
}
