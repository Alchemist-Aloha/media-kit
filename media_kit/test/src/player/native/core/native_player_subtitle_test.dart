import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:media_kit/media_kit.dart';
import 'package:test/test.dart';

/// External subtitles served by a local host which requires a session cookie.
void main() {
  late HttpServer server;
  late String base;
  late Player player;
  late List<String> captions;
  // Holds back media responses, as a slow host would.
  Completer<void>? stall;

  Uint8List silence(int milliseconds) {
    final size = 96 * milliseconds;
    final data = ByteData(44 + size);
    void text(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        data.setUint8(offset + i, value.codeUnitAt(i));
      }
    }

    text(0, 'RIFF');
    data.setUint32(4, data.lengthInBytes - 8, Endian.little);
    text(8, 'WAVEfmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, 48000, Endian.little);
    data.setUint32(28, 96000, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    text(36, 'data');
    data.setUint32(40, size, Endian.little);
    return data.buffer.asUint8List();
  }

  setUp(() async {
    MediaKit.ensureInitialized();
    NativePlayer.test = true;
    captions = [];
    stall = null;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    base = 'http://127.0.0.1:${server.port}';
    server.listen((request) async {
      final response = request.response;
      final name = request.uri.pathSegments.last;
      try {
        if (request.headers.value('cookie') != 'session=abc' ||
            name == 'missing') {
          response.statusCode = 404;
        } else if (name.endsWith('.wav')) {
          await stall?.future;
          response.add(silence(name == 'long.wav' ? 20000 : 600));
        } else {
          captions.add(name);
          response.write(
            'WEBVTT\n\n00:00:00.000 --> 00:01:00.000\ncaption $name\n',
          );
        }
        await response.close();
      } on Exception {
        // The player closed the connection.
      }
    });
    player = Player();
  });

  tearDown(() async {
    await player.dispose();
    await server.close(force: true);
  });

  Media media(String name) =>
      Media('$base/$name', httpHeaders: {'Cookie': 'session=abc'});
  SubtitleTrack caption(String name) => SubtitleTrack.uri('$base/$name');
  Future<void> shows(String text) async {
    final deadline = DateTime.now().add(const Duration(seconds: 8));
    while (player.state.subtitle.first != text) {
      if (DateTime.now().isAfter(deadline)) {
        fail('Expected "$text", got ${player.state.subtitle}');
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  test('a track set right after open is sent with the media headers', () async {
    for (var i = 0; i < 5; i++) {
      await player.open(media('long.wav'), play: false);
      await player.setSubtitleTrack(caption('en'));
      await shows('caption en');
      expect(player.state.track.subtitle, caption('en'));
    }
    expect(captions, List.filled(5, 'en'));
  });

  test('waits for an open which was not awaited', () async {
    unawaited(player.open(media('long.wav'), play: false));
    await player.setSubtitleTrack(caption('en'));
    await shows('caption en');
  });

  test('a failed switch throws and keeps the previous track', () async {
    await player.open(media('long.wav'), play: false);
    await player.setSubtitleTrack(caption('en'));
    await shows('caption en');
    await expectLater(
      player.setSubtitleTrack(caption('missing')),
      throwsException,
    );
    expect(player.state.track.subtitle, caption('en'));
    expect(player.state.subtitle.first, 'caption en');
  });

  test('switching to a track with the same line keeps it shown', () async {
    await player.open(media('long.wav'), play: false);
    await player.setSubtitleTrack(caption('en'));
    await shows('caption en');
    await player.setSubtitleTrack(
      SubtitleTrack.uri('$base/en', title: 'Other'),
    );
    await shows('caption en');
  });

  test('a track throws when no media could be loaded', () async {
    await expectLater(player.setSubtitleTrack(caption('en')), throwsStateError);
    await player.open(media('missing'), play: false);
    await expectLater(player.setSubtitleTrack(caption('en')), throwsStateError);
  });

  test('loading media does not block, and the last selection wins', () async {
    stall = Completer<void>();
    await player.open(media('long.wav'), play: false);
    final first = player.setSubtitleTrack(caption('en'));
    final second = player.setSubtitleTrack(caption('de'));
    await player.setVolume(50).timeout(const Duration(seconds: 1));
    stall!.complete();
    await Future.wait([first, second]);
    await shows('caption de');
    expect(captions, ['de']);
  });

  test('opening other media drops a pending track', () async {
    stall = Completer<void>();
    await player.open(media('long.wav'), play: false);
    final pending = player.setSubtitleTrack(caption('en'));
    // Let the request read the current load before it is replaced.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    stall!.complete();
    stall = null;
    await player.open(media('short.wav'), play: false);
    await pending;
    await player.setSubtitleTrack(caption('de'));
    await shows('caption de');
  });

  test('dispose releases a pending track', () async {
    stall = Completer<void>();
    await player.open(media('long.wav'), play: false);
    final pending = player.setSubtitleTrack(caption('en'));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await player.dispose().timeout(const Duration(seconds: 10));
    await pending.timeout(const Duration(seconds: 1));
    stall!.complete();
  });

  test('a looping playlist keeps the track, unless it was disabled', () async {
    await player.setPlaylistMode(PlaylistMode.loop);
    await player.open(media('short.wav'), play: false);
    await player.setSubtitleTrack(caption('en'));
    await player.play();
    final deadline = DateTime.now().add(const Duration(seconds: 8));
    while (captions.length < 3 && DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(captions.length, greaterThanOrEqualTo(3));
    await shows('caption en');
    // The end of every pass resets the state until the track is restored.
    if (player.state.track.subtitle != caption('en')) {
      await player.stream.track
          .firstWhere((track) => track.subtitle == caption('en'))
          .timeout(const Duration(seconds: 5));
    }

    await player.setSubtitleTrack(SubtitleTrack.no());
    await Future<void>.delayed(const Duration(milliseconds: 100));
    final count = captions.length;
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    expect(captions.length, count);
    expect(player.state.subtitle.first, isEmpty);
  });
}
