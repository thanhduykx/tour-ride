import 'dart:async';
import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';
import 'group_radio.dart';

class NearbyRadio {
  static const channel = MethodChannel('tour/nearby');
  static NearbyRadio? running;
  final GroupRadio group;
  final bool host;
  final endpoints = <String>{};
  final sources = <String, String>{};
  final seen = <String, int>{};
  final nonces = <String>{};
  Timer? timer;
  int? disconnectAt;
  bool closed = false;

  NearbyRadio(this.group, this.host);

  static Future<bool> permissions() async =>
      await channel.invokeMethod<bool>('permissions') ?? false;

  static Future<String> labelFor(String code) async {
    final hash = await Sha256().hash('TourNear-v1-$code'.codeUnits);
    return 'Tour-${hash.bytes.take(8).map((v) => v.toRadixString(16).padLeft(2, '0')).join()}';
  }

  Future<void> start(String code) async {
    final label = await labelFor(code);
    if (closed) return;
    running?.close();
    running = this;
    channel.setMethodCallHandler(event);
    await channel.invokeMethod('start', {'label': label, 'host': host});
    if (closed) return;
    timer = Timer.periodic(const Duration(milliseconds: 250), (tick) {
      if (tick.tick % 4 == 0) heartbeat();
      refresh();
    });
  }

  void refresh() {
    if (closed) return;
    final speaker = group.turns.owner;
    if (group.count != seen.length || group.current != speaker) {
      group.count = seen.length;
      group.current = speaker;
      group.changed(group.count, speaker);
    }
  }

  void heartbeat() {
    final now = group.clock.elapsedMilliseconds;
    seen.removeWhere((id, time) => now - time > 5000);
    sources.removeWhere((_, id) => !seen.containsKey(id));
    if (!host && seen.isEmpty && endpoints.isNotEmpty) {
      disconnectAt ??= now + 9000;
      if (now >= disconnectAt!) {
        group.fail();
        return;
      }
    } else {
      disconnectAt = null;
    }
    if (endpoints.isNotEmpty) send([1]);
    refresh();
  }

  Future<void> event(MethodCall call) async {
    if (closed) return;
    switch (call.method) {
      case 'lost':
        group.fail();
        break;
      case 'up':
        disconnectAt = null;
        endpoints.add(call.arguments as String);
        heartbeat();
        break;
      case 'down':
        final endpoint = call.arguments as String;
        endpoints.remove(endpoint);
        if (host) {
          seen.remove(sources.remove(endpoint));
        } else {
          seen.clear();
        }
        refresh();
        break;
      case 'frame':
        final source = call.arguments['from'] as String;
        if (endpoints.contains(source))
          await receive(source, call.arguments['bytes'] as Uint8List);
        break;
    }
  }

  Future<void> broadcast(Uint8List bytes, {String? except}) async {
    if (closed || endpoints.isEmpty) return;
    try {
      await channel.invokeMethod('frame', {'bytes': bytes, 'except': except});
    } on PlatformException {
      if (!closed) group.fail();
    }
  }

  Future<void> send(List<int> data) async {
    if (closed || endpoints.isEmpty) return;
    final frame = await group.codec.encode([...group.id.codeUnits, ...data]);
    await broadcast(frame);
  }

  Future<void> receive(String from, Uint8List frame) async {
    if (closed || frame.length < 39 || frame.length > 988) return;
    final nonce = String.fromCharCodes(frame.take(12));
    if (nonces.contains(nonce)) return;
    final payload = await group.codec.decode(frame);
    if (closed ||
        payload == null ||
        payload.length < 11 ||
        !endpoints.contains(from) ||
        !nonces.add(nonce)) return;
    if (nonces.length > 512) nonces.remove(nonces.first);
    final id = String.fromCharCodes(payload.take(10));
    if (id == group.id || !RegExp(r'^[A-Z2-9]{10}$').hasMatch(id)) return;
    final body = payload.sublist(10);
    if (body.length == 1 && body.first == 1) {
      if (!seen.containsKey(id) && seen.length >= 11) return;
      if (host) {
        if (sources.containsValue(id) && sources[from] != id) return;
        if (sources[from] != null && sources[from] != id) return;
        sources[from] = id;
      }
      final fresh = !seen.containsKey(id);
      seen[id] = group.clock.elapsedMilliseconds;
      if (fresh) send([1]);
    } else {
      if (!seen.containsKey(id) || (host && sources[from] != id)) return;
      if (body.length == 1 && body.first == 2) {
        group.turns.end(id);
      } else if (body.isNotEmpty &&
          body.length.isEven &&
          body.length <= 948 &&
          group.turns.accept(id)) {
        group.play(Uint8List.fromList(body));
      } else {
        return;
      }
    }
    if (host && endpoints.length > 1) broadcast(frame, except: from);
    refresh();
  }

  void close() {
    if (closed) return;
    closed = true;
    timer?.cancel();
    if (running == this) {
      running = null;
      channel.setMethodCallHandler(null);
      channel.invokeMethod('stop').catchError((Object _) => null);
    }
    endpoints.clear();
    seen.clear();
    sources.clear();
  }
}
