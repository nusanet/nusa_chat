import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:nusa_chat/src/core/util/link_parser.dart';

/// The text of a message, with its links underlined and tappable.
class NusaChatMessageText extends StatefulWidget {
  final String text;
  final TextStyle style;

  /// Merged into [style] for links; underlined when null.
  final TextStyle? linkStyle;

  /// Opens a tapped link; links are plain text when null.
  final ValueChanged<Uri>? onLinkTap;

  /// Lets the text be selected, with a mouse or a long press.
  final bool selectable;

  /// A tap outside the links. Selectable text takes the taps of the widgets
  /// around it, so a tap on the text has to be passed here.
  final VoidCallback? onTap;

  const NusaChatMessageText({
    super.key,
    required this.text,
    required this.style,
    this.linkStyle,
    this.onLinkTap,
    this.selectable = false,
    this.onTap,
  });

  @override
  State<NusaChatMessageText> createState() => _NusaChatMessageTextState();
}

class _NusaChatMessageTextState extends State<NusaChatMessageText> {
  late List<LinkSegment> _segments;
  final _recognizers = <Uri, TapGestureRecognizer>{};

  @override
  void initState() {
    super.initState();
    _parse();
  }

  @override
  void didUpdateWidget(NusaChatMessageText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _parse();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _parse() {
    _disposeRecognizers();
    _segments = LinkParser.parse(widget.text);
    for (final segment in _segments) {
      final uri = segment.uri;
      if (uri == null) continue;
      _recognizers[uri] ??= TapGestureRecognizer()..onTap = () => widget.onLinkTap?.call(uri);
    }
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers.values) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  Widget build(BuildContext context) {
    final linkStyle =
        widget.linkStyle ?? TextStyle(decoration: TextDecoration.underline, decorationColor: widget.style.color);
    final Widget text = Text.rich(
      TextSpan(
        children: [
          for (final segment in _segments)
            if (segment.uri == null || widget.onLinkTap == null)
              TextSpan(text: segment.text)
            else
              TextSpan(text: segment.text, style: linkStyle, recognizer: _recognizers[segment.uri]),
        ],
      ),
      style: widget.style,
      // From the text's own colour, so it shows on both dark and light bubbles.
      selectionColor: widget.style.color?.withValues(alpha: 0.3),
    );
    if (!widget.selectable) return text;
    return SelectionArea(
      child: widget.onTap == null ? text : GestureDetector(onTap: widget.onTap, child: text),
    );
  }
}
