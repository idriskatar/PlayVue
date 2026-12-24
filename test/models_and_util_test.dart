import 'package:flutter_test/flutter_test.dart';
import 'package:playvue/core/util.dart';
import 'package:playvue/models/playlist.dart';
import 'package:playvue/models/recording.dart';

void main() {
  group('PlaylistInfo', () {
    test('builds Xtream m3uUrl and xtreamEpgUrl with encoded credentials', () {
      final p = PlaylistInfo(
        id: '1',
        name: 'Ev IPTV',
        type: PlaylistType.xtream,
        source: 'http://iptv.example.com:8080///',
        username: 'user name',
        password: 'p@ss&word',
      );

      expect(
        p.m3uUrl,
        'http://iptv.example.com:8080/get.php?username=user%20name&password=p%40ss%26word&type=m3u_plus&output=ts',
      );
      expect(
        p.xtreamEpgUrl,
        'http://iptv.example.com:8080/xmltv.php?username=user%20name&password=p%40ss%26word',
      );
    });

    test('serializes and deserializes JSON', () {
      final orig = PlaylistInfo(
        id: 'pl-42',
        name: 'Test Liste',
        type: PlaylistType.url,
        source: 'https://example.com/list.m3u',
        epgUrl: 'https://example.com/epg.xml',
        updateHours: 12,
        lastUpdated: 1700000000000,
        channelCount: 250,
      );

      final copy = PlaylistInfo.fromJson(orig.toJson());
      expect(copy.id, orig.id);
      expect(copy.name, orig.name);
      expect(copy.type, PlaylistType.url);
      expect(copy.source, orig.source);
      expect(copy.epgUrl, orig.epgUrl);
      expect(copy.updateHours, 12);
      expect(copy.lastUpdated, 1700000000000);
      expect(copy.channelCount, 250);
      expect(copy.xtreamEpgUrl, isNull);
    });
  });

  group('RecTask & recStatusFrom', () {
    test('maps status names and defaults unknown to failed', () {
      expect(recStatusFrom('scheduled'), RecStatus.scheduled);
      expect(recStatusFrom('recording'), RecStatus.recording);
      expect(recStatusFrom('done'), RecStatus.done);
      expect(recStatusFrom('unknown_state'), RecStatus.failed);
      expect(recStatusFrom(null), RecStatus.failed);
    });

    test('computes endMs and roundtrips JSON', () {
      final task = RecTask(
        id: 'rec-1',
        channel: 'TRT 1',
        url: 'http://example.com/live.ts',
        userAgent: 'PlayVue',
        startMs: 1700000000000,
        durationSec: 3600,
        status: RecStatus.done,
        path: '/tmp/trt1.ts',
        bytes: 1024 * 1024,
      );

      expect(task.endMs, 1700003600000);

      final copy = RecTask.fromJson(task.toJson());
      expect(copy.id, task.id);
      expect(copy.channel, task.channel);
      expect(copy.status, RecStatus.done);
      expect(copy.bytes, 1024 * 1024);
      expect(copy.path, '/tmp/trt1.ts');
    });
  });

  group('util formatting helpers', () {
    test('fmtSize formats B, KB, MB, GB', () {
      expect(fmtSize(512), '512 B');
      expect(fmtSize(2048), '2 KB');
      expect(fmtSize(5 * 1024 * 1024), '5.0 MB');
      expect(fmtSize(2 * 1024 * 1024 * 1024), '2.00 GB');
    });

    test('fmtDuration formats minutes and hours', () {
      expect(fmtDuration(1800), '30 dk');
      expect(fmtDuration(3600), '1 sa');
      expect(fmtDuration(5400), '1 sa 30 dk');
    });

    test('fmtClock formats mm:ss and h:mm:ss', () {
      expect(fmtClock(const Duration(seconds: -5)), '00:00');
      expect(fmtClock(const Duration(minutes: 4, seconds: 7)), '04:07');
      expect(fmtClock(const Duration(hours: 1, minutes: 2, seconds: 9)), '1:02:09');
    });
  });
}
