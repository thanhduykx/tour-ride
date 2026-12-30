import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/api_config.dart';
import 'geocoding_service.dart';

enum RouteProfile { driving, motorbike, walking }

extension RouteProfileX on RouteProfile {
  String get osrmName {
    switch (this) {
      case RouteProfile.driving:
        return 'driving';
      case RouteProfile.motorbike:
        throw UnsupportedError('Motorcycle routing requires VIETMAP');
      case RouteProfile.walking:
        return 'walking';
    }
  }

  /// Tên vehicle cho VietMap Route v4.
  String get vietmapVehicle {
    switch (this) {
      case RouteProfile.driving:
        return 'car';
      case RouteProfile.motorbike:
        return 'motorcycle';
      case RouteProfile.walking:
        throw UnsupportedError('Walking is unavailable on Route v4');
    }
  }
}

/// Kết quả chỉ đường từ OSRM.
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

/// Chỉ đường qua OSRM public server (miễn phí).
class RoutingService {
  final http.Client _client;
  final String servicesKey;
  RoutingService(
      {http.Client? client, this.servicesKey = ApiConfig.vietmapServicesKey})
      : _client = client ?? http.Client();

  Future<RouteResult?> route({
    required LatLng origin,
    required LatLng destination,
    RouteProfile profile = RouteProfile.motorbike,
  }) async {
    if (profile == RouteProfile.motorbike && servicesKey.isEmpty) return null;
    if (profile != RouteProfile.walking && servicesKey.isNotEmpty) {
      final result = await _routeVietmap(
          origin: origin, destination: destination, profile: profile);
      if (profile == RouteProfile.motorbike || result != null) return result;
    }
    return _routeOsrm(
        origin: origin, destination: destination, profile: profile);
  }

  /// VietMap Route v4 — dữ liệu đường bộ VN chính chủ, có chỉ dẫn tiếng Việt,
  /// xe máy thật. Hạn mức trial: 1.500 req/ngày.
  Future<RouteResult?> _routeVietmap({
    required LatLng origin,
    required LatLng destination,
    required RouteProfile profile,
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.vietmapRouteUrl}'
      '?apikey=${Uri.encodeComponent(servicesKey)}'
      '&point=${origin.lat},${origin.lng}'
      '&point=${destination.lat},${destination.lng}'
      '&vehicle=${profile.vietmapVehicle}'
      '&points_encoded=false',
    );
    try {
      final res = await _client.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return null;

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      if (json['code'] != 'OK') return null;
      final paths =
          (json['paths'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      if (paths.isEmpty) return null;
      final path = paths.first;

      final points = path['points'];
      List<LatLng> coords;
      if (points is Map<String, dynamic>) {
        coords = ((points['coordinates'] as List?) ?? const [])
            .cast<List>()
            .map((c) =>
                LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
            .toList(growable: false);
      } else {
        return null;
      }
      if (coords.length < 2) return null;

      final instructions =
          (path['instructions'] as List?)?.cast<Map<String, dynamic>>() ??
              const [];
      final steps = <String>[];
      final stepPoints = <LatLng>[];
      for (final ins in instructions) {
        final text = (ins['text'] as String?)?.trim() ?? '';
        if (text.isEmpty) continue;

        // interval [start, end] chỉ mục trong mảng tọa độ -> điểm lượt rẽ.
        final interval = (ins['interval'] as List?)?.cast<num>() ?? const [];
        if (interval.isNotEmpty) {
          final idx = interval.first.toInt().clamp(0, coords.length - 1);
          steps.add(text);
          stepPoints.add(coords[idx]);
        }
      }

      return RouteResult(
        polyline: coords,
        distanceMeters: (path['distance'] as num?)?.toDouble() ?? 0,
        durationSeconds: ((path['time'] as num?)?.toDouble() ?? 0) / 1000,
        steps: steps,
        stepPoints: stepPoints,
      );
    } catch (_) {
      return null;
    }
  }

  /// OSRM public server (fallback, miễn phí, không key).
  Future<RouteResult?> _routeOsrm({
    required LatLng origin,
    required LatLng destination,
    required RouteProfile profile,
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.osrmBase}/route/v1/${profile.osrmName}'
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
          }
          if (loc != null && loc.length >= 2) {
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

  String _viInstruction(
      String type, String modifier, String name, int distance) {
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
