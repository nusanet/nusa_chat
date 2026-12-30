// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reply_to_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ReplyToResponse _$ReplyToResponseFromJson(Map<String, dynamic> json) => ReplyToResponse(
  messageId: json['message_id'] as String?,
  from: json['from'] as String?,
  senderName: json['sender_name'] as String?,
  messageType: json['message_type'] as String?,
  body: json['body'] as String?,
);

Map<String, dynamic> _$ReplyToResponseToJson(ReplyToResponse instance) => <String, dynamic>{
  'message_id': instance.messageId,
  'from': instance.from,
  'sender_name': instance.senderName,
  'message_type': instance.messageType,
  'body': instance.body,
};
