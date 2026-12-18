import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nusa_chat/nusa_chat.dart';
import 'package:nusa_chat/src/core/util/local_file.dart';

void main() {
  final desktop = TargetPlatformVariant.only(TargetPlatform.macOS);
  const phones = TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS});
  late TextEditingController controller;
  late FocusNode focusNode;
  late int sent;

  setUp(() {
    controller = TextEditingController();
    focusNode = FocusNode();
    sent = 0;
  });

  tearDown(() {
    NusaChatLocalFile.debugIsWeb = null;
    controller.dispose();
    focusNode.dispose();
  });

  TextField field(WidgetTester tester) => tester.widget<TextField>(find.byType(TextField));

  Future<void> pump(WidgetTester tester, {required bool web, bool enterSends = false}) async {
    NusaChatLocalFile.debugIsWeb = web;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              controller.addListener(() => setState(() {}));
              return Align(
                alignment: Alignment.bottomCenter,
                child: NusaChatInputBar(
                  composer: NusaChatComposer(
                    controller: controller,
                    focusNode: focusNode,
                    hintText: 'Tulis pesan',
                    canSend: controller.text.trim().isNotEmpty,
                    enterSends: enterSends,
                    send: () {
                      sent++;
                      controller.clear();
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.showKeyboard(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'Halo');
    await tester.pump();
  }

  testWidgets('pastikan Enter mengirim pesan di web desktop', (tester) async {
    await pump(tester, web: true);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(sent, 1);
    expect(controller.text, isEmpty);
  }, variant: desktop);

  testWidgets('pastikan Enter numpad juga mengirim di web desktop', (tester) async {
    await pump(tester, web: true);

    await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
    await tester.pump();

    expect(sent, 1);
  }, variant: desktop);

  testWidgets('pastikan Shift+Enter tidak mengirim (baris baru)', (tester) async {
    await pump(tester, web: true);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();

    expect(sent, 0);
    expect(controller.text, 'Halo');
  }, variant: desktop);

  testWidgets('pastikan Enter saat field kosong tidak mengirim', (tester) async {
    await pump(tester, web: true);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(sent, 0);
  }, variant: desktop);

  testWidgets('pastikan Enter saat IME masih menyusun kata tidak mengirim', (tester) async {
    await pump(tester, web: true);
    controller.value = const TextEditingValue(
      text: 'Halo',
      selection: TextSelection.collapsed(offset: 4),
      composing: TextRange(start: 0, end: 4),
    );
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(sent, 0);
  }, variant: desktop);

  testWidgets('pastikan tombol lain tidak mengirim', (tester) async {
    await pump(tester, web: true);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.pump();

    expect(sent, 0);
  }, variant: desktop);

  testWidgets('pastikan Enter tidak mengirim di browser ponsel (keyboard layar = baris baru)', (tester) async {
    await pump(tester, web: true);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();

    expect(sent, 0);
    expect(field(tester).textInputAction, isNull);
  }, variant: phones);

  testWidgets(
    'pastikan Enter keyboard fisik mengirim di aplikasi',
    (tester) async {
      await pump(tester, web: false);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(sent, 1);
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS, TargetPlatform.android, TargetPlatform.iOS}),
  );

  testWidgets('pastikan keyboard layar aplikasi tetap tombol baris baru tanpa enterSends', (tester) async {
    await pump(tester, web: false);

    expect(field(tester).textInputAction, isNull);
    expect(field(tester).onSubmitted, isNull);
  }, variant: phones);

  group('enterSends', () {
    testWidgets('pastikan Enter di browser ponsel mengirim', (tester) async {
      await pump(tester, web: true, enterSends: true);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();

      expect(sent, 1);
      // The Send hint would make the browser send on Shift+Enter too.
      expect(field(tester).textInputAction, isNull);
    }, variant: phones);

    testWidgets('pastikan keyboard layar aplikasi menampilkan Kirim dan mengirim', (tester) async {
      await pump(tester, web: false, enterSends: true);

      expect(field(tester).textInputAction, TextInputAction.send);
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(sent, 1);
      expect(controller.text, isEmpty);
      expect(focusNode.hasFocus, isTrue);
    }, variant: phones);

    testWidgets('pastikan Kirim di keyboard layar saat kosong tidak mengirim', (tester) async {
      await pump(tester, web: false, enterSends: true);
      await tester.enterText(find.byType(TextField), '  ');

      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump();

      expect(sent, 0);
    }, variant: phones);

    testWidgets('pastikan Shift+Enter tetap baris baru', (tester) async {
      await pump(tester, web: true, enterSends: true);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();

      expect(sent, 0);
    }, variant: desktop);
  });
}
