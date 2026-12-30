import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietmap_live_free/voice_gate.dart';
import 'package:vietmap_live_free/group_radio.dart';
import 'package:vietmap_live_free/nearby_radio.dart';

Uint8List pcm(int n, double Function(int) sample) {
  final out = ByteData(n * 2);
  for (int i = 0; i < n; i++) {
    out.setInt16(2 * i, sample(i).round().clamp(-32768, 32767), Endian.little);
  }
  return out.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Wind, handling knocks and high frequency hiss stay muted', () {
    final gate = VoiceGate();
    for (final f in [40, 75, 110, 140, 6500]) {
      for (int i = 0; i < 35; i++) {
        expect(
            gate.accept(pcm(
                320,
                (n) =>
                    22000 * math.sin(2 * math.pi * f * (i * 320 + n) / 16000))),
            isFalse,
            reason: '$f Hz');
        expect(gate.filtered, isEmpty);
      }
    }
    expect(gate.accept(pcm(320, (i) => i == 5 ? 32000 : 0)), isFalse);
  });
  test('Speech band over rumble opens after 50 ms and preserves onset', () {
    final gate = VoiceGate();
    for (int i = 0; i < 5; i++) {
      final frame = pcm(
          160,
          (n) =>
              4700 * math.sin(2 * math.pi * 650 * (n + i * 160) / 16000) +
              6500 * math.sin(2 * math.pi * 80 * (n + i * 160) / 16000));
      expect(gate.accept(frame), i == 4);
    }
    expect(gate.filtered.length, 1600);
    expect(
        gate.accept(
            pcm(1600, (i) => 18000 * math.sin(2 * math.pi * 60 * i / 16000))),
        isTrue);
    final out = ByteData.sublistView(gate.filtered);
    expect(
        [
          for (int i = 320; i < 1600; i++)
            out.getInt16(i * 2, Endian.little).abs()
        ].reduce(math.max),
        lessThan(1200));
  });
  test('A nearby host forwards authenticated audio to the rest of the room',
      () async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(NearbyRadio.channel, (call) async {
      calls.add(call);
      return null;
    });
    addTearDown(
        () => messenger.setMockMethodCallHandler(NearbyRadio.channel, null));
    final frames = <Uint8List>[];
    final group =
        GroupRadio((n, id) {}, frames.add, () => fail('radio failure'));
    addTearDown(group.close);
    final code = GroupRadio.newCode();
    await group.start(code, useNearby: true, host: true);
    final link = group.nearby!;
    expect(calls.first.arguments['host'], true);
    expect(calls.first.arguments['label'], isNot(contains(code)));
    link.endpoints.addAll(['source', 'other']);
    final id = GroupRadio.newCode();
    final bad = await RoomCodec.create(GroupRadio.newCode());
    await link.receive('source', await bad.encode([...id.codeUnits, 1]));
    expect(group.count, 0);
    await link.receive(
        'source', await group.codec.encode([...id.codeUnits, 1]));
    expect(group.count, 1);
    final packet = await group.codec.encode([...id.codeUnits, 1, 2, 3, 4]);
    await link.receive('source', packet);
    await link.receive('source', packet);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(frames.single, [1, 2, 3, 4]);
    expect(
        calls
            .where((c) =>
                c.method == 'frame' &&
                c.arguments['except'] == 'source' &&
                (c.arguments['bytes'] as Uint8List).length == packet.length)
            .length,
        1);
    await link.event(const MethodCall('down', 'source'));
    expect(group.count, 0);
    group.close();
    expect(link.closed, true);
  });
}
