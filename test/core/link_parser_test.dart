import 'package:flutter_test/flutter_test.dart';
import 'package:nusa_chat/src/core/util/link_parser.dart';

void main() {
  Map<String, String> links(String text) {
    final segments = LinkParser.parse(text);
    expect(segments.map((segment) => segment.text).join(), text);
    return {
      for (final segment in segments)
        if (segment.uri != null) segment.text: segment.uri.toString(),
    };
  }

  test('pastikan teks dipecah menjadi teks biasa dan link', () {
    expect(LinkParser.parse('Buka https://nusa.id/a?b=1#c ya'), [
      const LinkSegment('Buka '),
      LinkSegment('https://nusa.id/a?b=1#c', Uri.parse('https://nusa.id/a?b=1#c')),
      const LinkSegment(' ya'),
    ]);
    expect(LinkParser.parse('Halo'), const [LinkSegment('Halo')]);
    expect(LinkParser.parse(''), isEmpty);
  });

  test('pastikan www dan domain tanpa skema memakai https', () {
    expect(links('www.contoh.xyz, nusa.id/promo dan WA.me/62812'), {
      'www.contoh.xyz': 'https://www.contoh.xyz',
      'nusa.id/promo': 'https://nusa.id/promo',
      'WA.me/62812': 'https://wa.me/62812',
    });
    expect(links('http://10.0.0.1:8080/x'), {'http://10.0.0.1:8080/x': 'http://10.0.0.1:8080/x'});
  });

  test('pastikan tanda baca di ujung bukan bagian link', () {
    expect(links('Lihat nusa.id.').keys, ['nusa.id']);
    expect(links('(https://nusa.id/a), "https://nusa.id/b"!').keys, ['https://nusa.id/a', 'https://nusa.id/b']);
    expect(links('https://id.wikipedia.org/wiki/Medan_(kota)').keys, ['https://id.wikipedia.org/wiki/Medan_(kota)']);
  });

  test('pastikan yang bukan link web tetap teks biasa', () {
    for (final text in [
      'cs@nusa.id',
      'budi.me@contoh.xyz',
      'ftp://nusa.id',
      'Rp 10.000',
      'laporan.pdf',
      'halo.ya',
      'nusa.idx',
      'https://',
      'https://...',
      'www...',
      'javascript:alert(1)',
    ]) {
      expect(links(text), isEmpty, reason: text);
    }
  });
}
