import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:playvue/core/epg.dart';

String _xmltvTime(DateTime utc, {String offset = '+0000'}) {
  String p2(int n) => n.toString().padLeft(2, '0');
  return '${utc.year}${p2(utc.month)}${p2(utc.day)}'
      '${p2(utc.hour)}${p2(utc.minute)}${p2(utc.second)} $offset';
}

void main() {
  group('parseXmltvFile', () {
    test('parses XMLTV programmes, unescapes entities, sorts and filters window', () {
      final dir = Directory.systemTemp.createTempSync('playvue_epg_test_');
      addTearDown(() => dir.deleteSync(recursive: true));

      final now = DateTime.now().toUtc();
      final p1Start = now.subtract(const Duration(minutes: 30));
      final p1Stop = now.add(const Duration(minutes: 30));
      final p2Start = now.add(const Duration(hours: 1));
      final p2Stop = now.add(const Duration(hours: 2));
      final oldStart = now.subtract(const Duration(hours: 10));
      final oldStop = now.subtract(const Duration(hours: 9));

      // Place p2 before p1 to verify sorting by start time
      final xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<tv>
  <programme start="${_xmltvTime(p2Start)}" stop="${_xmltvTime(p2Stop)}" channel="TRT1.tr">
    <title><![CDATA[Haber &amp; Analiz]]></title>
    <desc>Canlı &lt;yayın&gt; &quot;özel&quot; &apos;program&apos;</desc>
  </programme>
  <programme start="${_xmltvTime(p1Start)}" stop="${_xmltvTime(p1Stop)}" channel="TRT1.tr">
    <title>Ana Haber</title>
  </programme>
  <programme start="${_xmltvTime(oldStart)}" stop="${_xmltvTime(oldStop)}" channel="TRT1.tr">
    <title>Eski Yayın</title>
  </programme>
</tv>
''';

      final file = File('${dir.path}/epg.xml');
      file.writeAsStringSync(xml);

      final parsed = parseXmltvFile(file.path);
      expect(parsed.containsKey('trt1.tr'), isTrue);

      final progs = parsed['trt1.tr']!;
      expect(progs.length, 2);
      expect(progs[0].title, 'Ana Haber');
      expect(progs[0].desc, isNull);
      expect(progs[1].title, 'Haber & Analiz');
      expect(progs[1].desc, 'Canlı <yayın> "özel" \'program\'');
    });

    test('parses gzipped XMLTV file and applies timezone offset', () {
      final dir = Directory.systemTemp.createTempSync('playvue_epg_gz_test_');
      addTearDown(() => dir.deleteSync(recursive: true));

      final now = DateTime.now().toUtc();
      // Local time at +0300 is UTC + 3h
      final startLocal = now.add(const Duration(hours: 3));
      final stopLocal = now.add(const Duration(hours: 4));

      final xml = '''
<tv>
  <programme start="${_xmltvTime(startLocal, offset: '+0300')}" stop="${_xmltvTime(stopLocal, offset: '+0300')}" channel="KANAL.D">
    <title>Akşam Dizisi</title>
  </programme>
</tv>
''';

      final file = File('${dir.path}/epg.xml.gz');
      file.writeAsBytesSync(gzip.encode(utf8.encode(xml)));

      final parsed = parseXmltvFile(file.path);
      final progs = parsed['kanal.d'];
      expect(progs, isNotNull);
      expect(progs!.length, 1);
      expect(progs.first.title, 'Akşam Dizisi');
      expect(progs.first.start.difference(now).inSeconds.abs(), lessThanOrEqualTo(2));
    });
  });
}
