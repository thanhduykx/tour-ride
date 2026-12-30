import 'package:flutter/material.dart';

import '../../../core/api_config.dart';
import '../../../services/geocoding_service.dart';
import '../../../services/vietmap_api_service.dart';

/// Thanh tìm kiếm địa điểm.
/// Có Services key (dart-define) => dùng VietMap Autocomplete v4 + Place v4.
/// Không key => fallback Nominatim (miễn phí, không giới hạn gói).
class SearchPanel extends StatelessWidget {
  const SearchPanel({
    super.key,
    required this.geocoding,
    required this.vietmap,
    required this.onPlaceSelected,
  });

  final GeocodingService geocoding;
  final VietmapApiService vietmap;
  final ValueChanged<Place> onPlaceSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(blurRadius: 8, color: Colors.black26)],
      ),
      child: Autocomplete<Place>(
        displayStringForOption: (p) => p.displayName,
        optionsBuilder: (value) async {
          if (value.text.length < 2) return const <Place>[];
          // Debounce: Nominatim giới hạn 1 req/s, VietMap 100-200 req/phút.
          await Future<void>.delayed(const Duration(milliseconds: 350));

          if (ApiConfig.hasServicesKey) {
            final suggestions = await vietmap.autocomplete(value.text);
            if (suggestions.isNotEmpty) {
              return suggestions
                  .map((s) => Place(
                        displayName: s.address == null || s.address == s.name
                            ? s.name
                            : '${s.name}, ${s.address}',
                        lat: 0,
                        lng: 0,
                        vietmapRefId: s.refId,
                      ))
                  .toList(growable: false);
            }
            return const <Place>[];
          }

          return geocoding.search(value.text);
        },
        fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
          return TextField(
            controller: controller,
            focusNode: focusNode,
            decoration: InputDecoration(
              hintText: 'Tìm địa điểm...',
              border: InputBorder.none,
              icon: Icon(
                Icons.search,
                color: ApiConfig.hasServicesKey
                    ? const Color(0xFF1E88E5)
                    : Colors.grey,
              ),
            ),
            onSubmitted: (_) => onFieldSubmitted(),
          );
        },
        onSelected: onPlaceSelected,
      ),
    );
  }
}
