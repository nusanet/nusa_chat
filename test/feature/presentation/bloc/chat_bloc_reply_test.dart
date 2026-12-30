import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:nusa_chat/src/config/nusa_chat_config.dart';
import 'package:nusa_chat/src/core/error/failure.dart';
import 'package:nusa_chat/src/features/data/models/message/send_message_body.dart';
import 'package:nusa_chat/src/features/data/models/message/send_message_response.dart';
import 'package:nusa_chat/src/features/data/repositories/chat_repository_impl.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_attachment.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_message.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_session.dart';
import 'package:nusa_chat/src/features/domain/entities/chat_socket_event.dart';
import 'package:nusa_chat/src/features/domain/use_cases/connect_chat_socket/connect_chat_socket.dart';
import 'package:nusa_chat/src/features/domain/use_cases/disconnect_chat_socket/disconnect_chat_socket.dart';
import 'package:nusa_chat/src/features/domain/use_cases/get_chat_history/get_chat_history.dart';
import 'package:nusa_chat/src/features/domain/use_cases/send_chat_button_reply/send_chat_button_reply.dart';
import 'package:nusa_chat/src/features/domain/use_cases/send_chat_location/send_chat_location.dart';
import 'package:nusa_chat/src/features/domain/use_cases/send_chat_media/send_chat_media.dart';
import 'package:nusa_chat/src/features/domain/use_cases/send_chat_text/send_chat_text.dart';
import 'package:nusa_chat/src/features/domain/use_cases/start_chat_session/start_chat_session.dart';
import 'package:nusa_chat/src/features/presentation/bloc/chat/bloc.dart';

import '../../../helper/mock_helper.mocks.dart';

/// Drives the bloc on the real repository, so what reaches the wire is checked.
void main() {
  late MockChatRemoteDataSource mockRemote;
  late MockChatSocketDataSource mockSocket;
  late ChatRepositoryImpl repository;

  const tSession = ChatSession(visitorId: 'v1', conversationId: 'c1', wsPath: '/v1/ws');
  const tReply = ChatReply(messageId: 'a-1', isMine: false, senderName: 'Andi', text: 'Yang mana?');
  const tLocation = ChatLocation(latitude: -6.2, longitude: 106.8);
  const tUploaded = UploadedMedia(mediaId: 'abc', messageType: 'image');
  ChatAttachment photo(String name) =>
      ChatAttachment(type: ChatMessageType.image, path: '/tmp/$name', fileName: name, mimeType: 'image/jpeg', size: 1);

  setUp(() {
    mockRemote = MockChatRemoteDataSource();
    mockSocket = MockChatSocketDataSource();
    final networkInfo = MockNetworkInfo();
    when(networkInfo.isConnected).thenAnswer((_) async => true);
    when(mockSocket.isOpen).thenReturn(true);
    repository = _TestRepository(
      remoteDataSource: mockRemote,
      socketDataSource: mockSocket,
      localDataSource: MockChatLocalDataSource(),
      networkInfo: networkInfo,
      config: const NusaChatConfig(baseUrl: 'https://x', websiteId: 'w', origin: 'o'),
      session: tSession,
      uploaded: tUploaded,
    );
  });

  Future<ChatBloc> started() async {
    final bloc = ChatBloc(
      startChatSession: StartChatSession(repository: repository),
      getChatHistory: GetChatHistory(repository: repository),
      connectChatSocket: ConnectChatSocket(repository: repository),
      sendChatText: SendChatText(repository: repository),
      sendChatMedia: SendChatMedia(repository: repository),
      sendChatLocation: SendChatLocation(repository: repository),
      sendChatButtonReply: SendChatButtonReply(repository: repository),
      disconnectChatSocket: DisconnectChatSocket(repository: repository),
    )..add(const ChatStarted());
    await bloc.stream.firstWhere((s) => s.connection == ChatConnectionStatus.connected);
    addTearDown(bloc.close);
    return bloc;
  }

  List<SendMessageBody> sent() => verify(mockSocket.send(captureAny)).captured.cast<SendMessageBody>();

  test('pastikan teks membawa quote di bubble dan context_message_id ke server', () async {
    final bloc = await started();
    bloc.add(const ChatTextSubmitted(text: 'Yang ini kak', replyTo: tReply));
    final state = await bloc.stream.firstWhere((s) => s.messages.isNotEmpty);
    await pumpEventQueue();

    expect(state.messages.single.replyTo, tReply);
    expect(sent(), [const SendMessageBody(body: 'Yang ini kak', contextMessageId: 'a-1')]);
  });

  test('pastikan lokasi membawa quote', () async {
    final bloc = await started();
    bloc.add(const ChatLocationSubmitted(location: tLocation, replyTo: tReply));
    final state = await bloc.stream.firstWhere((s) => s.messages.isNotEmpty);
    await pumpEventQueue();

    expect(state.messages.single.replyTo, tReply);
    expect(sent(), [const SendMessageBody.location(latitude: -6.2, longitude: 106.8, contextMessageId: 'a-1')]);
  });

  test('pastikan dari beberapa foto hanya yang pertama membawa quote', () async {
    final bloc = await started();
    bloc.add(ChatAttachmentsSubmitted(attachments: [photo('a.jpg'), photo('b.jpg')], replyTo: tReply));
    await bloc.stream.firstWhere((s) => s.messages.length == 2);
    await pumpEventQueue();

    expect(bloc.state.messages.map((m) => m.replyTo), [tReply, null]);
    expect(sent().map((body) => body.contextMessageId), ['a-1', null]);
  });

  group('kirim ulang', () {
    setUp(() {
      when(mockSocket.isOpen).thenReturn(false);
      when(mockRemote.sendMessage(any, any)).thenThrow(Exception('putus'));
    });

    final events = <String, ChatEvent>{
      'teks': const ChatTextSubmitted(text: 'x', replyTo: tReply),
      'foto': ChatAttachmentsSubmitted(attachments: [photo('a.jpg')], replyTo: tReply),
      'lokasi': const ChatLocationSubmitted(location: tLocation, replyTo: tReply),
    };
    for (final MapEntry(key: name, value: event) in events.entries) {
      test('pastikan $name gagal tetap membawa quote lewat fallback HTTP', () async {
        final bloc = await started();
        bloc.add(event);
        final failed = await bloc.stream.firstWhere(
          (s) => s.messages.isNotEmpty && s.messages.single.status == ChatMessageStatus.failed,
        );
        clearInteractions(mockRemote);

        when(mockRemote.sendMessage(any, any)).thenAnswer((_) async => const SendMessageResponse(messageId: 'm-1'));
        bloc.add(ChatMessageRetried(localId: failed.messages.single.localId));
        final state = await bloc.stream.firstWhere((s) => s.messages.isNotEmpty && s.messages.single.id == 'm-1');

        expect(state.messages.single.replyTo, tReply);
        final body = verify(mockRemote.sendMessage('c1', captureAny)).captured.single as SendMessageBody;
        expect(body.contextMessageId, 'a-1');
      });
    }
  });
}

/// The real sending, with the session, history and upload already done.
class _TestRepository extends ChatRepositoryImpl {
  final ChatSession session;
  final UploadedMedia uploaded;

  _TestRepository({
    required super.remoteDataSource,
    required super.socketDataSource,
    required super.localDataSource,
    required super.networkInfo,
    required super.config,
    required this.session,
    required this.uploaded,
  });

  @override
  Future<Either<Failure, ChatSession>> startSession() async => Right(session);

  @override
  Future<Either<Failure, List<ChatMessage>>> getMessages(ChatSession session, {DateTime? since}) async =>
      const Right([]);

  @override
  Stream<ChatSocketEvent> connect(ChatSession session) => Stream.value(const ChatSocketOpened());

  @override
  Future<Either<Failure, UploadedMedia>> uploadMedia(
    ChatAttachment attachment, {
    void Function(double progress)? onProgress,
  }) async => Right(uploaded);

  @override
  String mediaUrl(String mediaId) => 'https://x/$mediaId';
}
