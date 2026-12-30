import 'package:flutter/material.dart';
import 'package:nusa_chat/src/core/theme/nusa_chat_theme.dart';
import 'package:nusa_chat/src/core/util/icons.dart';
import 'package:nusa_chat/src/core/util/styles/spacing.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_message.dart';
import 'package:nusa_chat/src/features/presentation/widgets/widget_chat_message_text.dart';
import 'package:nusa_chat/src/features/presentation/widgets/widget_svg_icon.dart';

/// A message bubble. The visitor's
/// own messages are `blue/800` with white text and a squared bottom-right
/// corner; the agent's are white with `Shadow/xs` and a squared bottom-left
/// corner. 12/12/8/12 padding, Body 2 message, Body 4 time at 75%.
///
/// With [media] the bubble takes its full
/// width, the media sits 4px from the edge and [text] becomes its caption.
/// A [quote] sits at the top, also 4px from the edge.
class NusaChatBubble extends StatelessWidget {
  final String text;

  /// The message this one replies to, e.g. a `NusaChatQuote`.
  final Widget? quote;

  /// An image, document card, voice note or location shown above [text].
  final Widget? media;
  final String time;
  final bool isMine;

  /// Delivery state, shown next to the time on [isMine] bubbles.
  final ChatMessageStatus? status;

  /// Tapping a failed bubble retries it.
  final VoidCallback? onTap;

  /// Opens the message actions (copy). Not used when [selectable]: holding
  /// the text selects it instead.
  final VoidCallback? onLongPress;

  /// Opens a link tapped in [text]; links are plain text when null.
  final ValueChanged<Uri>? onLinkTap;

  /// Lets [text] be selected, as on any web page.
  final bool selectable;

  /// Shown over the top-right corner while a mouse is over the bubble, e.g. a
  /// `NusaChatMessageMenu`.
  final Widget? menu;

  const NusaChatBubble({
    super.key,
    required this.text,
    required this.time,
    this.quote,
    this.media,
    this.isMine = false,
    this.status,
    this.onTap,
    this.onLongPress,
    this.onLinkTap,
    this.selectable = false,
    this.menu,
  });

  @override
  Widget build(BuildContext context) {
    final theme = NusaChatThemeScope.of(context);
    final textStyle = isMine ? theme.myTextStyle : theme.agentTextStyle;
    final messageText = NusaChatMessageText(
      text: text,
      style: textStyle,
      linkStyle: isMine ? theme.myLinkStyle : theme.agentLinkStyle,
      onLinkTap: onLinkTap,
      selectable: selectable,
      onTap: onTap,
    );
    final onLongPress = selectable ? null : this.onLongPress;
    final timeStyle = isMine ? theme.myTimeStyle : theme.agentTimeStyle;
    final radius = Radius.circular(theme.bubbleRadius);
    final tail = Radius.circular(theme.bubbleTailRadius);

    final hasText = text.trim().isNotEmpty;
    final meta = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(time, style: timeStyle),
        if (isMine && status != null) ...[
          const SizedBox(width: BaseSpacing.xs),
          _StatusIcon(status: status!, color: theme.myStatusColor, errorColor: theme.errorColor),
        ],
      ],
    );

    final Widget content;
    if (media == null && quote == null) {
      content = Padding(
        padding: const EdgeInsets.fromLTRB(BaseSpacing.md, BaseSpacing.md, BaseSpacing.md, BaseSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(alignment: Alignment.centerLeft, widthFactor: 1, child: messageText),
            const SizedBox(height: BaseSpacing.xs),
            meta,
          ],
        ),
      );
    } else {
      final column = Padding(
        padding: const EdgeInsets.all(BaseSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ?quote,
            if (quote != null && media != null) const SizedBox(height: BaseSpacing.xs),
            ?media,
            Padding(
              padding: EdgeInsets.fromLTRB(
                BaseSpacing.sm,
                hasText ? BaseSpacing.sm : BaseSpacing.xs,
                BaseSpacing.sm,
                BaseSpacing.xs,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (hasText) ...[
                    Align(alignment: Alignment.centerLeft, child: messageText),
                    const SizedBox(height: BaseSpacing.xs),
                  ],
                  meta,
                ],
              ),
            ),
          ],
        ),
      );
      // Without media the bubble is as wide as the longest of quote and text.
      content = media == null ? IntrinsicWidth(child: column) : SizedBox(width: theme.bubbleMaxWidth, child: column);
    }

    final bubble = Container(
      constraints: BoxConstraints(maxWidth: theme.bubbleMaxWidth),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: isMine ? theme.myBubbleColor : theme.agentBubbleColor,
        borderRadius: BorderRadius.only(
          topLeft: radius,
          topRight: radius,
          bottomLeft: isMine ? radius : tail,
          bottomRight: isMine ? tail : radius,
        ),
        boxShadow: isMine ? null : theme.agentBubbleShadow,
      ),
      child: content,
    );

    final Widget tappable = onTap == null && onLongPress == null
        ? bubble
        : GestureDetector(onTap: onTap, onLongPress: onLongPress, child: bubble);
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: menu == null ? tappable : _MenuOnHover(menu: menu!, child: tappable),
    );
  }
}

/// [child] with [menu] over its top-right corner, shown while a mouse is over
/// it or the menu has the keyboard focus.
class _MenuOnHover extends StatefulWidget {
  final Widget menu;
  final Widget child;

  const _MenuOnHover({required this.menu, required this.child});

  @override
  State<_MenuOnHover> createState() => _MenuOnHoverState();
}

class _MenuOnHoverState extends State<_MenuOnHover> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final visible = _hovered || _focused;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Stack(
        children: [
          widget.child,
          Positioned(
            top: BaseSpacing.xs,
            right: BaseSpacing.xs,
            child: Focus(
              canRequestFocus: false,
              skipTraversal: true,
              onFocusChange: (focused) => setState(() => _focused = focused),
              // Never tapped while it cannot be seen, e.g. on a touch screen.
              child: IgnorePointer(
                ignoring: !visible,
                child: Opacity(opacity: visible ? 1 : 0, child: widget.menu),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  final ChatMessageStatus status;
  final Color color;
  final Color errorColor;

  const _StatusIcon({required this.status, required this.color, required this.errorColor});

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      ChatMessageStatus.pending => WidgetSvgIcon(BaseIcons.clock, size: 14, color: color),
      ChatMessageStatus.sent => WidgetSvgIcon(BaseIcons.checks, size: 16, color: color),
      ChatMessageStatus.failed => WidgetSvgIcon(BaseIcons.alertCircle, size: 16, color: errorColor),
    };
  }
}
