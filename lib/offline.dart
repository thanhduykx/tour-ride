import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'services/geocoding_service.dart';
import 'services/routing_service.dart';
import 'services/speed_camera_service.dart';
import 'intercom.dart';

class TourHome extends StatelessWidget {
  const TourHome({super.key, required this.map});
  final Widget map;
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Tour')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Text('Chuyến đi của bạn',
            style: Theme.of(context).textTheme.headlineMedium),
        const SizedBox(height: 24),
        for (final item in [
          (
            Icons.mic,
            'Bộ đàm đoàn',
            'Đàm thoại nhóm • Nhạc trên máy',
            () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const Intercom()))
          ),
          (
            Icons.route,
            'Tuyến đã lưu',
            'GPS • Lệnh rẽ • Camera',
            () => openTrip(context)
          ),
          (
            Icons.map,
            'Chuẩn bị tuyến',
            'Tìm điểm đến khi có mạng',
            () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => map))
          ),
        ])
          Card(
              child: ListTile(
                  contentPadding: const EdgeInsets.all(18),
                  leading: Icon(item.$1),
                  title: Text(item.$2),
                  subtitle: Text(item.$3),
                  onTap: item.$4)),
      ]));
}

class Track {
  final List<LatLng> points;
  final List<double> meters = [0];
  Track(this.points) {
    if (points.length < 2) throw const FormatException('Thiếu tuyến');
    for (int i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      meters.add(
          meters.last + Geolocator.distanceBetween(a.lat, a.lng, b.lat, b.lng));
    }
  }
  ({double along, double away}) locate(double lat, double lng) {
    final scale = 111195 * math.cos(lat * math.pi / 180);
    double best = double.infinity, along = 0;
    for (int i = 1; i < points.length; i++) {
      final a = points[i - 1], b = points[i];
      final x = (lng - a.lng) * scale, y = (lat - a.lat) * 111195;
      final u = (b.lng - a.lng) * scale, v = (b.lat - a.lat) * 111195;
      final len = u * u + v * v;
      if (len == 0) continue;
      final t = ((x * u + y * v) / len).clamp(0.0, 1.0);
      final d = (x - u * t) * (x - u * t) + (y - v * t) * (y - v * t);
      if (d < best) {
        best = d;
        along = meters[i - 1] + t * (meters[i] - meters[i - 1]);
      }
    }
    return (along: along, away: math.sqrt(best));
  }
}

Future<File> tripFile() async =>
    File('${(await getApplicationSupportDirectory()).path}/tour.json');

Future<void> saveTrip(
    BuildContext context, RouteResult route, String name) async {
  final messenger = ScaffoldMessenger.of(context);
  final service = SpeedCameraService();
  messenger.showSnackBar(
      const SnackBar(content: Text('Đang tải camera toàn tuyến…')));
  try {
    final track = Track(route.polyline);
    final cameras = await service.fetchRoute(route.polyline);
    final warnings = <double>[];
    for (final c in cameras ?? <SpeedCamera>[]) {
      final hit = track.locate(c.lat, c.lng);
      if (hit.away < 35) warnings.add(hit.along);
    }
    warnings.sort();
    final turns = <List<Object>>[];
    for (int i = 0;
        i < math.min(route.steps.length, route.stepPoints.length);
        i++) {
      final p = route.stepPoints[i];
      turns.add([track.locate(p.lat, p.lng).along, route.steps[i]]);
    }
    final file = await tripFile();
    final staging = File('${file.path}.part');
    await staging.writeAsString(
        jsonEncode({
          'vehicle': 'motorcycle',
          'name': name,
          'date': DateTime.now().toIso8601String().substring(0, 10),
          'path': [
            for (final p in track.points) [p.lat, p.lng]
          ],
          'turns': turns,
          'cameras': cameras == null ? null : warnings
        }),
        flush: true);
    await staging.rename(file.path);
    if (context.mounted) await openTrip(context);
  } catch (e) {
    if (context.mounted)
      messenger.showSnackBar(const SnackBar(
          content:
              Text('Lưu tuyến thất bại. Kiểm tra bộ nhớ và dữ liệu tuyến.')));
  } finally {
    service.dispose();
  }
}

Future<void> openTrip(BuildContext context) async {
  try {
    final json = jsonDecode(await (await tripFile()).readAsString()) as Map;
    if (json['vehicle'] != 'motorcycle') {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Tuyến cũ chưa xác định loại xe. Hãy chuẩn bị lại tuyến xe máy trước khi đi.')));
      }
      return;
    }
    final track = Track([for (final p in json['path']) LatLng(p[0], p[1])]);
    if (context.mounted)
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => OfflineTrip(track, json)));
  } catch (e) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Chưa có tuyến hợp lệ. Tìm điểm đến và lưu trước khi đi.')));
  }
}

int? cameraDistance(Iterable<num> cameras, double progress) {
  double? nearest;
  for (final camera in cameras) {
    final remaining = camera - progress;
    if (remaining > 0 &&
        remaining <= 300 &&
        (nearest == null || remaining < nearest)) {
      nearest = remaining;
    }
  }
  return nearest?.ceil();
}

class OfflineTrip extends StatefulWidget {
  const OfflineTrip(this.track, this.trip, {super.key});
  final Track track;
  final Map trip;
  @override
  State<OfflineTrip> createState() => _OfflineTripState();
}

class _OfflineTripState extends State<OfflineTrip> {
  StreamSubscription<Position>? gps;
  String instruction = 'Đang tìm GPS…', alert = '';
  Position? pos;
  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied)
        permission = await Geolocator.requestPermission();
      if (!mounted) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever)
        throw StateError('gps');
      gps = Geolocator.getPositionStream(
              locationSettings: const LocationSettings(
                  accuracy: LocationAccuracy.bestForNavigation,
                  distanceFilter: 5))
          .listen(update, onError: (Object e) => failed());
    } catch (e) {
      failed();
    }
  }

  void failed() {
    if (mounted)
      setState(() {
        instruction = 'Kiểm tra GPS và quyền vị trí';
        alert = '';
        pos = null;
      });
  }

  void update(Position p) {
    if (!mounted) return;
    final hit = widget.track.locate(p.latitude, p.longitude);
    setState(() {
      pos = p;
      alert = '';
      if (p.accuracy > 35) {
        instruction = 'GPS yếu';
        return;
      }
      if (hit.away > 65) {
        instruction = 'Lệch tuyến ${hit.away.round()} m • Dừng để kiểm tra';
        return;
      }
      instruction =
          'Còn ${(widget.track.meters.last - hit.along).round()} m đến đích';
      for (final turn in widget.trip['turns']) {
        if (turn[0] > hit.along) {
          instruction = '${(turn[0] - hit.along).round()} m • ${turn[1]}';
          break;
        }
      }
      final cameras = (widget.trip['cameras'] as List?)?.whereType<num>();
      final distance = cameraDistance(cameras ?? const <num>[], hit.along);
      if (distance != null) alert = 'Camera gần tuyến • $distance m';
    });
  }

  @override
  void dispose() {
    gps?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(widget.trip['name'])),
      body: SafeArea(
          child: Column(children: [
        Text('Tuyến lưu ${widget.trip['date']} • GPS ngoại tuyến'),
        Padding(
            padding: const EdgeInsets.all(14),
            child: Text(instruction,
                style: Theme.of(context).textTheme.headlineSmall)),
        if (alert.isNotEmpty)
          Text(alert,
              style: const TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 23,
                  fontWeight: FontWeight.bold)),
        Expanded(
            child: CustomPaint(
                size: Size.infinite, painter: RouteSketch(widget.track, pos))),
        Text(widget.trip['cameras'] == null
            ? 'Chưa tải được camera'
            : '${widget.trip['cameras'].length} điểm tốc độ • © OpenStreetMap contributors'),
        const Text('Sơ đồ tuyến • Hướng Bắc ở trên • Camera tham khảo'),
      ])));
}

class RouteSketch extends CustomPainter {
  final Track track;
  final Position? pos;
  RouteSketch(this.track, this.pos);
  @override
  void paint(Canvas canvas, Size size) {
    final center = pos == null
        ? track.points.first
        : LatLng(pos!.latitude, pos!.longitude);
    Offset project(LatLng p) =>
        size.center(Offset.zero) +
        Offset(
                (p.lng - center.lng) *
                    111195 *
                    math.cos(center.lat * math.pi / 180),
                (center.lat - p.lat) * 111195) *
            .45;
    canvas.clipRect(Offset.zero & size);
    final path = Path();
    for (final p in track.points) {
      final point = project(p);
      if (identical(p, track.points.first)) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = Colors.teal
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7);
    if (pos != null)
      canvas.drawCircle(
          size.center(Offset.zero), 9, Paint()..color = Colors.orange);
  }

  @override
  bool shouldRepaint(RouteSketch old) => old.pos != pos || old.track != track;
}
