import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/api_config.dart';
import 'geocoding_service.dart';

/// Đề xuất địa điểm từ Autocomplete v4 của VietMap.
class VmSuggestion {
  final String refId;
  final String name;
  final String? address;

  const VmSuggestion({required this.refId, required this.name, this.address});
}

/// Map API của VietMap (Autocomplete v4 + Place v4 + Reverse v4).
/// Dùng Services key đăng ký miễn phí (1.500 req/ngày/API).
class VietmapApiService {
  final http.Client _client = http.Client();

  /// Gợi ý địa điểm khi gõ. Trả về danh sách có ref_id (chưa có tọa độ).
  Future<List<VmSuggestion>> autocomplete(String text) async {
    if (text.trim().length < 2 || !ApiConfig.hasServicesKey) return const [];

    final uri = Uri.parse(ApiConfig.vietmapAutocompleteUrl).replace(
      queryParameters: {
        'apikey': ApiConfig.vietmapServicesKey,
        'text': text.trim(),
        'focus': '10.7769,106.6801',
      },
    );

    try {
      final res = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return const [];

      final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final list = (json['data'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      return list
          .where((e) => (e['ref_id'] as String?)?.isNotEmpty ?? false)
          .map((e) => VmSuggestion(
                refId: e['ref_id'] as String,
                name: (e['name'] as String?) ?? '',
                address: e['address'] as String?,
              ))
          .toList(growable: false);
    } on TimeoutException {
      return const [];
    } catch (_) {
      return const [];
    }
  }

  /// ref_id -> tọa độ (Place v4). Trả null nếu lỗi.
  Future<Place?> resolve(String refId) async {
    final uri = Uri.parse(ApiConfig.vietmapPlaceUrl).replace(
      queryParameters: {
        'apikey': ApiConfig.vietmapServicesKey,
        'ref_id': refId,
      },
    );
    try {
      final res = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final lat = (json['lat'] as num?)?.toDouble();
      final lng = (json['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) return null;
      return Place(
        displayName: (json['name'] as String?) ?? refId,
        lat: lat,
        lng: lng,
      );
    } catch (_) {
      return null;
    }
  }

  /// Tọa độ -> địa chỉ gần nhất (Reverse v4).
  Future<String?> reverse(double lat, double lng) async {
    final uri = Uri.parse(ApiConfig.vietmapReverseUrl).replace(
      queryParameters: {
        'apikey': ApiConfig.vietmapServicesKey,
        'lat': '$lat',
        'lng': '$lng',
      },
    );
    try {
      final res = await _client.get(uri).timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      return json['address'] as String?;
    } catch (_) {
      return null;
    }
  }

  void dispose() => _client.close();
}
