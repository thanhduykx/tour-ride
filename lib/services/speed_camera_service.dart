import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/api_config.dart';
import 'geocoding_service.dart';

/// Camera giám sát tốc độ lấy từ OpenStreetMap qua Overpass API (miễn phí).
class SpeedCamera {
  final double lat;
  final double lng;
  final int? maxSpeedKmh; // maxspeed trên node/way chứa camera (nếu có)

  const SpeedCamera({required this.lat, required this.lng, this.maxSpeedKmh});
}

class SpeedCameraService {
  final http.Client _client = http.Client();

  /// Tải camera tốc độ trong bán kính [radiusM] quanh vị trí.
  /// Overpass query: node[highway=speed_camera] (+ maxspeed khi gắn kèm).
  Future<List<SpeedCamera>> fetchNearby(LatLng center,
      {double radiusM = ApiConfig.cameraSearchRadiusM}) async {
    final query = '''
[out:json][timeout:25];
(
  node["highway"="speed_camera"](around:$radiusM,${center.lat},${center.lng});
  node["enforcement"="maxspeed"](around:$radiusM,${center.lat},${center.lng});
);
out body;
''';

    return await _fetch(query) ?? const [];
  }

  Future<List<SpeedCamera>?> fetchRoute(List<LatLng> path) async {
    if (path.length < 2) return null;
    final points = <LatLng>[path.first];
    for (final p in path.skip(1)) {
      final dx = (p.lng - points.last.lng).abs();
      final dy = (p.lat - points.last.lat).abs();
      if (dx + dy >= 0.0005) points.add(p);
      if (points.length > 10000) return null;
    }
    if (points.last != path.last) points.add(path.last);
    final result = <SpeedCamera>[];
    for (int i = 0; i < points.length - 1; i += 499) {
      final coords =
          points.skip(i).take(500).map((p) => '${p.lat},${p.lng}').join(',');
      final batch = await _fetch(
          '[out:json][timeout:25];node["highway"="speed_camera"](around:100,$coords);out body;');
      if (batch == null) return null;
      result.addAll(batch);
    }
    return {for (final c in result) (c.lat, c.lng): c}.values.toList();
  }

  Future<List<SpeedCamera>?> _fetch(String query) async {
    final uri = Uri.parse(ApiConfig.overpassBase);
    try {
      final res = await _client.post(uri,
          body: {'data': query}).timeout(const Duration(seconds: 30));
      if (res.statusCode != 200) return null;

      final json =
          jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      if (json.containsKey('remark') || json['elements'] is! List) return null;
      final elements =
          (json['elements'] as List?)?.cast<Map<String, dynamic>>() ?? const [];

      return elements
          .map((e) {
            final lat = (e['lat'] as num?)?.toDouble();
            final lng = (e['lon'] as num?)?.toDouble();
            if (lat == null || lng == null) return null;
            final tags = (e['tags'] as Map<String, dynamic>?) ?? const {};
            final ms = int.tryParse('${tags['maxspeed'] ?? ''}');
            return SpeedCamera(lat: lat, lng: lng, maxSpeedKmh: ms);
          })
          .whereType<SpeedCamera>()
          .toList(growable: false);
    } catch (_) {
      return null;
    }
  }

  void dispose() => _client.close();
}
