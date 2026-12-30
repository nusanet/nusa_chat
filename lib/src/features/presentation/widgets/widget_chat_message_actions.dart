import 'package:flutter/material.dart';
import 'package:nusa_chat/src/core/theme/nusa_chat_strings.dart';
import 'package:nusa_chat/src/core/theme/nusa_chat_theme.dart';
import 'package:nusa_chat/src/core/util/icons.dart';
import 'package:nusa_chat/src/core/util/styles/spacing.dart';
import 'package:nusa_chat/src/features/presentation/widgets/widget_svg_icon.dart';

/// What can be done with a message.
enum NusaChatMessageAction {
  reply(BaseIcons.reply),
  copy(BaseIcons.copy);

  const NusaChatMessageAction(this._icon);

  final String _icon;

  String _label(NusaChatStrings strings) => switch (this) {
    reply => strings.reply,
    copy => strings.copy,
  };
}

/// The [actions] for a long-pressed message. Pops with the chosen
/// [NusaChatMessageAction], or null when dismissed.
Future<NusaChatMessageAction?> showNusaChatMessageActions(
  BuildContext context, {
  NusaChatStrings strings = const NusaChatStrings(),
  List<NusaChatMessageAction> actions = const [NusaChatMessageAction.copy],
}) {
  final theme = NusaChatThemeScope.of(context);
  return showModalBottomSheet<NusaChatMessageAction>(
    context: context,
    backgroundColor: theme.composerColor,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(BaseRadius.xl))),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: BaseSpacing.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final action in actions)
              ListTile(
                leading: WidgetSvgIcon(action._icon, size: 24, color: theme.inputTextStyle.color),
                title: Text(action._label(strings), style: theme.inputTextStyle),
                onTap: () => Navigator.of(sheetContext).pop(action),
              ),
          ],
        ),
      ),
    ),
  );
}

/// The arrow in a bubble's corner that opens the [actions] as a menu, for the
/// web, where holding the text selects it.
class NusaChatMessageMenu extends StatelessWidget {
  final List<NusaChatMessageAction> actions;
  final ValueChanged<NusaChatMessageAction> onSelected;
  final NusaChatStrings strings;

  /// The menu of one of the visitor's own messages, whose bubble is dark.
  final bool inMyBubble;

  const NusaChatMessageMenu({
    super.key,
    required this.actions,
    required this.onSelected,
    this.strings = const NusaChatStrings(),
    this.inMyBubble = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = NusaChatThemeScope.of(context);
    return Material(
      // The bubble's own colour, so the arrow is readable over text and photos.
      color: inMyBubble ? theme.myBubbleColor : theme.agentBubbleColor,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: PopupMenuButton<NusaChatMessageAction>(
        tooltip: strings.messageMenu,
        padding: EdgeInsets.zero,
        position: PopupMenuPosition.under,
        color: theme.composerColor,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(BaseRadius.md))),
        onSelected: onSelected,
        itemBuilder: (context) => [
          for (final action in actions)
            PopupMenuItem(
              value: action,
              height: 40,
              child: Row(
                children: [
                  WidgetSvgIcon(action._icon, color: theme.inputTextStyle.color),
                  const SizedBox(width: BaseSpacing.md),
                  Text(action._label(strings), style: theme.inputTextStyle),
                ],
              ),
            ),
        ],
        child: Padding(
          padding: const EdgeInsets.all(BaseSpacing.xs),
          child: WidgetSvgIcon(
            BaseIcons.chevronDown,
            color: (inMyBubble ? theme.myTextStyle : theme.agentTextStyle).color,
          ),
        ),
      ),
    );
  }
}
