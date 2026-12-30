import 'dart:convert';

import 'package:http/http.dart' as http;

import 'geocoding_service.dart';

enum RouteProfile { driving, motorbike, walking }

extension RouteProfileX on RouteProfile {
  /// OSRM chỉ có 3 profile: car / bike / foot.
  /// Xe máy đi theo đường ô tô (cùng mặt đường) — không cần key riêng nào.
  String get osrmProfile {
    switch (this) {
      case RouteProfile.driving:
      case RouteProfile.motorbike:
        return 'car';
      case RouteProfile.walking:
        return 'foot';
    }
  }

  /// Profile bike của FOSSGIS tránh đường cao tốc — gần với luật xe máy VN hơn,
  /// nhưng tốc độ tính cho xe đạp nên ETA lệch; dùng khi muốn tránh cao tốc.
  String get osrmBikeProfile => 'bike';
}

/// Kết quả chỉ đường.
class RouteResult {
  final List<LatLng> polyline;
  final double distanceMeters;
  final double durationSeconds;
  final List<String> steps;

  /// Tọa độ điểm thực hiện từng lượt rẽ — trùng chỉ số với [steps].
  final List<LatLng> stepPoints;

  const RouteResult({
    required this.polyline,
    required this.distanceMeters,
    required this.durationSeconds,
    required this.steps,
    this.stepPoints = const [],
  });

  double get distanceKm => distanceMeters / 1000;
  double get durationMinutes => durationSeconds / 60;
}

/// Chỉ đường hoàn toàn miễn phí, KHÔNG cần key nào:
/// 1. FOSSGIS OSRM (server công khai của dự án OpenStreetMap) — ổn định.
/// 2. OSRM demo (router.project-osrm.org) — dự phòng.
/// Không phụ thuộc VietMap Route v4.
class RoutingService {
  final http.Client _client;

  /// Server FOSSGIS: https://routing.openstreetmap.de (đã test, không key).
  static const String _fossGISBase = 'https://routing.openstreetmap.de';

  /// Server demo chính thức của dự án OSRM — dự phòng.
  static const String _demoBase = 'https://router.project-osrm.org';

  RoutingService({http.Client? client}) : _client = client ?? http.Client();

  Future<RouteResult?> route({
    required LatLng origin,
    required LatLng destination,
    RouteProfile profile = RouteProfile.driving,
  }) async {
    // Ưu tiên FOSSGIS (đã có sẵn steps + geojson), fallback sang OSRM demo.
    return await _routeOsrm(
          base: _fossGISBase,
          origin: origin,
          destination: destination,
          profile: profile,
        ) ??
        _routeOsrm(
          base: _demoBase,
          origin: origin,
          destination: destination,
          profile: profile,
        );
  }

  Future<RouteResult?> _routeOsrm({
    required String base,
    required LatLng origin,
    required LatLng destination,
    required RouteProfile profile,
  }) async {
    // FOSSGIS đặt tên profile trước /route/v1, khác với server OSRM demo.
    final service =
        base == _fossGISBase ? '$base/routed-${profile.osrmProfile}' : base;
    final uri = Uri.parse(
      '$service/route/v1/${profile.osrmProfile}'
      '/${origin.lng},${origin.lat};${destination.lng},${destination.lat}'
      '?overview=full&geometries=geojson&steps=true',
    );

    try {
      final res = await _client.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      if (json['code'] != 'Ok') return null;

      final routes = json['routes'] as List;
      if (routes.isEmpty) return null;

      final route = routes.first as Map<String, dynamic>;
      final geometry = route['geometry'] as Map<String, dynamic>;
      final coords = (geometry['coordinates'] as List)
          .cast<List>()
          .map(
              (c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
          .toList(growable: false);

      // Trích các bước chỉ dẫn chính + tọa độ lượt rẽ.
      final legs = (route['legs'] as List).cast<Map<String, dynamic>>();
      final steps = <String>[];
      final stepPoints = <LatLng>[];
      for (final leg in legs) {
        for (final step
            in (leg['steps'] as List).cast<Map<String, dynamic>>()) {
          final maneuver = step['maneuver'] as Map<String, dynamic>;
          final name = (step['name'] as String?) ?? '';
          final type = (maneuver['type'] as String?) ?? '';
          final modifier = (maneuver['modifier'] as String?) ?? '';
          final distance = ((step['distance'] as num?) ?? 0).round();
          if (type == 'depart') continue;
          if (type == 'arrive') {
            steps.add('Đến đích');
            stepPoints.add(coords.last);
            continue;
          }
          final loc = maneuver['location'] as List?;
          if (loc != null && loc.length >= 2) {
            stepPoints.add(
              LatLng((loc[1] as num).toDouble(), (loc[0] as num).toDouble()),
            );
            steps.add(_viInstruction(type, modifier, name, distance));
          }
        }
      }

      return RouteResult(
        polyline: coords,
        distanceMeters: (route['distance'] as num).toDouble(),
        durationSeconds: (route['duration'] as num).toDouble(),
        steps: steps,
        stepPoints: stepPoints,
      );
    } catch (_) {
      return null;
    }
  }

  String _viInstruction(String type, String modifier, String name, int distance) {
    final road = name.isEmpty ? '' : ' vào $name';
    final dist = ' (đi ${_fmtDistance(distance)})';
    switch (type) {
      case 'turn':
        switch (modifier) {
          case 'left':
            return 'Rẽ trái$road$dist';
          case 'right':
            return 'Rẽ phải$road$dist';
          case 'uturn':
            return 'Quay đầu$road$dist';
          case 'slight left':
            return 'Rẽ trái nhẹ$road$dist';
          case 'slight right':
            return 'Rẽ phải nhẹ$road$dist';
          case 'sharp left':
            return 'Rẽ trái gấp$road$dist';
          case 'sharp right':
            return 'Rẽ phải gấp$road$dist';
          default:
            return 'Rẽ$road$dist';
        }
      case 'new name':
        return 'Tiếp tục$road$dist';
      case 'merge':
        return 'Nhập làn$road$dist';
      case 'roundabout':
        return 'Vào vòng xuyến$road$dist';
      case 'rotary':
        return 'Vào nút giao$road$dist';
      case 'fork':
        return 'Nhánh đường$road$dist';
      case 'end of road':
        return 'Cuối đường, rẽ $modifier$road$dist';
      case 'continue':
        return 'Tiếp tục$road$dist';
      default:
        return '$type$road$dist';
    }
  }

  String _fmtDistance(int meters) {
    if (meters >= 1000) return '${(meters / 1000).toStringAsFixed(1)} km';
    return '$meters m';
  }

  void dispose() => _client.close();
}
