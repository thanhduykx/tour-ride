# Tour Ride

Ứng dụng Flutter cho nhóm đi xe máy. Tour Ride giúp chuẩn bị tuyến khi có mạng, xem lại tuyến đã lưu khi mất sóng và đàm thoại với các thành viên ở gần.

## Tính năng

| Tính năng | Cách hoạt động |
| --- | --- |
| Bản đồ và tìm điểm đến | Bản đồ nền OpenFreeMap qua MapLibre. Tra cứu địa điểm bằng VietMap khi có khóa dịch vụ hoặc Nominatim. |
| Chỉ đường | VietMap hỗ trợ tuyến xe máy khi có khóa. OSRM phục vụ tuyến ô tô. |
| Tuyến ngoại tuyến | Lưu tuyến, chỉ dẫn và dữ liệu camera đã tải. Khi mất mạng, ứng dụng hiển thị sơ đồ tuyến và vị trí GPS. |
| Đàm thoại nhóm | Tạo phòng hoặc tham gia bằng mã. Android và iOS có chế độ thử nghiệm tìm máy gần qua Google Nearby Connections. Cả hai cũng có chế độ Wi-Fi nội bộ. |
| Âm thanh | Nhấn để nói, tùy chọn kích hoạt mic theo ngưỡng âm lượng và phát nhạc từ tệp trên máy. |

Dữ liệu camera lấy từ OpenStreetMap qua Overpass và có thể thiếu. Tầm kết nối, thoại giữa Android và iOS và hoạt động khi khóa màn hình cần được kiểm tra trên thiết bị thật.

## Chạy trên thiết bị

Cài Flutter 3.50.4 (phiên bản đã chạy test). Android cần Android SDK và JDK 17 trở lên. iOS cần macOS, Xcode và cấu hình ký ứng dụng nếu chạy trên iPhone thật.

```bash
git clone https://github.com/thanhduykx/tour-ride.git
cd tour-ride
flutter pub get
flutter devices
flutter run
```

Nếu có nhiều thiết bị, dùng `flutter run -d ID_THIET_BI`. Để thử thoại, mở app trên ít nhất hai máy và cấp quyền mic. Chế độ tìm máy gần cần Bluetooth và Wi-Fi. Android cần Google Play services. Trên iOS, Xcode tải NearbyConnections qua Swift Package Manager. Khi ký để cài lên iPhone, cấu hình Hotspot Configuration và Access Wi-Fi Information cho App ID và provisioning profile. Với chế độ Wi-Fi nội bộ, cho các máy kết nối cùng mạng và cấp quyền mạng cục bộ trên iOS.

### Cấu hình bản đồ và chỉ đường

- `VIETMAP_SERVICES_KEY` bật tra cứu và định tuyến VietMap bằng khóa do bạn đăng ký. Cần khóa này để lấy tuyến xe máy.
- `TOUR_MAP_STYLE` nhận URL MapLibre style JSON tùy chọn. Mặc định là OpenFreeMap Liberty.

```bash
flutter run --dart-define=VIETMAP_SERVICES_KEY=KHOA_CUA_BAN
```

## Kiểm thử và mã nguồn

```bash
flutter test
```

- `lib/features/` chứa màn hình bản đồ, tìm kiếm và dẫn đường.
- `lib/services/` phụ trách GPS và các dịch vụ bản đồ.
- `lib/offline.dart` xử lý lưu và hiển thị tuyến ngoại tuyến.
- `lib/intercom.dart`, `lib/group_radio.dart` và `lib/nearby_radio.dart` triển khai phòng thoại.
- `test/` chứa test dịch vụ, giao diện và truyền gói thoại cục bộ.

Xem thêm [kế hoạch sản phẩm](docs/ke-hoach-tour.md) và [kịch bản kiểm chứng đàm thoại](docs/kiem-chung-dam-thoai-noi-bo.md).
