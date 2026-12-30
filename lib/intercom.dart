import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'voice_gate.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import 'group_radio.dart';
import 'nearby_radio.dart';

class Intercom extends StatefulWidget {
  const Intercom({super.key});
  @override
  State<Intercom> createState() => _IntercomState();
}

class _IntercomState extends State<Intercom> with WidgetsBindingObserver {
  final code = TextEditingController();
  final mic = AudioRecorder();
  final music = AudioPlayer();
  GroupRadio? room;
  int listeners = 0;
  bool busy = false,
      talking = false,
      pending = false,
      hear = false,
      loading = false,
      wantsMusic = false;
  String message = '', song = '';
  Timer? silence;
  static const bridge = MethodChannel('tour/radio');
  bool lockedMode = false, enabling = false, retrying = false;
  int attempt = 0;
  String? selected;
  bool useNearby = Platform.isAndroid || Platform.isIOS,
      isHost = false,
      asking = false,
      strongWind = true;
  Timer? retry;
  Timer? noPeers;
  StreamSubscription<Uint8List>? liveMic;

  Future<void> platformEvent(MethodCall call) async {
    if (!mounted) return;
    if (call.method == 'ended') {
      wantsMusic = false;
      music.pause();
      setState(() {
        leave();
        message = 'Bộ đàm đã dừng. Kiểm tra tai nghe nếu bạn muốn kết nối lại.';
      });
    } else if (call.method == 'network' && lockedMode && !useNearby) {
      reconnect(const Duration(milliseconds: 1200));
    }
  }

  Future<void> enableLockedMode() async {
    if (room == null || enabling || pending || talking || loading) return;
    setState(() {
      enabling = true;
      message = '';
    });
    final session = selected;
    try {
      await bridge.invokeMethod('enable');
      if (!mounted || selected != session || session == null) {
        await bridge.invokeMethod('disable');
        return;
      }
      var gate = VoiceGate(strong: strongWind);
      var resetGate = false;
      if (Platform.isIOS) await mic.ios?.manageAudioSession(false);
      final stream = await mic.startStream(const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
          echoCancel: true,
          noiseSuppress: true,
          androidConfig: AndroidRecordConfig(
              manageBluetooth: false,
              audioSource: AndroidAudioSource.voiceCommunication)));
      if (!mounted || selected != session) {
        await mic.stop();
        await bridge.invokeMethod('disable');
        return;
      }
      lockedMode = true;
      liveMic = stream.listen((frame) {
        if (!mounted || !lockedMode || room == null || listeners == 0 || hear) {
          resetGate = true;
          return;
        }
        if (resetGate) {
          gate = VoiceGate(strong: strongWind);
          resetGate = false;
        }
        final active = gate.accept(frame);
        if (active != talking) {
          setState(() => talking = active);
          if (!active) room?.release();
          audioPriority();
        }
        if (active) room?.transmit(gate.filtered);
      }, onError: (Object e) => micLost(), onDone: micLost);
      music.setVolume(musicGain(occupied));
    } catch (e) {
      if (mounted) {
        disableLockedMode();
        message = e is PlatformException
            ? (e.message ?? 'Kiểm tra quyền mic và tai nghe')
            : 'Không mở được mic tai nghe';
      }
    } finally {
      if (mounted) setState(() => enabling = false);
    }
  }

  void micLost() {
    if (mounted && lockedMode) {
      setState(() {
        leave();
        message = 'Mic đã ngắt. Mở lại bộ đàm khi tai nghe sẵn sàng.';
      });
    }
  }

  void disableLockedMode() {
    if (!lockedMode && !enabling) return;
    lockedMode = false;
    liveMic?.cancel();
    liveMic = null;
    talking = false;
    room?.release();
    mic.stop().then((_) async {
      if (Platform.isIOS) await mic.ios?.manageAudioSession(true);
    }).catchError((Object e) {});
    bridge.invokeMethod('disable').catchError((Object e) => null);
    audioPriority();
  }

  void reconnect(Duration delay) {
    if (!mounted || selected == null) return;
    retry?.cancel();
    noPeers?.cancel();
    room?.close();
    room = null;
    silence?.cancel();
    hear = false;
    if (lockedMode) {
      talking = false;
      audioPriority();
    } else {
      stop();
    }
    setState(() {
      busy = false;
      listeners = 0;
      retrying = true;
      message = useNearby
          ? 'Đang tự tìm lại máy gần. Kiểm tra Bluetooth và Wi-Fi.'
          : 'Đang tìm lại đoàn qua Wi-Fi…';
    });
    retry = Timer(delay, () {
      if (mounted && selected != null) connectGroup(selected!);
    });
  }

  void watchPeers() {
    noPeers?.cancel();
    noPeers = Timer(const Duration(seconds: 15), () {
      if (mounted && listeners == 0 && selected != null)
        reconnect(reconnectDelay(attempt++));
    });
  }

  bool get occupied => talking || hear;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (Platform.isAndroid || Platform.isIOS)
      bridge.setMethodCallHandler(platformEvent);
  }

  void audioPriority() {
    if (!mounted || song.isEmpty) return;
    music.setVolume(musicGain(occupied)).catchError(audioError);
    if (!wantsMusic) {
      music.pause().catchError(audioError);
    } else if (!music.playing) {
      music.play().catchError(audioError);
    }
  }

  void audioError(Object e) {
    if (mounted)
      setState(() {
        message = 'Không phát được âm thanh';
        wantsMusic = false;
      });
  }

  Future<void> chooseMusic() async {
    setState(() => loading = true);
    try {
      final files = await FilePicker.pickFiles(type: FileType.audio);
      if (!mounted || files.isEmpty) return;
      final tracks = files.where((f) => f.path != null).toList();
      if (tracks.isEmpty) throw StateError('file');
      wantsMusic = false;
      await music.pause();
      if (!mounted) return;
      await music.setAudioSources(
          [for (final f in tracks) AudioSource.file(f.path!, tag: f.name)]);
      if (!mounted) return;
      song = tracks.first.name;
      wantsMusic = true;
      audioPriority();
    } catch (e) {
      audioError(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void listen(Uint8List samples) {
    if (!mounted || talking || enabling) return;
    if (!hear) {
      setState(() => hear = true);
      audioPriority();
    }
    silence?.cancel();
    silence = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      setState(() => hear = false);
      audioPriority();
    });
    if (lockedMode) {
      bridge.invokeMethod('audio', samples).catchError((Object e) {
        if (mounted) setState(() => message = 'Lỗi âm thanh Bluetooth');
      });
      return;
    }
    FlutterPcmSound.feed(PcmArrayInt16(bytes: ByteData.sublistView(samples)))
        .catchError((Object e) {
      if (mounted) setState(() => message = 'Lỗi phát bộ đàm');
    });
  }

  void leave() {
    retry?.cancel();
    noPeers?.cancel();
    selected = null;
    retrying = false;
    attempt = 0;
    disableLockedMode();
    room?.close();
    room = null;
    listeners = 0;
    stop();
    silence?.cancel();
    hear = false;
    busy = false;
    audioPriority();
  }

  Future<void> join({bool create = false}) async {
    if (asking || selected != null) return;
    final value = code.text.trim().toUpperCase();
    if (value.length != 10 ||
        value.split('').any((c) => !GroupRadio.alphabet.contains(c))) {
      setState(() => message = 'Nhập đủ 10 ký tự mã đoàn');
      return;
    }
    if (useNearby) {
      setState(() {
        asking = true;
        message = '';
      });
      var granted = false;
      try {
        granted = await NearbyRadio.permissions();
        if (granted &&
            Platform.isIOS &&
            await Geolocator.checkPermission() == LocationPermission.denied) {
          await Geolocator.requestPermission();
        }
      } catch (_) {
        granted = false;
      }
      if (!mounted) return;
      setState(() => asking = false);
      if (!granted) {
        setState(() =>
            message = 'Cấp quyền Thiết bị ở gần và vị trí nếu máy yêu cầu.');
        return;
      }
    }
    if (!mounted || selected != null) return;
    isHost = create;
    setState(() {
      busy = true;
      message = '';
      code.text = value;
    });
    selected = value;
    try {
      await FlutterPcmSound.setup(sampleRate: 16000, channelCount: 1);
      if (mounted && selected == value) await connectGroup(value);
    } catch (e) {
      if (mounted && selected == value)
        setState(() {
          leave();
          message = 'Kiểm tra thiết bị âm thanh.';
        });
    }
  }

  Future<void> connectGroup(String value) async {
    late final GroupRadio group;
    group = GroupRadio((n, owner) {
      if (!mounted || room != group) return;
      if (n == 0) {
        if (lockedMode) {
          talking = false;
          audioPriority();
        } else {
          stop();
        }
        if (listeners > 0 && !useNearby) watchPeers();
      } else {
        noPeers?.cancel();
        attempt = 0;
        if (retrying) message = '';
        retrying = false;
      }
      setState(() => listeners = n);
    }, (samples) {
      if (room == group) listen(samples);
    }, () {
      if (mounted && room == group) reconnect(reconnectDelay(attempt++));
    });
    room = group;
    try {
      await group
          .start(value, useNearby: useNearby, host: isHost)
          .timeout(const Duration(seconds: 15));
      if (mounted && room == group && listeners == 0 && !useNearby)
        watchPeers();
    } catch (e) {
      if (mounted && room == group) reconnect(reconnectDelay(attempt++));
    } finally {
      if (mounted && room == group) setState(() => busy = false);
    }
  }

  Future<void> speak() async {
    if (listeners == 0 || pending || talking || hear) return;
    final group = room;
    setState(() {
      pending = true;
      talking = true;
      message = '';
    });
    try {
      audioPriority();
      if (!await mic.hasPermission()) throw StateError('mic');
      if (!talking || room != group) return;
      final stream = await mic.startStream(const RecordConfig(
          encoder: AudioEncoder.pcm16bits, sampleRate: 16000, numChannels: 1));
      if (!talking || room != group) {
        await mic.stop();
        return;
      }
      stream.listen(
          (bytes) {
            if (talking && group == room) group?.transmit(bytes);
          },
          onError: (Object e) => stop(),
          onDone: () {
            if (group == room) stop();
          });
    } catch (e) {
      talking = false;
      message = 'Kiểm tra quyền mic và giữ lại để nói';
    } finally {
      if (mounted) {
        setState(() => pending = false);
        audioPriority();
      }
    }
  }

  void stop() {
    if (!talking) return;
    talking = false;
    room?.release();
    if (!pending) {
      pending = true;
      mic.stop().catchError((Object e) => null).whenComplete(() {
        if (mounted) {
          setState(() => pending = false);
          audioPriority();
        }
      });
    }
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (lockedMode || enabling || asking) return;
    if (state != AppLifecycleState.resumed) {
      wantsMusic = false;
      stop();
      music.pause();
      if (state == AppLifecycleState.paused && mounted && !loading)
        setState(leave);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (Platform.isAndroid || Platform.isIOS) bridge.setMethodCallHandler(null);
    noPeers?.cancel();
    retry?.cancel();
    selected = null;
    wantsMusic = false;
    disableLockedMode();
    talking = false;
    silence?.cancel();
    room?.close();
    mic.dispose();
    FlutterPcmSound.release();
    music.dispose();
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Bộ đàm đoàn')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        const Text(
            'Cho người ngồi sau hoặc khi đã đỗ xe. Mỗi lần một người nói.'),
        const SizedBox(height: 16),
        if (selected == null) ...[
          if (Platform.isAndroid || Platform.isIOS)
            SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                      value: true,
                      label: Text('Máy gần'),
                      icon: Icon(Icons.bluetooth_searching)),
                  ButtonSegment(
                      value: false,
                      label: Text('Wi-Fi chung'),
                      icon: Icon(Icons.wifi)),
                ],
                selected: {
                  useNearby
                },
                onSelectionChanged: asking
                    ? null
                    : (v) => setState(() {
                          useNearby = v.first;
                          message = '';
                        })),
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(useNearby
                  ? 'Bật Bluetooth và Wi-Fi trên cả hai hệ. Android cần Google Play services. Khi thử iPhone cùng Android, ưu tiên Android tạo phòng. Nhập cùng mã đoàn để tự tìm nhau.'
                  : 'Kết nối chung Wi-Fi hoặc điểm phát nội bộ. Mỗi máy dùng cùng mã đoàn.')),
          FilledButton.icon(
              onPressed: asking
                  ? null
                  : () {
                      code.text = GroupRadio.newCode();
                      join(create: true);
                    },
              icon: const Icon(Icons.groups),
              label: const Text('Tạo phòng cho đoàn')),
          const SizedBox(height: 18),
          TextField(
              controller: code,
              enabled: !asking,
              textCapitalization: TextCapitalization.characters,
              maxLength: 10,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                  labelText: 'Mã đoàn', border: OutlineInputBorder())),
          OutlinedButton(
              onPressed: asking ? null : () => join(),
              child: const Text('Tự tìm và kết nối')),
        ] else ...[
          Text(useNearby
              ? (isHost
                  ? 'Máy gần • Bạn đang kết nối cả đoàn'
                  : 'Máy gần • Tự tìm máy tạo phòng')
              : 'Wi-Fi chung'),
          SelectableText(code.text,
              style: Theme.of(context).textTheme.headlineMedium),
          Text(busy
              ? 'Đang mở phòng…'
              : listeners == 0
                  ? (useNearby
                      ? (isHost
                          ? 'Đang phát tín hiệu • Chờ máy khác vào phòng'
                          : 'Đang tìm máy tạo phòng ở gần…')
                      : 'Đang tìm thành viên cùng mã…')
                  : '${listeners + 1} máy trong đoàn • $listeners máy khác'),
          TextButton(
              onPressed: () => setState(leave), child: const Text('Rời phòng')),
          if (Platform.isAndroid || Platform.isIOS)
            SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Lọc gió mạnh'),
                subtitle: const Text(
                    'Giảm tiếng trầm và bỏ qua tiếng động ngắn khi mic tự bật. Chọn trước khi bật chế độ khóa máy.'),
                value: strongWind,
                onChanged: lockedMode || enabling
                    ? null
                    : (enabled) => setState(() => strongWind = enabled)),
          if (Platform.isAndroid || Platform.isIOS)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Bộ đàm khi khóa màn hình'),
              subtitle: Text(lockedMode
                  ? (talking
                      ? 'Đang phát giọng qua Bluetooth'
                      : hear
                          ? 'Đang nghe đoàn'
                          : 'Tai nghe Bluetooth • Mic đang nghe')
                  : 'Bật khi đã kết nối tai nghe có mic. Mic tự phát khi vượt ngưỡng. Tiếng ồn lớn vẫn có thể lọt vào phòng.'),
              value: lockedMode,
              onChanged: busy ||
                      pending ||
                      enabling ||
                      talking && !lockedMode ||
                      room == null
                  ? null
                  : (v) {
                      if (v) {
                        enableLockedMode();
                      } else {
                        setState(disableLockedMode);
                      }
                    },
            ),
          if (listeners > 0 && !lockedMode && !enabling)
            Listener(
                onPointerDown: (_) => speak(),
                onPointerUp: (_) => stop(),
                onPointerCancel: (_) => stop(),
                child: Container(
                    height: 144,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color:
                            talking ? Colors.deepOrange : Colors.teal.shade800,
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(
                        talking
                            ? 'Thả để dừng'
                            : hear
                                ? 'Đang nghe đoàn'
                                : 'Giữ để nói',
                        style: const TextStyle(
                            fontSize: 23, color: Colors.white)))),
        ],
        if (message.isNotEmpty)
          Text(message,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        const Divider(height: 32),
        ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.library_music),
            title: const Text('Nhạc trên máy'),
            subtitle: Text(loading ? 'Đang mở…' : 'Chọn một hoặc nhiều bài'),
            onTap: loading || occupied || enabling ? null : chooseMusic),
        if (song.isNotEmpty)
          StreamBuilder<int?>(
              stream: music.currentIndexStream,
              builder: (context, index) {
                final i = index.data ?? 0;
                return Column(children: [
                  Text(
                      i < music.sequence.length
                          ? music.sequence[i].tag.toString()
                          : song,
                      maxLines: 2),
                  if (occupied && wantsMusic)
                    const Text('Đã giảm nhạc còn 18%'),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    IconButton(
                        icon: const Icon(Icons.skip_previous),
                        onPressed: i > 0
                            ? () =>
                                music.seekToPrevious().catchError(audioError)
                            : null),
                    StreamBuilder<PlayerState>(
                        stream: music.playerStateStream,
                        builder: (context, snapshot) {
                          final done = snapshot.data?.processingState ==
                              ProcessingState.completed;
                          return IconButton.filled(
                              icon: Icon(done
                                  ? Icons.replay
                                  : wantsMusic
                                      ? Icons.pause
                                      : Icons.play_arrow),
                              onPressed: () async {
                                if (done)
                                  await music.seek(Duration.zero, index: 0);
                                if (!mounted) return;
                                setState(
                                    () => wantsMusic = done || !wantsMusic);
                                audioPriority();
                              });
                        }),
                    IconButton(
                        icon: const Icon(Icons.skip_next),
                        onPressed: i + 1 < music.sequence.length
                            ? () => music.seekToNext().catchError(audioError)
                            : null),
                  ]),
                ]);
              }),
      ]));
}
