import 'dart:math' as math;
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietmap_live_free/voice_gate.dart';
import 'package:vietmap_live_free/group_radio.dart';

void main() {
  test('Voice gate holds pauses then closes with quiet samples', () async {
    final gate = VoiceGate();
    final quiet = Uint8List(960);
    expect(gate.accept(quiet), isFalse);
    expect(gate.accept(Uint8List(0)), isFalse);
    final frame = Int16List.fromList(List.generate(
        960, (i) => (4200 * math.sin(2 * math.pi * 520 * i / 16000)).round()));
    expect(gate.accept(Uint8List.view(frame.buffer)), isTrue);
    expect(gate.accept(quiet), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 510));
    expect(gate.accept(quiet), isFalse);
  });
  test('Duck local music during speech and restore afterward', () {
    expect(musicGain(true), closeTo(0.18, 0.001));
    expect(musicGain(false), 1);
  });
  test('Backoff is bounded during prolonged loss of Wi-Fi', () {
    expect([for (int i = 0; i <= 6; i++) reconnectDelay(i).inSeconds],
        [1, 2, 4, 8, 16, 16, 16]);
  });
  test('An unreachable peer expires and an authenticated heartbeat restores it',
      () async {
    final changes = <int>[];
    final room = GroupRadio(
        (count, speaker) => changes.add(count), (bytes) {}, () => fail('UDP'));
    addTearDown(room.close);
    room.codec = await RoomCodec.create(GroupRadio.newCode());
    room.peers['old'] =
        (address: InternetAddress.loopbackIPv4, port: 41000, seen: -6000);
    room.refresh();
    room.heartbeat();
    room.refresh();
    expect(changes, [1, 0]);
    final encoded =
        await room.codec.encode([1, ...GroupRadio.newCode().codeUnits]);
    await room.receive(Datagram(encoded, InternetAddress.loopbackIPv4, 41010));
    expect(changes, [1, 0, 1]);
  });
}
