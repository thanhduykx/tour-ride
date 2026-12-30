class ApiConfig {
  ApiConfig._();

  // ── VIETMAP (chính chủ) ──────────────────────────────────────────────
  /// Public map style for online previews.
  static const String vietmapStyleUrl = String.fromEnvironment(
    'TOUR_MAP_STYLE',
    defaultValue: 'https://tiles.openfreemap.org/styles/liberty',
  );

  /// Services key (default consumer) — đăng ký free tại
  /// https://maps.vietmap.vn/console-v2/register (điền "Individual").
  /// Khi build: flutter run --dart-define=VIETMAP_SERVICES_KEY=xxxx
  /// Để trống => app tự fallback về OSRM + Nominatim (cũng miễn phí).
  static const String vietmapServicesKey =
      String.fromEnvironment('VIETMAP_SERVICES_KEY');

  static const String vietmapAutocompleteUrl =
      'https://maps.vietmap.vn/api/autocomplete/v4';
  static const String vietmapPlaceUrl =
      'https://maps.vietmap.vn/api/place/v4';
  static const String vietmapRouteUrl =
      'https://maps.vietmap.vn/api/route/v4';
  static const String vietmapReverseUrl =
      'https://maps.vietmap.vn/api/reverse/v4';

  static bool get hasServicesKey => vietmapServicesKey.isNotEmpty;

  // ── OSM miễn phí (fallback) ──────────────────────────────────────────

  /// Tile raster OpenStreetMap (chính sách dùng hợp lý: có attribution).
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// OSRM public server — chỉ đường miễn phí (demo server, quota hợp lý).
  /// Nếu scale lớn: tự host OSRM với dữ liệu OSM Việt Nam (miễn phí 100%).
  static const String osrmBase = 'https://router.project-osrm.org';

  /// Nominatim — tra cứu địa điểm (geocoding) miễn phí.
  /// Yêu cầu: gửi User-Agent hợp lệ, tối đa 1 req/giây.
  static const String nominatimBase = 'https://nominatim.openstreetmap.org';

  /// Overpass — truy vấn camera giám sát tốc độ (highway=speed_camera).
  static const String overpassBase = 'https://overpass-api.de/api/interpreter';

  /// User-Agent bắt buộc cho Nominatim.
  static const String userAgent = 'TourRide/1.0 (vn.tour.tour_ride)';

  /// Vùng mặc định: TP.HCM.
  static const double defaultLat = 10.7769;
  static const double defaultLng = 106.6801;
  static const double defaultZoom = 14.0;

  /// Bán kính tải camera tốc độ quanh vị trí hiện tại (mét).
  static const double cameraSearchRadiusM = 5000;

  /// Ngưỡng cảnh báo tốc độ (km/h) — phạt 5% + 5 theo Nghị định 168/2024.
  static const int overSpeedBufferKmh = 5;
}
