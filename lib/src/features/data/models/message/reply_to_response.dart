import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_message.dart';

part 'reply_to_response.g.dart';

/// `reply_to` of an agent push and of a history row: a summary of the quoted
/// message (docs/15-websocket-guide.md § Quote).
@JsonSerializable()
class ReplyToResponse extends Equatable {
  @JsonKey(name: 'message_id')
  final String? messageId;

  /// `visitor` or `agent`.
  @JsonKey(name: 'from')
  final String? from;
  @JsonKey(name: 'sender_name')
  final String? senderName;
  @JsonKey(name: 'message_type')
  final String? messageType;

  /// Text, caption or file name, at most 150 characters; empty when the
  /// message has none.
  @JsonKey(name: 'body')
  final String? body;

  const ReplyToResponse({required this.messageId, this.from, this.senderName, this.messageType, this.body});

  factory ReplyToResponse.fromJson(Map<String, dynamic> json) => _$ReplyToResponseFromJson(json);

  Map<String, dynamic> toJson() => _$ReplyToResponseToJson(this);

  /// Null without a `message_id`: there is no message to refer to.
  ChatReply? toEntity() {
    final id = messageId;
    if (id == null || id.isEmpty) return null;
    return ChatReply(
      messageId: id,
      isMine: from == 'visitor',
      senderName: senderName,
      type: ChatMessageType.fromValue(messageType),
      text: body?.trim() ?? '',
    );
  }

  @override
  List<Object?> get props => [messageId, from, senderName, messageType, body];

  @override
  String toString() {
    return 'ReplyToResponse{messageId: $messageId, from: $from, senderName: $senderName, messageType: $messageType, body: $body}';
  }
}
