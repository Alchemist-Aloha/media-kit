import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

class _Stream extends Fake implements PlayerStream {
  final controller = StreamController<List<String>>.broadcast();
  @override
  Stream<List<String>> get subtitle => controller.stream;
}

class _Player extends Fake implements Player {
  _Player(String text) : state = PlayerState(subtitle: [text, '']);
  @override
  final PlayerState state;
  @override
  final _Stream stream = _Stream();
}

class _Controller extends Fake implements VideoController {
  _Controller(String text) : player = _Player(text);
  @override
  final _Player player;
}

void main() {
  Widget view(_Controller controller, double bottom) => MaterialApp(
        home: SubtitleView(
          controller: controller,
          configuration: SubtitleViewConfiguration(
            padding: EdgeInsets.only(bottom: bottom),
          ),
        ),
      );

  testWidgets('follows padding changes', (tester) async {
    final controller = _Controller('text');
    await tester.pumpWidget(view(controller, 20));
    final before = tester.getBottomLeft(find.text('text')).dy;
    await tester.pumpWidget(view(controller, 200));
    await tester.pumpAndSettle();
    expect(before - tester.getBottomLeft(find.text('text')).dy, 180);
  });

  testWidgets('follows a replaced controller', (tester) async {
    final first = _Controller('first');
    final second = _Controller('second');
    await tester.pumpWidget(view(first, 20));
    await tester.pumpWidget(view(second, 20));
    expect(find.text('second'), findsOneWidget);
    expect(first.player.stream.controller.hasListener, isFalse);
    second.player.stream.controller.add(['next', '']);
    await tester.pumpAndSettle();
    expect(find.text('next'), findsOneWidget);
  });
}
