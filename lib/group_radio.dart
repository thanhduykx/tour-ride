import 'dart:collection';
import 'nearby_radio.dart';
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:nsd/nsd.dart' as nsd;

class RoomCodec {
  final cipher = AesGcm.with256bits();
  final SecretKey key;
  RoomCodec(this.key);
  static Future<RoomCodec> create(String code) async {
    final hash = await Sha256().hash('TourLAN-v1-$code'.codeUnits);
    return RoomCodec(SecretKey(hash.bytes));
  }

  Future<Uint8List> encode(List<int> payload) async {
    final box = await cipher.encrypt(payload, secretKey: key);
    return box.concatenation();
  }

  Future<List<int>?> decode(Uint8List bytes) async {
    if (bytes.length < 29 || bytes.length > 988) return null;
    try {
      return await cipher.decrypt(
          SecretBox.fromConcatenation(bytes, nonceLength: 12, macLength: 16),
          secretKey: key);
    } on SecretBoxAuthenticationError {
      return null;
    }
  }
}

class TalkTurn {
  final Stopwatch clock = Stopwatch()..start();
  String? _owner;
  int until = 0;
  String? get owner => clock.elapsedMilliseconds < until ? _owner : null;
  bool accept(String id) {
    if (owner != null && owner != id) return false;
    _owner = id;
    until = clock.elapsedMilliseconds + 450;
    return true;
  }

  void end(String id) {
    if (_owner == id) until = 0;
  }
}

class GroupRadio {
  static const type = '_tourvoice._udp';
  static const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static String newCode() {
    final rng = Random.secure();
    return List.generate(10, (_) => alphabet[rng.nextInt(alphabet.length)])
        .join();
  }

  final void Function(int, String?) changed;
  final void Function(Uint8List) play;
  final void Function() failed;
  GroupRadio(this.changed, this.play, this.failed);
  final turns = TalkTurn();
  final clock = Stopwatch()..start();
  final peers = <String, ({InternetAddress address, int port, int seen})>{};
  final candidates = <String, ({InternetAddress address, int port})>{};
  final recent = <String>{};
  final id = newCode();
  late RoomCodec codec;
  RawDatagramSocket? socket;
  nsd.Registration? registration;
  nsd.Discovery? discovery;
  Timer? timer;
  bool closed = false;
  String? current;
  int count = 0;

  NearbyRadio? nearby;

  Future<void> start(String code,
      {bool useNearby = false, bool host = false}) async {
    codec = await RoomCodec.create(code);
    if (closed) return;
    if (useNearby) {
      final link = NearbyRadio(this, host);
      nearby = link;
      await link.start(code);
      return;
    }
    final s = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    if (closed) {
      s.close();
      return;
    }
    attach(s);
    final reg = await nsd
        .register(nsd.Service(name: 'Tour-$id', type: type, port: s.port));
    if (closed) {
      await nsd.unregister(reg);
      return;
    }
    registration = reg;
    final scan =
        await nsd.startDiscovery(type, ipLookupType: nsd.IpLookupType.v4);
    if (closed) {
      await nsd.stopDiscovery(scan);
      return;
    }
    discovery = scan;
    scan.addListener(discover);
    discover();
    timer = Timer.periodic(const Duration(milliseconds: 250), (tick) {
      if (tick.tick % 4 == 0) heartbeat();
      refresh();
    });
    heartbeat();
  }

  final outgoing =
      Queue<({Uint8List bytes, InternetAddress address, int port})>();

  void attach(RawDatagramSocket s) {
    socket = s;
    s.writeEventsEnabled = false;
    s.listen((event) {
      if (closed) return;
      if (event == RawSocketEvent.write) {
        flush();
      } else if (event == RawSocketEvent.read) {
        final packet = s.receive();
        if (packet != null) receive(packet).catchError((Object e) => fail());
      }
    }, onError: (Object e) => fail());
  }

  void flush() {
    final s = socket;
    if (closed || s == null) return;
    try {
      while (outgoing.isNotEmpty) {
        final item = outgoing.first;
        if (s.send(item.bytes, item.address, item.port) == 0) {
          s.writeEventsEnabled = true;
          return;
        }
        outgoing.removeFirst();
      }
      s.writeEventsEnabled = false;
    } on SocketException {
      fail();
    }
  }

  void discover() {
    candidates.clear();
    for (final service in discovery?.services ?? <nsd.Service>[]) {
      final name = service.name ?? '';
      if (!name.startsWith('Tour-') ||
          name.startsWith('Tour-$id') ||
          candidates.length >= 48) continue;
      final port = service.port;
      if (port == null || port < 1 || port > 65535) continue;
      for (final a in service.addresses ?? <InternetAddress>[]) {
        if (a.type == InternetAddressType.IPv4 &&
            !a.isLoopback &&
            !a.isMulticast &&
            a.address != '0.0.0.0') {
          candidates['${a.address}:$port'] = (address: a, port: port);
        }
      }
    }
    heartbeat();
  }

  void heartbeat() {
    final now = clock.elapsedMilliseconds;
    peers.removeWhere((key, p) => now - p.seen > 5000);
    final targets = {
      ...candidates,
      for (final e in peers.entries)
        e.key: (address: e.value.address, port: e.value.port)
    };
    send([1, ...id.codeUnits], targets.values);
  }

  void refresh() {
    if (closed) return;
    final owner = turns.owner;
    if (peers.length != count || current != owner) {
      count = peers.length;
      current = owner;
      changed(count, current);
    }
  }

  void send(List<int> data,
      Iterable<({InternetAddress address, int port})> targets) async {
    if (closed) return;
    final list = targets.toList();
    if (list.isEmpty) return;
    try {
      final bytes = await codec.encode(data);
      if (closed) return;
      for (final p in list) {
        if (outgoing.length >= 96) outgoing.removeFirst();
        outgoing.add((bytes: bytes, address: p.address, port: p.port));
      }
      flush();
    } catch (e) {
      fail();
    }
  }

  Iterable<({InternetAddress address, int port})> get connected =>
      peers.values.map((p) => (address: p.address, port: p.port));

  void transmit(Uint8List samples) {
    if ((nearby == null ? peers.isEmpty : count == 0) || !turns.accept(id))
      return;
    final size = nearby == null ? 960 : 940;
    for (int i = 0; i < samples.length - 1; i += size) {
      final end = min(i + size, samples.length - samples.length % 2);
      final frame = Uint8List.sublistView(samples, i, end);
      if (nearby != null) {
        nearby!.send(frame);
      } else {
        send(frame, connected);
      }
    }
  }

  void release() {
    turns.end(id);
    if (nearby != null) {
      nearby!.send([2]);
    } else {
      send([2], connected);
    }
  }

  Future<void> receive(Datagram packet) async {
    final tag = '${packet.address.address}:${packet.port}';
    if (packet.data.length > 988 || packet.data.length < 29) return;
    final nonce = String.fromCharCodes(packet.data.take(12));
    if (recent.contains(nonce)) return;
    final data = await codec.decode(packet.data);
    if (closed || data == null || !recent.add(nonce)) return;
    if (recent.length > 512) recent.remove(recent.first);
    if (data.length == 11 && data.first == 1) {
      final remote = String.fromCharCodes(data.skip(1));
      if (remote == id || !RegExp(r'^[A-Z2-9]{10}$').hasMatch(remote)) return;
      if (!peers.containsKey(tag) && peers.length >= 11) return;
      final fresh = !peers.containsKey(tag);
      peers[tag] = (
        address: packet.address,
        port: packet.port,
        seen: clock.elapsedMilliseconds
      );
      if (fresh)
        send([1, ...id.codeUnits],
            [(address: packet.address, port: packet.port)]);
      refresh();
      return;
    }
    if (!peers.containsKey(tag)) return;
    if (data.length == 1 && data.first == 2) {
      turns.end(tag);
      refresh();
      return;
    }
    if (data.isNotEmpty && data.length.isEven && turns.accept(tag)) {
      play(Uint8List.fromList(data));
      refresh();
    }
  }

  void fail() {
    if (!closed) {
      close();
      failed();
    }
  }

  void close() {
    if (closed) return;
    closed = true;
    nearby?.close();
    timer?.cancel();
    outgoing.clear();
    socket?.close();
    discovery?.removeListener(discover);
    if (discovery != null)
      nsd.stopDiscovery(discovery!).catchError((Object _) {});
    if (registration != null)
      nsd.unregister(registration!).catchError((Object _) {});
    peers.clear();
    candidates.clear();
  }
}
