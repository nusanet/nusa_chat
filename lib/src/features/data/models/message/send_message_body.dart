import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'send_message_body.g.dart';

/// What the visitor sends, identical over WebSocket and the HTTP fallback
/// (docs/15-websocket-guide.md § 2, docs/13-media-support.md § Protokol WS):
///
/// - text: `{"type": "message", "body": "..."}`
/// - media: `{"type": "message", "message_type": "image", "media_id": "...", "caption": "..."}`
/// - location: `{"type": "location", "latitude": -6.2, "longitude": 106.8}`
/// - button tap: `{"type": "button_reply", "button_id": "...", "button_title": "..."}`
///
/// Text, media and location take a `context_message_id`: the message replied to.
@JsonSerializable(includeIfNull: false)
class SendMessageBody extends Equatable {
  @JsonKey(name: 'type')
  final String type;
  @JsonKey(name: 'body')
  final String? body;
  @JsonKey(name: 'message_type')
  final String? messageType;
  @JsonKey(name: 'media_id')
  final String? mediaId;
  @JsonKey(name: 'caption')
  final String? caption;
  @JsonKey(name: 'latitude')
  final double? latitude;
  @JsonKey(name: 'longitude')
  final double? longitude;
  @JsonKey(name: 'button_id')
  final String? buttonId;
  @JsonKey(name: 'button_title')
  final String? buttonTitle;
  @JsonKey(name: 'context_message_id')
  final String? contextMessageId;

  const SendMessageBody({
    this.type = 'message',
    this.body,
    this.messageType,
    this.mediaId,
    this.caption,
    this.latitude,
    this.longitude,
    this.buttonId,
    this.buttonTitle,
    this.contextMessageId,
  });

  /// A media message; the file was uploaded first and got [mediaId].
  const SendMessageBody.media({
    required String this.messageType,
    required String this.mediaId,
    this.caption,
    this.contextMessageId,
  }) : type = 'message',
       body = null,
       latitude = null,
       longitude = null,
       buttonId = null,
       buttonTitle = null;

  const SendMessageBody.location({required double this.latitude, required double this.longitude, this.contextMessageId})
    : type = 'location',
      body = null,
      messageType = null,
      mediaId = null,
      caption = null,
      buttonId = null,
      buttonTitle = null;

  const SendMessageBody.buttonReply({required String this.buttonId, required String this.buttonTitle})
    : type = 'button_reply',
      body = null,
      messageType = null,
      mediaId = null,
      caption = null,
      latitude = null,
      longitude = null,
      contextMessageId = null;

  factory SendMessageBody.fromJson(Map<String, dynamic> json) => _$SendMessageBodyFromJson(json);

  Map<String, dynamic> toJson() => _$SendMessageBodyToJson(this);

  @override
  List<Object?> get props => [
    type,
    body,
    messageType,
    mediaId,
    caption,
    latitude,
    longitude,
    buttonId,
    buttonTitle,
    contextMessageId,
  ];

  @override
  String toString() {
    return 'SendMessageBody{type: $type, body: $body, messageType: $messageType, mediaId: $mediaId, caption: $caption, latitude: $latitude, longitude: $longitude, buttonId: $buttonId, buttonTitle: $buttonTitle, contextMessageId: $contextMessageId}';
  }
}
