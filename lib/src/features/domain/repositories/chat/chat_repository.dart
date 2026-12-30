import 'package:dartz/dartz.dart';
import 'package:nusa_chat/src/core/error/failure.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_attachment.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_command.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_conversation.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_message.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_session.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_socket_event.dart';

abstract class ChatRepository {
  /// Bootstraps (or resumes) the visitor's conversation and remembers its ids.
  Future<Either<Failure, ChatSession>> startSession();

  /// Messages of [session], oldest first; only those after [since] when given.
  Future<Either<Failure, List<ChatMessage>>> getMessages(ChatSession session, {DateTime? since});

  /// Messages of any of the visitor's conversations, open or closed, oldest first.
  Future<Either<Failure, List<ChatMessage>>> getConversationMessages(String conversationId);

  /// The visitor's messages across all conversations, newest first: at most
  /// [limit], only those after [since] when given. Empty, without a request,
  /// when no visitor id is known yet.
  Future<Either<Failure, List<ChatMessage>>> getVisitorMessages({required int limit, DateTime? since});

  /// A page of the visitor's conversations, including closed ones. Empty,
  /// without a request, when no visitor id is known yet.
  Future<Either<Failure, ChatConversationPage>> getConversations({
    required ChatConversationOrder order,
    required int page,
    required int limit,
  });

  /// The slash commands the website's robot answers (`GET .../commands`).
  Future<Either<Failure, List<ChatCommand>>> getCommands();

  /// Opens the real-time connection. Ends with [ChatSocketClosed].
  Stream<ChatSocketEvent> connect(ChatSession session);

  /// Sends [text] over the socket when open — the server confirms with a
  /// [ChatSocketAck] later and this returns `null` — otherwise over the HTTP
  /// fallback, returning the saved `message_id` right away.
  ///
  /// [replyToId] is the `message_id` of the message this replies to. The server
  /// sends the message without a quote when it does not know the id.
  Future<Either<Failure, String?>> sendText(ChatSession session, String text, {String? replyToId});

  /// Uploads the file of [attachment]; [onProgress] gets 0–1.
  Future<Either<Failure, UploadedMedia>> uploadMedia(
    ChatAttachment attachment, {
    void Function(double progress)? onProgress,
  });

  /// Sends an uploaded file as a message; same socket/HTTP rules and
  /// [replyToId] as [sendText].
  Future<Either<Failure, String?>> sendMedia(
    ChatSession session,
    UploadedMedia media, {
    String caption = '',
    String? replyToId,
  });

  /// Same socket/HTTP rules and [replyToId] as [sendText].
  Future<Either<Failure, String?>> sendLocation(ChatSession session, ChatLocation location, {String? replyToId});

  /// Tells the agent which [button] the visitor tapped; same socket/HTTP rules
  /// as [sendText].
  Future<Either<Failure, String?>> sendButtonReply(ChatSession session, ChatButton button);

  /// Where an uploaded file can be fetched.
  String mediaUrl(String mediaId);

  Future<void> disconnect();
}
