import 'package:flutter_test/flutter_test.dart';
import 'package:vietmap_live_free/offline.dart';
import 'package:vietmap_live_free/services/geocoding_service.dart';
import 'package:vietmap_live_free/main.dart';

void main() {
  test('Only warn about the nearest upcoming camera within 300 m', () {
    expect(cameraDistance([100, 399, 110.2], 100), 11);
    expect(cameraDistance([50, 400], 100), 300);
    expect(cameraDistance([50, 100, 400.1], 100), isNull);
    expect(cameraDistance([], 100), isNull);
  });
  test('Camera projected between two route vertices', () {
    final track = Track([const LatLng(10, 106), const LatLng(10.01, 106)]);
    final hit = track.locate(10.005, 106.0001);
    expect(hit.along, closeTo(556, 4));
    expect(hit.away, closeTo(11, 1));
    expect(track.locate(10.005, 106.002).away, greaterThan(65));
    expect(track.locate(10.009, 106).along, greaterThan(hit.along));
  });
  test('Reject empty routes',
      () => expect(() => Track([]), throwsFormatException));
  testWidgets('Offline tools available before loading tiles', (tester) async {
    await tester.pumpWidget(const VietMapLiveFreeApp());
    expect(find.text('Bộ đàm đoàn'), findsOneWidget);
    expect(find.text('Tuyến đã lưu'), findsOneWidget);
  });
}
