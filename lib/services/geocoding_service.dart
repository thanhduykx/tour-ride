import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/api_config.dart';

/// Kết quả tra cứu địa điểm (Nominatim hoặc VietMap Place).
class LatLng {
 final double lat,lng;
 const LatLng(this.lat,this.lng);
}

class Place {
  final String displayName;
  final double lat;
  final double lng;

  /// ref_id của VietMap Autocomplete — phải gọi Place v4 mới có tọa độ thật.
  final String? vietmapRefId;

  const Place({
    required this.displayName,
    required this.lat,
    required this.lng,
    this.vietmapRefId,
  });

  factory Place.fromJsonNominatim(Map<String, dynamic> json) {
    return Place(
      displayName: (json['display_name'] as String?) ?? 'Không rõ địa điểm',
      lat: double.parse(json['lat'] as String),
      lng: double.parse(json['lon'] as String),
    );
  }
}

/// Tra cứu địa điểm qua Nominatim (miễn phí).
/// Lưu ý chính sách: tối đa 1 request/giây, phải có User-Agent.
class GeocodingService {
  final http.Client _client = http.Client();

  Future<List<Place>> search(String query, {int limit = 8}) async {
    if (query.trim().length < 2) return [];

    final uri = Uri.parse(
      '${ApiConfig.nominatimBase}/search'
      '?q=${Uri.encodeComponent(query.trim())}'
      '&format=json&limit=$limit&countrycodes=vn&accept-language=vi',
    );

    try {
      final res = await _client
          .get(uri, headers: {'User-Agent': ApiConfig.userAgent})
          .timeout(const Duration(seconds: 10));

      if (res.statusCode != 200) return const [];

      final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
      return list
          .cast<Map<String, dynamic>>()
          .map(Place.fromJsonNominatim)
          .toList(growable: false);
    } on TimeoutException {
      return const [];
    } catch (_) {
      return const [];
    }
  }

  /// Địa chỉ ngược (reverse geocoding) — dùng khi dừng chấm trên bản đồ.
  Future<String?> reverse(double lat, double lng) async {
    final uri = Uri.parse(
      '${ApiConfig.nominatimBase}/reverse'
      '?lat=$lat&lon=$lng&format=json&accept-language=vi',
    );
    try {
      final res = await _client
          .get(uri, headers: {'User-Agent': ApiConfig.userAgent})
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return json['display_name'] as String?;
    } catch (_) {
      return null;
    }
  }

  void dispose() => _client.close();
}
