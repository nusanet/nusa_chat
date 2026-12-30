import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nusa_chat/src/core/theme/nusa_chat_theme.dart';
import 'package:nusa_chat/src/core/util/browser_event.dart'
    if (dart.library.js_interop) 'package:nusa_chat/src/core/util/browser_event_web.dart';
import 'package:nusa_chat/src/core/util/icons.dart';
import 'package:nusa_chat/src/features/presentation/widgets/widget_svg_icon.dart';

/// Replies to a message by dragging its row to the right, as in WhatsApp. The
/// row follows the finger, a reply icon appears in its place, and letting go
/// past [threshold] calls [onReply].
///
/// A mouse can drag the row too, except on selectable text, which it selects.
/// On the web, sliding two fingers on a trackpad works as well; as the browser
/// does not tell when the fingers lift, that replies on reaching [threshold].
class NusaChatSwipeToReply extends StatefulWidget {
  final VoidCallback onReply;
  final Widget child;

  const NusaChatSwipeToReply({super.key, required this.onReply, required this.child});

  /// How far to drag before letting go replies.
  static const threshold = 56.0;

  @override
  State<NusaChatSwipeToReply> createState() => _NusaChatSwipeToReplyState();
}

class _NusaChatSwipeToReplyState extends State<NusaChatSwipeToReply> with SingleTickerProviderStateMixin {
  static const _maxOffset = 72.0;
  static const _iconSize = 32.0;

  /// The row's offset, in logical pixels.
  late final _offset = AnimationController(vsync: this, upperBound: _maxOffset);

  /// Past the threshold; told by a short vibration when it becomes true.
  bool _armed = false;

  /// Runs out once a trackpad slide is over: its events, and those of the
  /// momentum after it, come at most this far apart.
  Timer? _slideEnd;
  static const _slideGap = Duration(milliseconds: 150);

  /// The current trackpad slide has replied already.
  bool _slideReplied = false;

  @override
  void dispose() {
    _slideEnd?.cancel();
    _offset.dispose();
    super.dispose();
  }

  void _onUpdate(DragUpdateDetails details) {
    // The controller clamps it to its bounds.
    _offset.value += details.delta.dx;
    final armed = _offset.value >= NusaChatSwipeToReply.threshold;
    if (armed && !_armed) HapticFeedback.selectionClick();
    _armed = armed;
  }

  void _onEnd(DragEndDetails details) {
    final reply = _armed;
    _armed = false;
    _slideBack();
    if (reply) widget.onReply();
  }

  void _slideBack() => _offset.animateTo(0, duration: const Duration(milliseconds: 180), curve: Curves.easeOut);

  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.kind != PointerDeviceKind.trackpad) return;
    final delta = event.scrollDelta;
    if (delta.dx.abs() <= delta.dy.abs()) return;
    // To the left there is nothing to do, unless it takes back a slide.
    if (delta.dx > 0 && _slideEnd == null) return;
    // Else the browser goes back a page. Claiming the event is not enough: the
    // list around it, which only scrolls vertically, lets the browser act on it.
    cancelBrowserDefault();
    GestureBinding.instance.pointerSignalResolver.register(event, (_) => _onSlide(-delta.dx));
  }

  void _onSlide(double dx) {
    _slideEnd?.cancel();
    _slideEnd = Timer(_slideGap, () {
      _slideEnd = null;
      if (!_slideReplied) _slideBack();
      _slideReplied = false;
    });
    if (_slideReplied) return;
    _offset.value += dx;
    if (_offset.value < NusaChatSwipeToReply.threshold) return;
    _slideReplied = true;
    _slideBack();
    widget.onReply();
  }

  @override
  Widget build(BuildContext context) {
    final theme = NusaChatThemeScope.of(context);
    return Listener(
      onPointerSignal: _onPointerSignal,
      child: RawGestureDetector(
        gestures: {
          _SwipeRecognizer: GestureRecognizerFactoryWithHandlers<_SwipeRecognizer>(
            _SwipeRecognizer.new,
            (recognizer) => recognizer
              ..onUpdate = _onUpdate
              ..onEnd = _onEnd
              ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context),
          ),
        },
        child: AnimatedBuilder(
          animation: _offset,
          builder: (context, child) {
            final progress = (_offset.value / NusaChatSwipeToReply.threshold).clamp(0.0, 1.0);
            return Stack(
              alignment: Alignment.centerLeft,
              fit: StackFit.passthrough,
              children: [
                if (progress > 0)
                  Positioned(
                    left: 0,
                    child: Opacity(
                      opacity: progress,
                      child: Container(
                        width: _iconSize,
                        height: _iconSize,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: theme.primaryColor.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: WidgetSvgIcon(BaseIcons.reply, size: 18, color: theme.primaryColor),
                      ),
                    ),
                  ),
                // Always there, so the row keeps its state when a drag starts.
                Transform.translate(key: const ValueKey('row'), offset: Offset(_offset.value, 0), child: child),
              ],
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}

/// Waits as long with a mouse as with a finger. By default a mouse drags after
/// a single pixel, which would take clicks and text selection from the bubble.
class _SwipeRecognizer extends HorizontalDragGestureRecognizer {
  @override
  bool hasSufficientGlobalDistanceToAccept(PointerDeviceKind pointerDeviceKind, double? deviceTouchSlop) =>
      globalDistanceMoved.abs() > (deviceTouchSlop ?? kTouchSlop);
}
