import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:nusa_chat/nusa_chat.dart';
import 'package:nusa_chat/src/core/util/local_file.dart';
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

class _FakeRecorder extends Fake implements NusaChatVoiceRecorder {
  @override
  Future<void> start() async {}

  @override
  Future<ChatAttachment?> stop() async => const ChatAttachment(
    type: ChatMessageType.audio,
    path: '/tmp/a.ogg',
    fileName: 'a.ogg',
    mimeType: 'audio/ogg',
    size: 10,
  );

  @override
  Future<void> dispose() async {}
}

class _FakeMedia extends Fake implements NusaChatMediaService {
  @override
  Future<NusaChatPosition> currentPosition() async =>
      const NusaChatPosition(location: ChatLocation(latitude: -6.2, longitude: 106.8), accuracy: 12);

  @override
  Future<ChatAttachment?> pickDocument() async => const ChatAttachment(
    type: ChatMessageType.document,
    path: '/tmp/a.pdf',
    fileName: 'a.pdf',
    mimeType: 'application/pdf',
    size: 10,
  );

  @override
  NusaChatVoiceRecorder createRecorder() => _FakeRecorder();
}

void main() {
  late MockChatRepository mockRepository;
  late StreamController<ChatSocketEvent> socket;

  const tConfig = NusaChatConfig(baseUrl: 'https://x', websiteId: 'w', origin: 'o');
  const tSession = ChatSession(visitorId: 'v1', conversationId: 'c1', wsPath: '/v1/ws');
  const tNoAttachments = NusaChatAttachmentOptions.none();

  ChatMessage message(
    String id,
    String text, {
    bool isMine = false,
    ChatReply? replyTo,
    ChatMessageType type = ChatMessageType.text,
    ChatMessageStatus status = ChatMessageStatus.sent,
    int minute = 0,
  }) => ChatMessage(
    id: id,
    localId: id,
    text: text,
    type: type,
    isMine: isMine,
    senderName: isMine ? null : 'Andi',
    replyTo: replyTo,
    createdAt: DateTime(2026, 1, 1, 10, minute),
    status: status,
  );

  ChatBloc buildBloc() => ChatBloc(
    startChatSession: StartChatSession(repository: mockRepository),
    getChatHistory: GetChatHistory(repository: mockRepository),
    connectChatSocket: ConnectChatSocket(repository: mockRepository),
    sendChatText: SendChatText(repository: mockRepository),
    sendChatMedia: SendChatMedia(repository: mockRepository),
    sendChatLocation: SendChatLocation(repository: mockRepository),
    sendChatButtonReply: SendChatButtonReply(repository: mockRepository),
    disconnectChatSocket: DisconnectChatSocket(repository: mockRepository),
  );

  void history(List<ChatMessage> messages) =>
      when(mockRepository.getMessages(any, since: anyNamed('since'))).thenAnswer((_) async => Right(messages));

  setUp(() {
    mockRepository = MockChatRepository();
    socket = StreamController<ChatSocketEvent>.broadcast();
    when(mockRepository.startSession()).thenAnswer((_) async => const Right(tSession));
    when(mockRepository.connect(any)).thenAnswer((_) => socket.stream);
    when(mockRepository.disconnect()).thenAnswer((_) async {});
    when(
      mockRepository.sendText(any, any, replyToId: anyNamed('replyToId')),
    ).thenAnswer((_) async => const Right(null));
    when(
      mockRepository.sendLocation(any, any, replyToId: anyNamed('replyToId')),
    ).thenAnswer((_) async => const Right(null));
    when(
      mockRepository.sendMedia(any, any, caption: anyNamed('caption'), replyToId: anyNamed('replyToId')),
    ).thenAnswer((_) async => const Right(null));
    when(mockRepository.mediaUrl(any)).thenReturn('https://x/m');
    when(
      mockRepository.uploadMedia(any, onProgress: anyNamed('onProgress')),
    ).thenAnswer((_) async => const Right(UploadedMedia(mediaId: 'abc', messageType: 'document')));
    history([message('m-1', 'Lampu merah', isMine: true), message('m-2', 'Yang mana?')]);
    TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );
  });

  tearDown(() {
    TestWidgetsFlutterBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
    NusaChatLocalFile.debugIsWeb = null;
    return socket.close();
  });

  Future<void> pump(WidgetTester tester, {NusaChatPage? page}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: page ?? NusaChatPage(config: tConfig, bloc: buildBloc(), attachments: tNoAttachments),
      ),
    );
    await tester.pump();
    await tester.pump();
    socket.add(const ChatSocketOpened());
    await tester.pump();
  }

  Finder inBar(String text) => find.descendant(of: find.byType(NusaChatReplyBar), matching: find.text(text));

  /// Drags in steps, as a finger does.
  Future<void> swipe(
    WidgetTester tester,
    Finder finder,
    double distance, {
    PointerDeviceKind kind = PointerDeviceKind.touch,
  }) async {
    final gesture = await tester.startGesture(tester.getCenter(finder), kind: kind);
    for (var moved = 0; moved < distance; moved += 10) {
      await gesture.moveBy(const Offset(10, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Future<void> send(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
    await tester.tap(find.byType(NusaChatSendButton));
    await tester.pumpAndSettle();
  }

  testWidgets('pastikan geser ke kanan membalas, terkirim dengan quote, lalu pesan berikutnya bukan reply', (
    tester,
  ) async {
    await pump(tester);
    await swipe(tester, find.text('Yang mana?'), 120);

    expect(inBar('Andi'), findsOneWidget);
    expect(inBar('Yang mana?'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);

    await send(tester, 'Yang ini kak');
    verify(mockRepository.sendText(tSession, 'Yang ini kak', replyToId: 'm-2'));
    expect(find.byType(NusaChatReplyBar), findsNothing);
    final bubble = find.ancestor(of: find.text('Yang ini kak'), matching: find.byType(NusaChatBubble));
    expect(find.descendant(of: bubble, matching: find.text('Yang mana?')), findsOneWidget);

    await send(tester, 'Terima kasih');
    verify(mockRepository.sendText(tSession, 'Terima kasih'));
  });

  testWidgets('pastikan geser pendek atau dibatalkan tidak membalas', (tester) async {
    await pump(tester);
    await swipe(tester, find.text('Yang mana?'), 40);
    expect(find.byType(NusaChatReplyBar), findsNothing);

    // Far enough, then dragged back.
    final gesture = await tester.startGesture(tester.getCenter(find.text('Yang mana?')));
    await gesture.moveBy(const Offset(30, 0));
    await gesture.moveBy(const Offset(80, 0));
    await gesture.moveBy(const Offset(-60, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(NusaChatReplyBar), findsNothing);
  });

  testWidgets('pastikan menu tahan punya Balas dan Salin; quote pesan sendiri bernama Anda', (tester) async {
    await pump(tester);
    await tester.longPress(find.text('Lampu merah'));
    await tester.pumpAndSettle();
    expect(find.text('Salin'), findsOneWidget);

    await tester.tap(find.text('Balas'));
    await tester.pumpAndSettle();
    expect(inBar('Anda'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
  });

  testWidgets('pastikan pesan tanpa teks bisa dibalas, dengan ikon dan label tipenya', (tester) async {
    history([message('m-1', '', type: ChatMessageType.document)]);
    await pump(tester);
    await tester.longPress(find.byType(NusaChatDocumentContent));
    await tester.pumpAndSettle();
    expect(find.text('Salin'), findsNothing);

    await tester.tap(find.text('Balas'));
    await tester.pumpAndSettle();
    expect(inBar('Dokumen'), findsOneWidget);
    expect(find.descendant(of: find.byType(NusaChatReplyBar), matching: find.byType(WidgetSvgIcon)), findsNWidgets(2));
  });

  testWidgets('pastikan balasan bisa dibatalkan tanpa menghapus teks dan fokus', (tester) async {
    await pump(tester);
    await tester.enterText(find.byType(TextField), 'draf');
    await swipe(tester, find.text('Yang mana?'), 120);
    await tester.tap(find.byTooltip('Batal'));
    await tester.pumpAndSettle();

    expect(find.byType(NusaChatReplyBar), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
    await tester.tap(find.byType(NusaChatSendButton));
    await tester.pumpAndSettle();
    verify(mockRepository.sendText(tSession, 'draf'));
  });

  testWidgets('pastikan pesan gagal, atau replies: false, tidak bisa dibalas', (tester) async {
    history([message('m-1', 'Gagal', isMine: true, status: ChatMessageStatus.failed)]);
    await pump(tester);
    expect(find.byType(NusaChatSwipeToReply), findsNothing);

    await tester.pumpWidget(const SizedBox());
    history([message('m-2', 'Yang mana?')]);
    await pump(
      tester,
      page: NusaChatPage(config: tConfig, bloc: buildBloc(), replies: false),
    );
    expect(find.byType(NusaChatSwipeToReply), findsNothing);
    await tester.longPress(find.text('Yang mana?'));
    await tester.pumpAndSettle();
    expect(find.text('Salin'), findsOneWidget);
    expect(find.text('Balas'), findsNothing);
  });

  testWidgets('pastikan lokasi dan dokumen membawa balasan', (tester) async {
    await pump(
      tester,
      page: NusaChatPage(config: tConfig, bloc: buildBloc(), mediaService: _FakeMedia()),
    );
    await swipe(tester, find.text('Yang mana?'), 120);
    await tester.tap(find.byTooltip('Lampiran'));
    await tester.pumpAndSettle();
    // The menu opens above the reply bar, not over it.
    final bar = tester.getRect(find.byType(NusaChatReplyBar));
    expect(tester.getRect(find.text('Lokasi')).bottom, lessThanOrEqualTo(bar.top));

    await tester.tap(find.text('Lokasi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim'));
    await tester.pumpAndSettle();
    verify(
      mockRepository.sendLocation(tSession, const ChatLocation(latitude: -6.2, longitude: 106.8), replyToId: 'm-2'),
    );
    expect(find.byType(NusaChatReplyBar), findsNothing);

    // The first one is now the quote in the location's bubble.
    await swipe(tester, find.text('Yang mana?').last, 120);
    await tester.tap(find.byTooltip('Lampiran'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dokumen'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NusaChatSendButton).last);
    await tester.pumpAndSettle();
    verify(mockRepository.sendMedia(tSession, any, caption: anyNamed('caption'), replyToId: 'm-2'));
  });

  testWidgets('pastikan membalas saat merekam tidak membuka keyboard dan pesan suaranya membawa balasan', (
    tester,
  ) async {
    await pump(
      tester,
      page: NusaChatPage(config: tConfig, bloc: buildBloc(), mediaService: _FakeMedia()),
    );
    await tester.tap(find.byType(NusaChatSendButton)); // records while the field is empty
    await tester.pump();
    // No pumpAndSettle: the recording dot never stops blinking.
    final gesture = await tester.startGesture(tester.getCenter(find.text('Yang mana?')));
    await gesture.moveBy(const Offset(30, 0));
    await gesture.moveBy(const Offset(80, 0));
    await gesture.up();
    await tester.pump();

    expect(inBar('Yang mana?'), findsOneWidget);
    expect(find.text('Merekam...'), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);

    // A recording is timed with a real clock, and under a second is dropped.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1100)));
    await tester.tap(find.byType(NusaChatSendButton));
    await tester.pumpAndSettle();
    verify(mockRepository.sendMedia(tSession, any, caption: anyNamed('caption'), replyToId: 'm-2'));
    expect(find.byType(NusaChatReplyBar), findsNothing);
  });

  group('tap quote', () {
    const tQuote = ChatReply(messageId: 'm-0', isMine: true, text: 'Pesan paling awal');

    AnimatedContainer highlightOf(WidgetTester tester, Finder finder) =>
        tester.widget<AnimatedContainer>(find.ancestor(of: finder, matching: find.byType(AnimatedContainer)).first);
    double alphaOf(AnimatedContainer container) => (container.decoration! as BoxDecoration).color!.a;

    testWidgets('pastikan scroll ke pesan asal yang jauh lalu menyorotnya sebentar', (tester) async {
      history([
        message('m-0', 'Pesan paling awal', isMine: true),
        for (var i = 1; i < 60; i++) message('m-$i', 'Pesan $i\nbaris kedua', minute: i),
        message('m-60', 'Ini balasannya', replyTo: tQuote, minute: 59),
      ]);
      await pump(tester);
      expect(find.text('Pesan paling awal'), findsOneWidget); // only the quote

      await tester.tap(find.text('Pesan paling awal'));
      await tester.pump();
      await tester.pumpAndSettle(
        const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 1),
      );

      final original = find.text('Pesan paling awal');
      expect(original.hitTestable(), findsOneWidget);
      expect(alphaOf(highlightOf(tester, original)), greaterThan(0));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(alphaOf(highlightOf(tester, original)), 0);
    });

    testWidgets('pastikan quote yang pesan asalnya tidak dimuat tetap tampil tanpa tap', (tester) async {
      history([message('m-1', 'Ini balasannya', replyTo: tQuote)]);
      await pump(tester);
      expect(find.text('Pesan paling awal'), findsOneWidget);
      expect(tester.widget<NusaChatQuote>(find.byType(NusaChatQuote)).onTap, isNull);
    });
  });

  group('web', () {
    setUp(() => NusaChatLocalFile.debugIsWeb = true);

    Finder arrowOf(String text) => find.descendant(
      of: find.ancestor(of: find.text(text), matching: find.byType(NusaChatBubble)),
      matching: find.byTooltip('Opsi pesan'),
    );

    /// Hovers the bubble with [text], then clicks its arrow.
    Future<TestGesture> openMenu(WidgetTester tester, String text) async {
      expect(arrowOf(text).hitTestable(), findsNothing);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.text(text)));
      await tester.pump();
      await mouse.moveTo(tester.getCenter(arrowOf(text)));
      await tester.pump();
      await mouse.down(tester.getCenter(arrowOf(text)));
      await mouse.up();
      await tester.pumpAndSettle();
      return mouse;
    }

    testWidgets('pastikan panah di bubble membuka menu Balas dan Salin', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
        return null;
      });
      await pump(tester);
      final mouse = await openMenu(tester, 'Yang mana?');
      await tester.tap(find.text('Salin'));
      await tester.pumpAndSettle();
      expect(copied, 'Yang mana?');
      expect(find.text('Pesan disalin'), findsOneWidget);

      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      await mouse.removePointer();
      await openMenu(tester, 'Lampu merah');
      await tester.tap(find.text('Balas'));
      await tester.pumpAndSettle();
      expect(inBar('Lampu merah'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).focusNode!.hasFocus, isTrue);
    });

    testWidgets('pastikan menu hanya berisi Salin saat replies: false', (tester) async {
      await pump(
        tester,
        page: NusaChatPage(config: tConfig, bloc: buildBloc(), attachments: tNoAttachments, replies: false),
      );
      await openMenu(tester, 'Yang mana?');
      expect(find.text('Salin'), findsOneWidget);
      expect(find.text('Balas'), findsNothing);
    });

    testWidgets('pastikan drag mouse di teks menyeleksi, di luar teks membalas', (tester) async {
      await pump(tester);
      await swipe(tester, find.text('Yang mana?'), 120, kind: PointerDeviceKind.mouse);
      expect(find.byType(NusaChatReplyBar), findsNothing);

      final time = find.descendant(
        of: find.ancestor(of: find.text('Yang mana?'), matching: find.byType(NusaChatBubble)),
        matching: find.text('10:00'),
      );
      await swipe(tester, time, 120, kind: PointerDeviceKind.mouse);
      expect(inBar('Yang mana?'), findsOneWidget);
    });

    /// [steps] of two fingers sliding on a trackpad; to the right is negative.
    Future<void> slide(
      WidgetTester tester,
      List<Offset> steps, {
      PointerDeviceKind kind = PointerDeviceKind.trackpad,
    }) async {
      final pointer = TestPointer(9, kind);
      pointer.hover(tester.getCenter(find.text('Yang mana?')));
      for (final step in steps) {
        await tester.sendEventToBinding(pointer.scroll(step));
        await tester.pump(const Duration(milliseconds: 16));
      }
    }

    double rowOffset(WidgetTester tester) => tester
        .widget<Transform>(
          find.descendant(
            of: find.ancestor(of: find.text('Yang mana?'), matching: find.byType(NusaChatSwipeToReply)),
            matching: find.byKey(const ValueKey('row')),
          ),
        )
        .transform
        .getTranslation()
        .x;

    testWidgets('pastikan geser dua jari di trackpad membalas sekali saja', (tester) async {
      await pump(tester);
      await slide(tester, List.filled(4, const Offset(-20, 1)));
      expect(inBar('Yang mana?'), findsOneWidget);

      // The momentum after it does not reply again.
      await tester.tap(find.byTooltip('Batal'));
      await tester.pump(const Duration(milliseconds: 16));
      await slide(tester, List.filled(6, const Offset(-20, 0)));
      expect(find.byType(NusaChatReplyBar), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(rowOffset(tester), 0);

      await slide(tester, List.filled(4, const Offset(-20, 0)));
      expect(inBar('Yang mana?'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(milliseconds: 200));
    });

    testWidgets('pastikan geser trackpad yang pendek, ke kiri, vertikal, atau roda mouse tidak membalas', (
      tester,
    ) async {
      await pump(tester);
      await slide(tester, const [Offset(-30, 0)]);
      expect(rowOffset(tester), 30);
      await slide(tester, const [Offset(10, 0)]);
      expect(rowOffset(tester), 20);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      expect(rowOffset(tester), 0);

      await slide(tester, List.filled(5, const Offset(20, 0)));
      await slide(tester, List.filled(5, const Offset(-20, 30)));
      await slide(tester, List.filled(5, const Offset(-20, 0)), kind: PointerDeviceKind.mouse);
      expect(rowOffset(tester), 0);
      expect(find.byType(NusaChatReplyBar), findsNothing);
    });
  });

  testWidgets('pastikan bubbleBuilder mendapat onReply dan onQuoteTap', (tester) async {
    history([
      message('m-1', 'Awal'),
      message(
        'm-2',
        'Balasan',
        replyTo: const ChatReply(messageId: 'm-1', isMine: false, text: 'Awal'),
      ),
    ]);
    final data = <String, NusaChatMessageData>{};
    await pump(
      tester,
      page: NusaChatPage(
        config: tConfig,
        bloc: buildBloc(),
        attachments: tNoAttachments,
        bubbleBuilder: (context, message) {
          data[message.message.id!] = message;
          return Text('custom ${message.displayText}');
        },
      ),
    );
    expect(data['m-1']!.onQuoteTap, isNull);
    expect(data['m-2']!.onQuoteTap, isNotNull);
    data['m-2']!.onReply!();
    await tester.pump();
    expect(inBar('Balasan'), findsOneWidget);
  });

  group('tampilan quote', () {
    Future<void> pumpBubble(WidgetTester tester, Widget bubble, {NusaChatTheme? theme}) => tester.pumpWidget(
      MaterialApp(
        home: NusaChatThemeScope(
          theme: theme ?? NusaChatTheme.fallback(),
          child: Scaffold(body: bubble),
        ),
      ),
    );
    const long = ChatReply(
      messageId: 'm',
      isMine: false,
      text:
          'Pesan yang sangat panjang sekali sampai lebih dari dua baris di dalam quote yang lebarnya terbatas ini kak',
    );

    testWidgets('pastikan lebar quote mengikuti isi bubble, paling lebar bubbleMaxWidth', (tester) async {
      // The quote spans the bubble but for a 4px inset on each side.
      Future<double> width(ChatReply reply, String text, {Widget? media, bool selectable = false}) async {
        await pumpBubble(
          tester,
          NusaChatBubble(
            text: text,
            time: '10:00',
            media: media,
            selectable: selectable,
            quote: NusaChatQuote(reply: reply),
          ),
        );
        expect(tester.takeException(), isNull);
        return tester.getSize(find.byType(NusaChatQuote)).width;
      }

      const short = ChatReply(messageId: 'm', isMine: true, text: 'Ya');
      expect(await width(short, 'Ok'), lessThan(150));
      expect(await width(short, 'Teks balasan yang jauh lebih panjang'), greaterThan(150));
      expect(await width(long, 'Ok'), 232);
      expect(await width(long, 'Ok', selectable: true), 232);
      expect(await width(short, '', media: const SizedBox(height: 40)), 232);
    });

    testWidgets('pastikan warna quote bisa diganti lewat tema', (tester) async {
      final theme = NusaChatTheme.fallback().copyWith(
        myQuoteColor: const Color(0xFF111111),
        myQuoteNameStyle: const TextStyle(color: Color(0xFF222222)),
        myQuoteTextStyle: const TextStyle(color: Color(0xFF333333)),
        agentQuoteColor: const Color(0xFF444444),
        agentQuoteNameStyle: const TextStyle(color: Color(0xFF555555)),
        agentQuoteTextStyle: const TextStyle(color: Color(0xFF666666)),
        quotedHighlightColor: const Color(0xFF777777),
      );
      expect(theme.quotedHighlightColor, const Color(0xFF777777));
      for (final (mine, fill, name, text) in [(true, 1, 2, 3), (false, 4, 5, 6)]) {
        Color shade(int n) => Color(0xFF000000 | 0x111111 * n);
        await pumpBubble(
          tester,
          NusaChatQuote(reply: long, inMyBubble: mine),
          theme: theme,
        );
        final box = tester.widget<DecoratedBox>(
          find.descendant(of: find.byType(NusaChatQuote), matching: find.byType(DecoratedBox)).first,
        );
        expect((box.decoration as BoxDecoration).color, shade(fill));
        expect(tester.widget<Text>(find.text('Customer Service')).style!.color, shade(name));
        expect(tester.widget<Text>(find.text(long.text)).style!.color, shade(text));
      }
    });
  });
}
