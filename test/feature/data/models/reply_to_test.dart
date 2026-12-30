import 'package:flutter_test/flutter_test.dart';
import 'package:nusa_chat/src/core/theme/nusa_chat_strings.dart';
import 'package:nusa_chat/src/features/data/models/message/message_response.dart';
import 'package:nusa_chat/src/features/data/models/message/reply_to_response.dart';
import 'package:nusa_chat/src/features/data/models/message/send_message_body.dart';
import 'package:nusa_chat/src/features/data/models/socket/socket_event_model.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_attachment.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_message.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_session.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_socket_event.dart';
import 'package:nusa_chat/src/features/domain/use_cases/send_chat_location/send_chat_location.dart';
import 'package:nusa_chat/src/features/domain/use_cases/send_chat_media/send_chat_media.dart';
import 'package:nusa_chat/src/features/domain/use_cases/send_chat_text/send_chat_text.dart';
import 'package:nusa_chat/src/features/presentation/bloc/chat/bloc.dart';

void main() {
  const tReplyJson = {
    'message_id': '10c55d2a',
    'from': 'visitor',
    'sender_name': null,
    'message_type': 'text',
    'body': 'Paket 100 Mbps masih ada?',
  };
  const tReply = ChatReply(messageId: '10c55d2a', isMine: true, text: 'Paket 100 Mbps masih ada?');

  group('ReplyToResponse', () {
    test('pastikan fromJson, toJson dan toEntity sesuai kontrak bridge', () {
      final response = ReplyToResponse.fromJson(tReplyJson);
      expect(response.toJson(), tReplyJson);
      expect(response.toEntity(), tReply);
      expect(response, ReplyToResponse.fromJson(tReplyJson));
      expect(response.toString(), contains('10c55d2a'));
    });

    test('pastikan pesan agent membawa nama pengirimnya', () {
      const response = ReplyToResponse(
        messageId: 'a',
        from: 'agent',
        senderName: 'Andi',
        messageType: 'image',
        body: '',
      );
      expect(
        response.toEntity(),
        const ChatReply(messageId: 'a', isMine: false, senderName: 'Andi', type: ChatMessageType.image),
      );
    });

    test('pastikan null tanpa message_id, dan body null jadi kosong', () {
      expect(const ReplyToResponse(messageId: null).toEntity(), isNull);
      expect(const ReplyToResponse(messageId: '').toEntity(), isNull);
      expect(const ReplyToResponse(messageId: 'a').toEntity()!.text, '');
    });
  });

  test('pastikan push agent membawa quote, dan null kalau bukan reply', () {
    ChatMessage push(Object? replyTo) {
      final event = SocketEventModel.fromJson({
        'type': 'message',
        'from': 'agent',
        'message_type': 'text',
        'body': 'Masih tersedia kak',
        'message_id': 'm-2',
        'reply_to': replyTo,
      }).toEntity();
      return (event as ChatSocketIncomingMessage).message;
    }

    expect(push(tReplyJson).replyTo, tReply);
    expect(push(null).replyTo, isNull);
  });

  test('pastikan baris riwayat membawa quote dua arah', () {
    for (final direction in ['inbound', 'outbound']) {
      final json = {'message_id': 'm', 'direction': direction, 'type': 'text', 'body': 'x', 'reply_to': tReplyJson};
      final row = MessageResponse.fromJson(json);
      expect(row.toEntity().replyTo, tReply);
      expect(row.toJson()['reply_to'], tReplyJson);
    }
    const plain = MessageResponse(messageId: 'm', direction: 'inbound', type: 'text');
    expect(plain.toEntity().replyTo, isNull);
  });

  test('pastikan context_message_id ikut di teks, media dan lokasi', () {
    expect(const SendMessageBody(body: 'Yang ini', contextMessageId: 'm').toJson(), {
      'type': 'message',
      'body': 'Yang ini',
      'context_message_id': 'm',
    });
    expect(const SendMessageBody.media(messageType: 'image', mediaId: 'a', contextMessageId: 'm').toJson(), {
      'type': 'message',
      'message_type': 'image',
      'media_id': 'a',
      'context_message_id': 'm',
    });
    expect(const SendMessageBody.location(latitude: 1, longitude: 2, contextMessageId: 'm').toJson(), {
      'type': 'location',
      'latitude': 1.0,
      'longitude': 2.0,
      'context_message_id': 'm',
    });
    expect(const SendMessageBody(body: 'x').toJson().containsKey('context_message_id'), isFalse);
  });

  group('ChatReply.of', () {
    ChatMessage message({
      String? id = 'm-1',
      ChatMessageStatus status = ChatMessageStatus.sent,
      ChatMessageType type = ChatMessageType.text,
      String text = ' Halo ',
      ChatMedia? media,
    }) => ChatMessage(
      id: id,
      localId: 'l',
      text: text,
      type: type,
      media: media,
      isMine: false,
      senderName: 'Andi',
      createdAt: DateTime.utc(2026),
      status: status,
    );

    test('pastikan meringkas pesan tersimpan', () {
      expect(
        ChatReply.of(message()),
        const ChatReply(messageId: 'm-1', isMine: false, senderName: 'Andi', text: 'Halo'),
      );
    });

    test('pastikan dokumen tanpa keterangan memakai nama file', () {
      ChatReply? document(String text, ChatMedia? media) =>
          ChatReply.of(message(type: ChatMessageType.document, text: text, media: media));
      expect(document('', const ChatMedia(fileName: 'a.pdf'))!.text, 'a.pdf');
      expect(document('Invoice', const ChatMedia(fileName: 'a.pdf'))!.text, 'Invoice');
      expect(document('', null)!.text, '');
    });

    test('pastikan null kalau pesan belum tersimpan atau gagal', () {
      expect(ChatReply.of(message(id: null)), isNull);
      expect(ChatReply.of(message(id: '')), isNull);
      expect(ChatReply.of(message(status: ChatMessageStatus.pending)), isNull);
      expect(ChatReply.of(message(status: ChatMessageStatus.failed)), isNull);
    });
  });

  test('pastikan copyWith mempertahankan quote', () {
    final message = ChatMessage(localId: 'l', text: 'x', isMine: true, createdAt: DateTime.utc(2026), replyTo: tReply);
    expect(message.copyWith(id: 'm').replyTo, tReply);
    expect(message.toString(), contains('10c55d2a'));
  });

  test('pastikan props dan toString model membawa reply', () {
    const tReplyTo = ReplyToResponse(messageId: '10c55d2a');
    const row = MessageResponse(messageId: 'm', direction: 'inbound', type: 'text', replyTo: tReplyTo);
    expect(row.props, contains(tReplyTo));
    expect(row.toString(), contains('10c55d2a'));
    const push = SocketAgentMessageModel(messageId: 'm', messageType: 'text', replyTo: tReplyTo);
    expect(push.props, contains(tReplyTo));
    const body = SendMessageBody(body: 'x', contextMessageId: '10c55d2a');
    expect(body.props, contains('10c55d2a'));
    expect(body.toString(), contains('10c55d2a'));
  });

  test('pastikan props dan toString event dan params membawa reply', () {
    const tSession = ChatSession(visitorId: 'v', conversationId: 'c', wsPath: '/ws');
    const tPhoto = ChatAttachment(
      type: ChatMessageType.image,
      path: '/tmp/a.jpg',
      fileName: 'a.jpg',
      mimeType: 'image/jpeg',
      size: 1,
    );
    const tMedia = ParamsSendChatMedia(session: tSession, attachment: tPhoto, replyToId: 'm');
    expect(tMedia.props, [tSession, tPhoto, null, 'm']);
    expect(tMedia.toString(), contains('replyToId: m'));
    const tLocation = ChatLocation(latitude: 1, longitude: 2);
    expect(const ChatTextSubmitted(text: 'x', replyTo: tReply).props, ['x', tReply]);
    expect(const ChatTextSubmitted(text: 'x', replyTo: tReply).toString(), contains('10c55d2a'));
    expect(const ChatAttachmentsSubmitted(attachments: [], replyTo: tReply).props.last, tReply);
    expect(const ChatAttachmentsSubmitted(attachments: [], replyTo: tReply).toString(), contains('10c55d2a'));
    expect(const ChatLocationSubmitted(location: tLocation, replyTo: tReply).props, [tLocation, tReply]);
    expect(const ChatLocationSubmitted(location: tLocation, replyTo: tReply).toString(), contains('10c55d2a'));
    expect(const ParamsSendChatText(session: tSession, text: 'x', replyToId: 'm').props, [tSession, 'x', 'm']);
    expect(const ParamsSendChatText(session: tSession, text: 'x', replyToId: 'm').toString(), contains('replyToId: m'));
    expect(const ParamsSendChatLocation(session: tSession, location: tLocation, replyToId: 'm').props.last, 'm');
    expect(
      const ParamsSendChatLocation(session: tSession, location: tLocation, replyToId: 'm').toString(),
      contains('replyToId: m'),
    );
  });

  group('NusaChatStrings quote', () {
    const strings = NusaChatStrings();
    ChatReply reply({
      bool isMine = false,
      String? name,
      ChatMessageType type = ChatMessageType.text,
      String text = '',
    }) => ChatReply(messageId: 'm', isMine: isMine, senderName: name, type: type, text: text);

    test('pastikan nama: Anda, nama agent, atau nama default', () {
      expect(strings.quoteName(reply(isMine: true)), 'Anda');
      expect(strings.quoteName(reply(name: 'Andi')), 'Andi');
      expect(strings.quoteName(reply()), 'Customer Service');
      expect(strings.quoteName(reply(name: 'BOT')), 'Customer Service');
    });

    test('pastikan teks didahulukan, lalu label sesuai tipe', () {
      expect(strings.quoteText(reply(type: ChatMessageType.image, text: 'Rumah')), 'Rumah');
      // e.g. a template: a type this version does not know, with usable text.
      expect(strings.quoteText(reply(type: ChatMessageType.unknown, text: 'Tagihan')), 'Tagihan');
      expect(
        {for (final type in ChatMessageType.values) type: strings.quoteText(reply(type: type))},
        {
          ChatMessageType.text: '',
          ChatMessageType.interactive: '',
          ChatMessageType.image: 'Foto',
          ChatMessageType.video: 'Video',
          ChatMessageType.document: 'Dokumen',
          ChatMessageType.audio: 'Pesan suara',
          ChatMessageType.location: 'Lokasi',
          ChatMessageType.unknown: '[Pesan tidak didukung]',
        },
      );
    });

    test('pastikan copyWith mengganti teks quote', () {
      final changed = strings.copyWith(reply: 'Reply', quoteMe: 'You', quoteImage: 'Photo');
      expect(changed.reply, 'Reply');
      expect(changed.quoteName(reply(isMine: true)), 'You');
      expect(changed.quoteText(reply(type: ChatMessageType.image)), 'Photo');
      expect(changed.quoteText(reply(type: ChatMessageType.location)), 'Lokasi');
    });
  });
}
