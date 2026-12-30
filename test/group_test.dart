import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vietmap_live_free/group_radio.dart';
import 'package:vietmap_live_free/services/geocoding_service.dart';
import 'package:vietmap_live_free/services/routing_service.dart';

void main() {
  test('Three UDP peers exchange a voice frame on loopback without Internet',
      () async {
    final code = GroupRadio.newCode();
    final received = <int>[];
    final nodes = <GroupRadio>[];
    addTearDown(() {
      for (final node in nodes) {
        node.close();
      }
    });
    for (int i = 0; i < 3; i++) {
      final node = GroupRadio((n, speaker) {}, (audio) {
        if (audio.length == 640) received.add(i);
      }, () => fail('socket'));
      nodes.add(node);
      node.codec = await RoomCodec.create(code);
      final udp = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
      node.attach(udp);
    }
    for (final node in nodes) {
      for (final other in nodes) {
        if (node == other) continue;
        final s = other.socket!;
        node.candidates[s.port.toString()] = (address: s.address, port: s.port);
      }
      node.heartbeat();
      await Future<void>.delayed(const Duration(milliseconds: 30));
    }
    Future<void> waitUntil(bool Function() ready) async {
      final time = Stopwatch()..start();
      while (!ready() && time.elapsedMilliseconds < 3000) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(ready(), isTrue,
          reason: 'peers ${nodes.map((n) => n.count)} audio $received');
    }

    await waitUntil(() => nodes.every((r) => r.count == 2));
    nodes.first.transmit(Uint8List(640));
    await waitUntil(() => received.length == 2);
    expect(received, unorderedEquals([1, 2]));
  });

  test('Three listeners join, wrong rooms and duplicate packets stay silent',
      () async {
    final key = GroupRadio.newCode();

    final sender = await RoomCodec.create(key);
    final outsider = await RoomCodec.create(GroupRadio.newCode());
    final packets = <Uint8List>[];
    final receiver = GroupRadio(
        (count, owner) {}, packets.add, () => fail('unexpected error'));
    addTearDown(receiver.close);
    receiver.codec = await RoomCodec.create(key);
    Datagram packet(Uint8List bytes, int port) =>
        Datagram(bytes, InternetAddress.loopbackIPv4, port);
    for (int i = 1; i <= 3; i++) {
      await receiver.receive(packet(
          await sender.encode([1, ...GroupRadio.newCode().codeUnits]),
          5000 + i));
    }
    expect(receiver.count, 3);
    await receiver.receive(packet(
        await outsider.encode([1, ...GroupRadio.newCode().codeUnits]), 5004));
    expect(receiver.count, 3);
    final frame = await sender.encode([2, 3, 4, 5]);
    await receiver.receive(packet(frame, 5001));
    await receiver.receive(packet(frame, 5001));
    await receiver.receive(packet(await sender.encode([4, 5]), 5002));
    expect(packets, hasLength(1));
    await receiver.receive(packet(await sender.encode([2]), 5001));
    await receiver.receive(packet(await sender.encode([4, 5]), 5002));
    expect(packets, hasLength(2));
    receiver.clock.stop();
  });
  test('Motorbike route always requests motorcycle and never falls back to car',
      () async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      expect(request.url.queryParameters['vehicle'], 'motorcycle');
      expect(request.url.queryParametersAll['point'], hasLength(2));
      if (calls == 1) return http.Response('unavailable', 503);
      return http.Response(
          jsonEncode({
            'code': 'OK',
            'paths': [
              {
                'points': {
                  'coordinates': [
                    [106.0, 10.0],
                    [106.1, 10.1]
                  ]
                }
              }
            ]
          }),
          200);
    });
    final service = RoutingService(client: client, servicesKey: 'test');
    addTearDown(service.dispose);
    Future<RouteResult?> route(RoutingService api) => api.route(
        origin: const LatLng(10, 106), destination: const LatLng(10.1, 106.1));
    expect(
        await route(RoutingService(client: client, servicesKey: '')), isNull);
    expect(calls, 0);
    expect(await route(service), isNull);
    expect(calls, 1);
    expect((await route(service))?.polyline.length, 2);
    expect(calls, 2);
  });
}
