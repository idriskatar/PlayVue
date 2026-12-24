import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:playvue/core/m3u_parser.dart';

void main() {
  group('parseM3u', () {
    test('parses header EPG url, attributes, EXTVLCOPT headers and EXTGRP', () {
      const sample = '''
#EXTM3U url-tvg="https://epg.example.com/guide.xml.gz,https://backup.example.com/e.xml"
#EXTINF:-1 tvg-id="trt1.tr" tvg-name="TRT 1" tvg-logo="https://img.example.com/trt1.png" group-title="Ulusal",TRT 1 HD
#EXTVLCOPT:http-user-agent=PlayVueAgent/1.0
#EXTVLCOPT:http-referrer=https://ref.example.com/
http://stream.example.com/trt1.ts

#EXTINF:-1 tvg-id="spor1",Spor TV
#EXTGRP:Spor
http://stream.example.com/spor.m3u8
''';

      final result = parseM3u(sample);

      expect(result.epgUrl, 'https://epg.example.com/guide.xml.gz');
      expect(result.channels.length, 2);

      final first = result.channels[0];
      expect(first.name, 'TRT 1 HD');
      expect(first.url, 'http://stream.example.com/trt1.ts');
      expect(first.tvgId, 'trt1.tr');
      expect(first.tvgName, 'TRT 1');
      expect(first.logo, 'https://img.example.com/trt1.png');
      expect(first.group, 'Ulusal');
      expect(first.headers, {
        'User-Agent': 'PlayVueAgent/1.0',
        'Referer': 'https://ref.example.com/',
      });

      final second = result.channels[1];
      expect(second.name, 'Spor TV');
      expect(second.group, 'Spor');
      expect(second.headers, isEmpty);
    });

    test('falls back to tvg-name, url and default group when fields missing', () {
      const sample = '#EXTM3U x-tvg-url="https://epg.example.com/x.xml"\r\n'
          '#EXTINF:-1 tvg-name="Yedek Ad",\r\n'
          'http://example.com/1.ts\r\n'
          '#EXTINF:-1,\r\n'
          'http://example.com/2.ts\r\n';

      final result = parseM3u(sample);

      expect(result.epgUrl, 'https://epg.example.com/x.xml');
      expect(result.channels.length, 2);
      expect(result.channels[0].name, 'Yedek Ad');
      expect(result.channels[0].group, 'Diğer');
      expect(result.channels[1].name, 'http://example.com/2.ts');
      expect(result.channels[1].group, 'Diğer');
    });

    test('parseM3uFile reads UTF-8 file from disk', () {
      final dir = Directory.systemTemp.createTempSync('playvue_m3u_test_');
      addTearDown(() => dir.deleteSync(recursive: true));

      final file = File('${dir.path}/list.m3u');
      file.writeAsStringSync('''
#EXTM3U
#EXTINF:-1 group-title="Müzik",Şarkı TV
http://example.com/muzik.ts
''');

      final result = parseM3uFile(file.path);
      expect(result.channels.length, 1);
      expect(result.channels.first.name, 'Şarkı TV');
      expect(result.channels.first.group, 'Müzik');
    });
  });
}
