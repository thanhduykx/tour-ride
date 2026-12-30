import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../../core/api_config.dart';
import '../../services/geocoding_service.dart';
import '../../services/location_service.dart';
import '../../services/routing_service.dart';
import '../../services/speed_camera_service.dart';
import '../../services/vietmap_api_service.dart';
import '../navigation/navigation_screen.dart';
import '../../offline.dart';
import '../../intercom.dart';
import 'widgets/search_panel.dart';

/// Màn hình chính: bản đồ + tìm kiếm + camera tốc độ.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _geocoding = GeocodingService();
  final _vietmap = VietmapApiService();
  RoutingService _routing = RoutingService();
  final _cameras = SpeedCameraService();
  final _location = LocationService();

  ml.MapLibreMapController? _controller;
  Place? _selectedDestination;
  List<SpeedCamera> _nearbyCameras = const [];
  bool _loadingCameras = false;
  Position? _lastPosition;

  @override
  void initState() {
    super.initState();
    _loadCamerasAroundDefault();
  }

  @override
  void dispose() {
    _geocoding.dispose();
    _vietmap.dispose();
    _routing.dispose();
    _cameras.dispose();
    _location.cancel();
    super.dispose();
  }

  Future<void> _loadCamerasAroundDefault() async {
    setState(() => _loadingCameras = true);
    try {
      final pos = await _location.currentPosition();
      _lastPosition = pos;
    } catch (_) {
      // Không có quyền/GPS lỗi — dùng vị trí mặc định.
    }
    final center = _lastPosition != null
        ? LatLng(_lastPosition!.latitude, _lastPosition!.longitude)
        : LatLng(ApiConfig.defaultLat, ApiConfig.defaultLng);
    final list = await _cameras.fetchNearby(center);
    if (mounted) {
      setState(() {
        _nearbyCameras = list;
        _loadingCameras = false;
      });
      await _controller?.clearCircles();
      for (final cam in list) {
        await _controller?.addCircle(
          ml.CircleOptions(
            geometry: ml.LatLng(cam.lat, cam.lng),
            circleRadius: 9,
            circleColor: '#E53935',
            circleOpacity: 0.9,
          ),
        );
      }
    }
  }

  Future<void> _onPlaceSelected(Place place) async {
    // Đề xuất VietMap chỉ có ref_id — gọi Place v4 lấy tọa độ thật.
    var resolved = place;
    if (place.vietmapRefId != null) {
      final p = await _vietmap.resolve(place.vietmapRefId!);
      if (p == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Không lấy được tọa độ địa điểm.')),
          );
        }
        return;
      }
      resolved = p;
    }
    setState(() => _selectedDestination = resolved);
    await _controller?.clearSymbols();
    await _controller?.addSymbol(
      ml.SymbolOptions(
        geometry: ml.LatLng(place.lat, place.lng),
        iconImage: 'marker-15',
      ),
    );
    await _controller?.animateCamera(
      ml.CameraUpdate.newLatLngZoom(ml.LatLng(place.lat, place.lng), 15),
    );
  }

  Future<void> _startNavigation() async {
    final dest = _selectedDestination;
    if (dest == null) return;

    Position origin;
    try {
      origin = await _location.currentPosition();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e — hãy cấp quyền vị trí trong Settings.')),
        );
      }
      return;
    }

    if (_routing.servicesKey.isEmpty) {
      var typed = '';
      final key = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Chỉ đường xe máy'),
          content: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text(
                'Nhập khóa VIETMAP có quyền Route v4. Khóa chỉ dùng trong phiên bản đồ này.'),
            TextField(
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration:
                    const InputDecoration(labelText: 'Khóa dịch vụ VIETMAP'),
                onChanged: (value) => typed = value.trim()),
          ])),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, typed),
                child: const Text('Tìm tuyến xe máy')),
          ],
        ),
      );
      if (!mounted || key == null || key.isEmpty) return;
      _routing.dispose();
      _routing = RoutingService(servicesKey: key);
    }
    final route = await _routing.route(
      profile: RouteProfile.motorbike,
      origin: origin.toLatLng(),
      destination: LatLng(dest.lat, dest.lng),
    );
    if (!mounted) return;
    if (route == null) {
      if (!ApiConfig.hasServicesKey) {
        _routing.dispose();
        _routing = RoutingService();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                'Chưa lấy được tuyến xe máy. Kiểm tra mạng và quyền API.')),
      );
      return;
    }

    final choice = await showDialog<int>(
        context: context,
        builder: (ctx) =>
            SimpleDialog(title: Text(dest.displayName), children: [
              SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, 1),
                  child:
                      const Text('Lưu tuyến tham khảo và camera ngoại tuyến')),
              SimpleDialogOption(
                  onPressed: () => Navigator.pop(ctx, 2),
                  child: const Text('Dẫn đường trực tuyến')),
              const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Xe máy • VIETMAP. Tuân thủ biển báo thực tế.')),
            ]));
    if (!mounted || choice == null) return;
    if (choice == 1) {
      await saveTrip(context, route, dest.displayName);
      return;
    }
    final camerasAhead = _camerasAheadOf(route);
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => NavigationScreen(route: route, cameras: camerasAhead),
    ));
  }

  /// Lọc camera nằm gần tuyến đường (bán kính ~150 m).
  List<SpeedCamera> _camerasAheadOf(RouteResult route) {
    return _nearbyCameras.where((cam) {
      for (final p in route.polyline) {
        final d = Geolocator.distanceBetween(cam.lat, cam.lng, p.lat, p.lng);
        if (d < 150) return true;
      }
      return false;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tour'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        actions: [
          IconButton(
              tooltip: 'Bộ đàm',
              icon: const Icon(Icons.mic),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const Intercom()))),
          IconButton(
              tooltip: 'Tuyến đã lưu',
              icon: const Icon(Icons.offline_pin),
              onPressed: () => openTrip(context)),
          IconButton(
            icon: _loadingCameras
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.camera_alt_outlined),
            tooltip: 'Tải lại camera tốc độ quanh bạn',
            onPressed: _loadingCameras ? null : _loadCamerasAroundDefault,
          ),
        ],
      ),
      body: Stack(
        children: [
          ml.MapLibreMap(
            // Bản đồ vector chính thức của VietMap — Tilemap key (miễn phí).
            styleString: ApiConfig.vietmapStyleUrl,
            initialCameraPosition: const ml.CameraPosition(
              target: ml.LatLng(ApiConfig.defaultLat, ApiConfig.defaultLng),
              zoom: ApiConfig.defaultZoom,
            ),
            myLocationEnabled: true,
            myLocationTrackingMode: ml.MyLocationTrackingMode.tracking,
            onMapCreated: (c) => _controller = c,
          ),
          SafeArea(
            child: Column(
              children: [
                SearchPanel(
                  geocoding: _geocoding,
                  vietmap: _vietmap,
                  onPlaceSelected: _onPlaceSelected,
                ),
                if (_selectedDestination != null) ...[
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: FilledButton.icon(
                      onPressed: _startNavigation,
                      icon: const Icon(Icons.navigation),
                      label: Text('Chỉ đường tới: '
                          '${_shortName(_selectedDestination!.displayName)}'),
                    ),
                  ),
                ],
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(
                    ApiConfig.hasServicesKey
                        ? '© VietMap Maps API (free trial) • Overpass'
                        : '© VietMap Tilemap • OSRM • Nominatim • Overpass',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.black54,
                      backgroundColor: Colors.white.withAlpha(200),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _shortName(String displayName) {
    final parts = displayName.split(',');
    return parts.first.trim();
  }
}
