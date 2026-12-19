import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nusa_chat/nusa_chat.dart';

void main() {
  const text = 'Buka https://nusa.id ya';
  late List<Uri> opened;
  late int taps;
  late int longPresses;

  setUp(() {
    opened = [];
    taps = 0;
    longPresses = 0;
  });

  Future<void> pump(
    WidgetTester tester, {
    String text = text,
    bool selectable = false,
    bool links = true,
    bool retry = false,
    Widget? media,
    NusaChatTheme? theme,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NusaChatThemeScope(
            theme: theme ?? NusaChatTheme.fallback(),
            child: NusaChatBubble(
              text: text,
              time: '10:10',
              media: media,
              selectable: selectable,
              onTap: retry ? () => taps++ : null,
              onLongPress: () => longPresses++,
              onLinkTap: links ? opened.add : null,
            ),
          ),
        ),
      ),
    );
  }

  TextSpan span(WidgetTester tester, String part) {
    TextSpan? found;
    tester.widget<Text>(find.byWidgetPredicate((w) => w is Text && w.textSpan != null)).textSpan!.visitChildren((
      child,
    ) {
      if (child is TextSpan && child.text == part) found = child;
      return found == null;
    });
    return found!;
  }

  for (final selectable in [false, true]) {
    testWidgets('pastikan tap link membukanya (selectable: $selectable)', (tester) async {
      await pump(tester, selectable: selectable);
      expect(span(tester, 'https://nusa.id').style!.decoration, TextDecoration.underline);

      await tester.tapOnText(find.textRange.ofSubstring('nusa.id'));
      await tester.pumpAndSettle();
      expect(opened, [Uri.parse('https://nusa.id')]);

      await tester.tapOnText(find.textRange.ofSubstring('Buka'));
      await tester.pumpAndSettle();
      expect(opened, hasLength(1));
    });

    testWidgets('pastikan bubble gagal tetap kirim ulang saat teksnya ditap (selectable: $selectable)', (tester) async {
      await pump(tester, selectable: selectable, links: false, retry: true);
      await tester.tapOnText(find.textRange.ofSubstring('nusa.id'));
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(opened, isEmpty);
    });
  }

  testWidgets('pastikan teks berganti ikut memperbarui link', (tester) async {
    await pump(tester);
    await pump(tester, text: 'Ke www.contoh.com', media: const SizedBox(height: 10));
    await pump(tester, text: 'Ke wa.me/62');
    await pump(tester, text: 'Ke wa.me/63');
    await tester.tapOnText(find.textRange.ofSubstring('wa.me/63'));
    expect(opened, [Uri.parse('https://wa.me/63')]);
  });

  testWidgets('pastikan gaya link mengikuti tema', (tester) async {
    const style = TextStyle(color: Color(0xFF00AA00));
    await pump(
      tester,
      theme: NusaChatTheme.fallback().copyWith(agentLinkStyle: style, myLinkStyle: style),
    );
    expect(span(tester, 'https://nusa.id').style, style);
  });

  testWidgets('pastikan teks bisa dipilih dengan mouse lalu disalin', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await pump(tester, selectable: true, retry: true);

    final rect = tester.getRect(find.text(text));
    final gesture = await tester.startGesture(rect.topLeft + const Offset(1, 5), kind: PointerDeviceKind.mouse);
    // Held first: the long-press menu must not take over the drag.
    await tester.pump(const Duration(seconds: 1));
    await gesture.moveTo(rect.center);
    await tester.pump();
    await gesture.moveTo(rect.bottomRight - const Offset(1, 5));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();

    expect(copied, text);
    expect(opened, isEmpty);
    expect(longPresses, 0);
    expect(taps, 0);
  });

  testWidgets('pastikan tahan bubble tetap membuka opsi bila teks tidak bisa dipilih', (tester) async {
    await pump(tester);
    await tester.longPress(find.text(text));
    expect(longPresses, 1);
    expect(find.byType(SelectionArea), findsNothing);
  });
}
