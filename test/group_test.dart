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
  group('Keyless OSRM routing', () {
    http.Response routeFound() => http.Response(
        jsonEncode({
          'code': 'Ok',
          'routes': [
            {
              'distance': 1500,
              'duration': 180,
              'geometry': {
                'coordinates': [
                  [106.0, 10.0],
                  [106.1, 10.1]
                ]
              },
              'legs': [
                {'steps': <Object>[]}
              ]
            }
          ]
        }),
        200);

    Future<(RouteResult?, List<Uri>)> request(
        http.Response Function(Uri url) respond) async {
      final urls = <Uri>[];
      final service = RoutingService(client: MockClient((request) async {
        urls.add(request.url);
        return respond(request.url);
      }));
      addTearDown(service.dispose);
      final result = await service.route(
          profile: RouteProfile.motorbike,
          origin: const LatLng(10, 106),
          destination: const LatLng(10.1, 106.1));
      return (result, urls);
    }

    test('Motorbike uses the FOSSGIS car profile without a key', () async {
      final (result, urls) = await request((_) => routeFound());
      expect(result?.polyline, hasLength(2));
      expect(result?.distanceMeters, 1500);
      expect(urls, hasLength(1));
      expect(urls.single.host, 'routing.openstreetmap.de');
      expect(urls.single.path, startsWith('/routed-car/route/v1/car/'));
    });

    test('Falls back to the OSRM demo server when FOSSGIS fails', () async {
      final (result, urls) = await request((url) =>
          url.host == 'routing.openstreetmap.de'
              ? http.Response('unavailable', 503)
              : routeFound());
      expect(result?.polyline, hasLength(2));
      expect(urls.map((url) => url.host),
          ['routing.openstreetmap.de', 'router.project-osrm.org']);
      expect(urls.last.path, startsWith('/route/v1/car/'));
    });

    test('Returns null when both servers fail', () async {
      final (result, urls) =
          await request((_) => http.Response('unavailable', 503));
      expect(result, isNull);
      expect(urls, hasLength(2));
    });
  });
}
