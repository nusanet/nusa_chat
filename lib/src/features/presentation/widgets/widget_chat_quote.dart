import 'package:flutter/material.dart';
import 'package:nusa_chat/src/core/theme/nusa_chat_strings.dart';
import 'package:nusa_chat/src/core/theme/nusa_chat_theme.dart';
import 'package:nusa_chat/src/core/util/icons.dart';
import 'package:nusa_chat/src/core/util/styles/spacing.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_message.dart';
import 'package:nusa_chat/src/features/presentation/widgets/widget_svg_icon.dart';

/// The message a reply answers: who sent it and up to two lines of it, or an
/// icon and label for a message without text. Goes in `NusaChatBubble.quote`;
/// also shown above the composer by [NusaChatReplyBar].
class NusaChatQuote extends StatelessWidget {
  final ChatReply reply;
  final NusaChatStrings strings;

  /// Whether it sits in one of the visitor's own bubbles, for its colours —
  /// not whose message it quotes (that is [ChatReply.isMine]).
  final bool inMyBubble;

  /// Goes to the original message.
  final VoidCallback? onTap;

  const NusaChatQuote({
    super.key,
    required this.reply,
    this.strings = const NusaChatStrings(),
    this.inMyBubble = false,
    this.onTap,
  });

  static const _lineWidth = 3.0;

  static String? _icon(ChatMessageType type) => switch (type) {
    ChatMessageType.image => BaseIcons.photo,
    ChatMessageType.video => BaseIcons.video,
    ChatMessageType.document => BaseIcons.file,
    ChatMessageType.audio => BaseIcons.microphone,
    ChatMessageType.location => BaseIcons.mapPin,
    ChatMessageType.text || ChatMessageType.interactive || ChatMessageType.unknown => null,
  };

  @override
  Widget build(BuildContext context) {
    final theme = NusaChatThemeScope.of(context);
    // 12/20, one step below the message.
    TextStyle small(TextStyle style) => style.copyWith(fontSize: 12, height: 20 / 12);
    final messageStyle = inMyBubble ? theme.myTextStyle : theme.agentTextStyle;
    final nameStyle =
        (inMyBubble ? theme.myQuoteNameStyle : theme.agentQuoteNameStyle) ??
        small(messageStyle).copyWith(color: inMyBubble ? null : theme.primaryColor, fontWeight: FontWeight.w600);
    final textStyle =
        (inMyBubble ? theme.myQuoteTextStyle : theme.agentQuoteTextStyle) ??
        small(messageStyle).copyWith(color: messageStyle.color?.withValues(alpha: 0.75));
    final fill = inMyBubble
        ? theme.myQuoteColor ?? messageStyle.color?.withValues(alpha: 0.14)
        : theme.agentQuoteColor ?? theme.primaryColor.withValues(alpha: 0.08);
    final icon = _icon(reply.type);

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(BaseRadius.md),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            border: Border(
              left: BorderSide(color: nameStyle.color ?? theme.primaryColor, width: _lineWidth),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(_lineWidth + BaseSpacing.sm, BaseSpacing.xs, BaseSpacing.sm, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(strings.quoteName(reply), style: nameStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (icon != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: WidgetSvgIcon(icon, size: 14, color: textStyle.color),
                      ),
                      const SizedBox(width: BaseSpacing.xs),
                    ],
                    Flexible(
                      child: Text(
                        strings.quoteText(reply),
                        style: textStyle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The message being replied to, on top of the composer, with a button that
/// drops the reply.
class NusaChatReplyBar extends StatelessWidget {
  final ChatReply reply;
  final NusaChatStrings strings;
  final VoidCallback onCancel;

  const NusaChatReplyBar({
    super.key,
    required this.reply,
    required this.onCancel,
    this.strings = const NusaChatStrings(),
  });

  @override
  Widget build(BuildContext context) {
    final theme = NusaChatThemeScope.of(context);
    // Part of the composer: tapping it keeps the keyboard up.
    return TextFieldTapRegion(
      child: Material(
        color: theme.composerColor,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(BaseSpacing.lg, BaseSpacing.sm, BaseSpacing.sm, 0),
          child: Row(
            children: [
              Expanded(
                child: NusaChatQuote(reply: reply, strings: strings),
              ),
              SizedBox.square(
                dimension: 44,
                child: IconButton(
                  tooltip: strings.cancel,
                  padding: EdgeInsets.zero,
                  onPressed: onCancel,
                  icon: WidgetSvgIcon(BaseIcons.close, size: 20, color: theme.inputHintStyle.color),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
