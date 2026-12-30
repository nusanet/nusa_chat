import 'package:equatable/equatable.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_attachment.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_command.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_message.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_socket_event.dart';

abstract class ChatEvent extends Equatable {
  const ChatEvent();

  @override
  List<Object?> get props => [];
}

/// Bootstrap the session, load history and connect.
class ChatStarted extends ChatEvent {
  const ChatStarted();
}

/// The slash commands arrived (internal, from [ChatStarted]).
class ChatCommandsReceived extends ChatEvent {
  final List<ChatCommand> commands;

  const ChatCommandsReceived({required this.commands});

  @override
  List<Object?> get props => [commands];

  @override
  String toString() {
    return 'ChatCommandsReceived{commands: $commands}';
  }
}

class ChatTextSubmitted extends ChatEvent {
  final String text;

  /// The message this replies to.
  final ChatReply? replyTo;

  const ChatTextSubmitted({required this.text, this.replyTo});

  @override
  List<Object?> get props => [text, replyTo];

  @override
  String toString() {
    return 'ChatTextSubmitted{text: $text, replyTo: $replyTo}';
  }
}

/// Send picked/recorded files, one message each, in order.
class ChatAttachmentsSubmitted extends ChatEvent {
  final List<ChatAttachment> attachments;

  /// The message this replies to, quoted by the first file only.
  final ChatReply? replyTo;

  const ChatAttachmentsSubmitted({required this.attachments, this.replyTo});

  @override
  List<Object?> get props => [attachments, replyTo];

  @override
  String toString() {
    return 'ChatAttachmentsSubmitted{attachments: $attachments, replyTo: $replyTo}';
  }
}

/// One message of a [ChatMessagesSubmitted]: a text, a file, or a file with
/// the text as its caption (one bubble).
class ChatDraft extends Equatable {
  final String text;
  final ChatAttachment? attachment;

  const ChatDraft({this.text = '', this.attachment});

  @override
  List<Object?> get props => [text, attachment];

  @override
  String toString() {
    return 'ChatDraft{text: $text, attachment: $attachment}';
  }
}

/// Send texts and files in order, each after the previous one — events of
/// different types are handled concurrently, so separate events could overtake.
class ChatMessagesSubmitted extends ChatEvent {
  final List<ChatDraft> drafts;

  const ChatMessagesSubmitted({required this.drafts});

  @override
  List<Object?> get props => [drafts];

  @override
  String toString() {
    return 'ChatMessagesSubmitted{drafts: $drafts}';
  }
}

class ChatLocationSubmitted extends ChatEvent {
  final ChatLocation location;

  /// The message this replies to.
  final ChatReply? replyTo;

  const ChatLocationSubmitted({required this.location, this.replyTo});

  @override
  List<Object?> get props => [location, replyTo];

  @override
  String toString() {
    return 'ChatLocationSubmitted{location: $location, replyTo: $replyTo}';
  }
}

/// The visitor tapped [button] of the agent message [messageLocalId]. Ignored
/// when that message is already answered, so a double tap sends one reply.
class ChatButtonReplySubmitted extends ChatEvent {
  final String messageLocalId;
  final ChatButton button;

  const ChatButtonReplySubmitted({required this.messageLocalId, required this.button});

  @override
  List<Object?> get props => [messageLocalId, button];

  @override
  String toString() {
    return 'ChatButtonReplySubmitted{messageLocalId: $messageLocalId, button: $button}';
  }
}

/// Show a one-off notice, e.g. a picked file the bridge would reject.
class ChatNoticeRequested extends ChatEvent {
  final String message;

  const ChatNoticeRequested({required this.message});

  @override
  List<Object?> get props => [message];
}

/// Resend a [ChatMessageStatus.failed] message.
class ChatMessageRetried extends ChatEvent {
  final String localId;

  const ChatMessageRetried({required this.localId});

  @override
  List<Object?> get props => [localId];

  @override
  String toString() {
    return 'ChatMessageRetried{localId: $localId}';
  }
}

/// Reconnect now if disconnected, e.g. when the app returns to the foreground.
class ChatReconnectRequested extends ChatEvent {
  const ChatReconnectRequested();
}

/// The app went to the background; the socket is closed until resumed.
class ChatPaused extends ChatEvent {
  const ChatPaused();
}

/// A frame from the real-time connection.
class ChatSocketEventReceived extends ChatEvent {
  final ChatSocketEvent event;

  const ChatSocketEventReceived({required this.event});

  @override
  List<Object?> get props => [event];

  @override
  String toString() {
    return 'ChatSocketEventReceived{event: $event}';
  }
}
