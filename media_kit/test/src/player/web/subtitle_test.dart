@TestOn('browser')
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:media_kit/media_kit.dart';
import 'package:test/test.dart';

void main() {
  test('shows every overlapping cue and stops when disabled', () async {
    MediaKit.ensureInitialized();
    // 5 s of 8 kHz, 8-bit silence.
    final wav = ByteData(44 + 40000);
    void text(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        wav.setUint8(offset + i, value.codeUnitAt(i));
      }
    }

    text(0, 'RIFF');
    wav.setUint32(4, wav.lengthInBytes - 8, Endian.little);
    text(8, 'WAVEfmt ');
    wav.setUint32(16, 16, Endian.little);
    wav.setUint16(20, 1, Endian.little);
    wav.setUint16(22, 1, Endian.little);
    wav.setUint32(24, 8000, Endian.little);
    wav.setUint32(28, 8000, Endian.little);
    wav.setUint16(32, 1, Endian.little);
    wav.setUint16(34, 8, Endian.little);
    text(36, 'data');
    wav.setUint32(40, 40000, Endian.little);
    wav.buffer.asUint8List().fillRange(44, 40044, 128);

    final player = Player();
    addTearDown(player.dispose);
    await player.open(
      Media('data:audio/wav;base64,${base64Encode(wav.buffer.asUint8List())}'),
      play: false,
    );
    final shown = player.stream.subtitle
        .firstWhere((lines) => lines.first.isNotEmpty)
        .timeout(const Duration(seconds: 10));
    await player.setSubtitleTrack(
      SubtitleTrack.data(
        'WEBVTT\n\n'
        '00:01.000 --> 00:02.000\none\n\n'
        '00:01.000 --> 00:02.000\ntwo\n\n'
        '00:01.000 --> 00:02.000\nthree\n\n'
        '00:03.000 --> 00:04.000\nlater\n',
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await player.seek(const Duration(milliseconds: 1500));
    expect(await shown, ['one', 'two\nthree']);

    await player.setSubtitleTrack(SubtitleTrack.no());
    expect(player.state.track.subtitle, SubtitleTrack.no());
    await player.seek(const Duration(milliseconds: 3500));
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(player.state.subtitle, ['', '']);
  });
}
