import 'dart:math' as math;
import 'dart:typed_data';

/// 16 kHz, signed little-endian PCM, mono. Frames are evaluated every 10 ms.
class VoiceGate {
  VoiceGate({this.strong = true});
  final bool strong;
  final Stopwatch clock = Stopwatch()..start();
  int _until = 0;
  bool get active => clock.elapsedMilliseconds < _until;
  Uint8List filtered = Uint8List(0);
  final _before = BytesBuilder(copy: true);
  double _last = 0, _first = 0, _second = 0, _speech = 0, _floor = 180;
  double _total = 0, _voice = 0, _mid = 0;
  int _n = 0, _consecutive = 0, _changes = 0;
  bool _positive = false;

  bool accept(Uint8List pcm) {
    final count = pcm.length ~/ 2;
    filtered = Uint8List(0);
    if (count == 0) return false;
    final input = ByteData.sublistView(pcm);
    final output = Uint8List(count * 2);
    final dest = ByteData.sublistView(output);
    final highPass = strong ? 0.902 : 0.94;
    var opened = active;
    for (int i = 0; i < count; i++) {
      final x = input.getInt16(i * 2, Endian.little).toDouble();
      final y = highPass * (_first + x - _last);
      _last = x;
      _second = highPass * (_second + y - _first);
      _first = y;
      _speech += 0.69 * (_second - _speech);
      _total += x * x;
      _voice += _second * _second;
      _mid += _speech * _speech;
      if ((_second > 0) != _positive) _changes++;
      _positive = _second > 0;
      dest.setInt16(i * 2, _second.round().clamp(-32768, 32767), Endian.little);
      if (++_n == 160) {
        final rms = math.sqrt(_mid / 160);
        final candidate =
            rms > math.max(strong ? 650 : 430, _floor * (strong ? 2.7 : 2.0)) &&
                _voice > _total * (strong ? 0.052 : 0.018) &&
                _mid > _voice * 0.29 &&
                _changes >= 3 &&
                _changes < 91;
        if (!candidate && !active) {
          _floor = 0.97 * _floor + 0.03 * rms.clamp(100, 1600);
        }
        _consecutive = candidate ? _consecutive + 1 : 0;
        if (_consecutive >= (strong ? 5 : 3)) {
          _until = clock.elapsedMilliseconds + 420;
          opened = true;
        }
        _total = 0;
        _voice = 0;
        _mid = 0;
        _n = 0;
        _changes = 0;
      }
    }
    if (opened) {
      _before.add(output);
      filtered = _before.takeBytes();
      return true;
    }
    // Keep up to 90 ms so the first syllable is available after confirmation.
    _before.add(output);
    if (_before.length > 2880) {
      final all = _before.takeBytes();
      _before.add(Uint8List.sublistView(all, all.length - 2880));
    }
    return false;
  }
}

double musicGain(bool voiceActive) => voiceActive ? 0.18 : 1.0;
Duration reconnectDelay(int attempt) =>
    Duration(seconds: 1 << attempt.clamp(0, 4));
