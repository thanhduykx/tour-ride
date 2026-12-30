import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../../core/api_config.dart';
import '../../services/geocoding_service.dart';
import '../../services/routing_service.dart';
import '../../services/speed_camera_service.dart';

/// Chế độ chỉ đường: theo dõi GPS, tự chuyển bước chỉ dẫn (turn-by-turn),
/// đọc lệnh bằng giọng nói, cảnh báo camera tốc độ phía trước.
class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key, required this.route, required this.cameras});

  final RouteResult route;
  final List<SpeedCamera> cameras;

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  static const double _stepArrivalM = 25;   // qua điểm rẽ là chuyển bước
  static const double _preAnnounceM = 150;  // đọc trước lệnh rẽ 150 m
  static const double _cameraAlertM = 300;  // cảnh báo camera 300 m

  bool _voiceEnabled=false;
  final FlutterTts _tts = FlutterTts();
  StreamSubscription<Position>? _posSub;

  ml.MapLibreMapController? _map;


  int _currentStep = 0;
  int _polyIndex = 0;                 // con trỏ tiến dần trên polyline
  double _distToNextStepM = 0;
  bool _announcedNext = false;
  SpeedCamera? _nearCamera;
  Position? _lastPosition;
  String? _ttsError;

  @override
  void initState() {
    super.initState();
    _initTts();
    _startTracking();
  }

  @override
  void dispose() {
    _posSub?.cancel();
    _tts.stop();
    _tts.setLanguage('vi-VN').ignore();
    super.dispose();
  }

  Future<void> _initTts() async {
    await _tts.setLanguage('vi-VN');
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(1.0);
  }

  Future<void> _speak(String text) async {
    try {
      if (_voiceEnabled) await _tts.speak(text);
    } catch (_) {
      _ttsError = 'Thiết bị không hỗ trợ giọng đọc tiếng Việt';
    }
  }

  void _startTracking() {
    _posSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 5,
      ),
    ).listen(_onPosition, onError: (_) {});
  }

  void _onPosition(Position pos) {
    if (!mounted) return;
    setState(() {
      _lastPosition = pos;
      _advancePolyIndex(pos);
      _updateStepProgress(pos);
      _updateNearCamera(pos);
    });

    // Camera view bám theo xe.
    _map?.animateCamera(
      ml.CameraUpdate.newCameraPosition(
        ml.CameraPosition(
          target: ml.LatLng(pos.latitude, pos.longitude),
          zoom: 17,
          bearing: pos.heading,
          tilt: 45,
        ),
      ),
    );
  }

  /// Tiến con trỏ polyline: luôn tìm từ chỉ số hiện tại trở đi (tránh quay lùi).
  void _advancePolyIndex(Position pos) {
    final poly = widget.route.polyline;
    double best = _distanceM(pos, poly[_polyIndex]);
    var bestIdx = _polyIndex;
    for (var i = _polyIndex; i < poly.length && i <= _polyIndex + 30; i++) {
      final d = _distanceM(pos, poly[i]);
      if (d < best) {
        best = d;
        bestIdx = i;
      }
    }
    _polyIndex = bestIdx;
  }

  void _updateStepProgress(Position pos) {
    final points = widget.route.stepPoints;
    if (_currentStep >= points.length) {
      _distToNextStepM = 0;
      return;
    }
    final target = points[_currentStep];
    _distToNextStepM = _distanceM(pos, target);

    // Qua điểm rẽ -> sang bước kế tiếp.
    if (_distToNextStepM < _stepArrivalM) {
      _currentStep++;
      _announcedNext = false;
      if (_currentStep < widget.route.steps.length) {
        _speak(widget.route.steps[_currentStep]);
      } else {
        _speak('Bạn đã đến đích');
      }
      return;
    }

    // Đọc trước lệnh rẽ 150 m một lần duy nhất.
    if (!_announcedNext && _distToNextStepM < _preAnnounceM && _currentStep < widget.route.steps.length) {
      _announcedNext = true;
      _speak('Cách ${_distToNextStepM.round()} mét, ${widget.route.steps[_currentStep]}');
    }
  }

  void _updateNearCamera(Position pos) {
    SpeedCamera? nearest;
    var bestD = double.infinity;
    for (final cam in widget.cameras) {
      final d = Geolocator.distanceBetween(pos.latitude, pos.longitude, cam.lat, cam.lng);
      if (d < bestD) {
        bestD = d;
        nearest = cam;
      }
    }
    if (nearest != null && bestD < _cameraAlertM && _nearCamera != nearest) {
      _nearCamera = nearest;
      _speak(nearest.maxSpeedKmh != null
          ? 'Chú ý, camera tốc độ giới hạn ${nearest.maxSpeedKmh} kilomet trên giờ phía trước'
          : 'Chú ý, camera tốc độ phía trước');
    } else if (bestD > _cameraAlertM * 1.6) {
      _nearCamera = null;
    }
  }

  double _distanceM(Position pos, LatLng p) =>
      Geolocator.distanceBetween(pos.latitude, pos.longitude, p.lat, p.lng);

  /// Khoảng cách thẳng còn lại tới đích (ước lượng hiển thị).
  double get _remainingKm {
    final pos = _lastPosition;
    if (pos == null) return widget.route.distanceKm;
    var total = _distanceM(pos, widget.route.polyline[_polyIndex]);
    for (var i = _polyIndex; i < widget.route.polyline.length - 1; i++) {
      final a = widget.route.polyline[i];
      final b = widget.route.polyline[i + 1];
      total += Geolocator.distanceBetween(a.lat, a.lng, b.lat, b.lng);
    }
    return total / 1000;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          ml.MapLibreMap(
            styleString: ApiConfig.vietmapStyleUrl,
            initialCameraPosition: const ml.CameraPosition(
              target: ml.LatLng(ApiConfig.defaultLat, ApiConfig.defaultLng),
              zoom: 16,
            ),
            myLocationEnabled: true,
            myLocationTrackingMode: ml.MyLocationTrackingMode.trackingGps,
            onMapCreated: (controller) => _map = controller,
            onStyleLoadedCallback: () => _drawRoute(),
          ),
          Positioned(
            left: 16, right: 16, top: 60,
            child: _InstructionCard(
              steps: widget.route.steps,
              currentStep: _currentStep,
              distToNextM: _distToNextStepM,
            ),
          ),
          if (_nearCamera != null)
            Positioned(
              right: 16, bottom: 130,
              child: _CameraAlertBanner(camera: _nearCamera!),
            ),
          Positioned(
            left: 16, right: 16, bottom: 24,
            child: _RouteSummaryCard(
              remainingKm: _remainingKm,
              totalMinutes: widget.route.durationMinutes,
              cameraCount: widget.cameras.length,
            ),
          ),
          if (_ttsError != null)
            Positioned(
              left: 16, bottom: 90,
              child: Text(_ttsError!, style: const TextStyle(color: Colors.redAccent)),
            ),
          Positioned(
            top: 50, right: 16,
            child: FloatingActionButton(
              heroTag: 'exit_nav',
              mini: true,
              onPressed: () => Navigator.of(context).pop(),
              child: const Icon(Icons.close),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _drawRoute() async {
    final controller = _map;
    if (controller == null) return;
    await controller.addLine(
      ml.LineOptions(
        geometry: widget.route.polyline
            .map((p) => ml.LatLng(p.lat, p.lng))
            .toList(),
        lineColor: '#1E88E5',
        lineWidth: 8.0,
        lineOpacity: 0.9,
      ),
    );
  }
}

class _InstructionCard extends StatelessWidget {
  const _InstructionCard({
    required this.steps,
    required this.currentStep,
    required this.distToNextM,
  });

  final List<String> steps;
  final int currentStep;
  final double distToNextM;

  @override
  Widget build(BuildContext context) {
    final done = currentStep >= steps.length;
    final text = done
        ? 'Bạn đã đến đích'
        : steps[currentStep];
    final dist = done
        ? null
        : distToNextM > 0 ? '${distToNextM.round()} m' : null;

    return Card(
      color: Colors.white,
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.turn_slight_right, size: 40, color: Colors.blue),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (dist != null)
                    Text(dist,
                        style: const TextStyle(
                            fontSize: 26, fontWeight: FontWeight.bold)),
                  Text(text,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CameraAlertBanner extends StatelessWidget {
  const _CameraAlertBanner({required this.camera});

  final SpeedCamera camera;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade700,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.photo_camera, color: Colors.white),
          const SizedBox(width: 8),
          Text(
            camera.maxSpeedKmh != null
                ? 'Camera tốc độ ${camera.maxSpeedKmh} km/h'
                : 'Camera tốc độ phía trước',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class _RouteSummaryCard extends StatelessWidget {
  const _RouteSummaryCard({
    required this.remainingKm,
    required this.totalMinutes,
    required this.cameraCount,
  });

  final double remainingKm;
  final double totalMinutes;
  final int cameraCount;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 6,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _Metric(label: 'Còn lại', value: '${remainingKm.toStringAsFixed(1)} km'),
            _Metric(label: 'Thời gian', value: '${totalMinutes.round()} phút'),
            _Metric(label: 'Camera', value: '$cameraCount điểm'),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
      ],
    );
  }
}
