import 'dart:async';

import 'package:geolocator/geolocator.dart';


import 'geocoding_service.dart';

/// Vị trí GPS, xử lý quyền truy cập iOS.
class LocationService {
  StreamSubscription<Position>? _sub;

  Future<bool> ensurePermission() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always;
  }

  Future<Position> currentPosition() async {
    if (!await ensurePermission()) {
      throw Exception('Chưa cấp quyền vị trí');
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 10),
      ),
    );
  }

  /// Stream vị trí liên tục cho chế độ navigation.
  Stream<Position> positionStream() async* {
    if (!await ensurePermission()) return;
    yield* Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.bestForNavigation,
        distanceFilter: 5,
      ),
    );
  }

  void cancel() {
    _sub?.cancel();
    _sub = null;
  }
}

/// Helper đổi Position -> LatLng.
extension PositionX on Position {
  LatLng toLatLng() => LatLng(latitude, longitude);
}
