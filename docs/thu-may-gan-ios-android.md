# Thử Máy gần giữa iPhone và Android

Bản thử dùng cùng mã đoàn, gói thoại và giao thức Google Nearby trên hai hệ. Android có thể làm máy tạo phòng để iPhone kết nối và Android chuyển tiếp tiếng cho các thành viên. Hãy thử với ba máy để kiểm tra cả đường chuyển tiếp.

## Cài bản iOS

### Ký trên Codemagic để cài trực tiếp

1. Dùng App ID `vn.tour.tourRide` trong Apple Developer. Bật **Hotspot Configuration** và **Access Wi-Fi Information** trước khi tạo lại hồ sơ ký. Đăng ký UDID của iPhone dùng để thử.
2. Trong **Code signing identities** của tài khoản Codemagic đang quản lý Tour, thêm chứng chỉ **Apple Distribution** kèm khóa riêng và provisioning profile **Ad Hoc** cho App ID trên. Nhập mật khẩu chứng chỉ trực tiếp trên Codemagic nếu được yêu cầu.
3. Trong ứng dụng `tour-ride` trên Codemagic, chọn nhánh `codemagic/ios-test` và workflow **Tour iOS - signed Ad Hoc IPA**. Workflow chạy test, kiểm tra chữ ký và hai quyền mạng trong IPA, rồi đưa tệp lên **Artifacts**. Chỉ cài trên các iPhone đã được đưa vào hồ sơ ký.

[Tài liệu ký iOS](https://docs.codemagic.io/yaml-code-signing/signing-ios/) · [Đăng ký thiết bị thử](https://docs.codemagic.io/flutter-testing/ios-provisioning/)

### Build trực tiếp bằng Xcode

Trên macOS có Flutter, Xcode và Apple Developer Team, chạy `flutter pub get` rồi mở `ios/Runner.xcworkspace`. Chọn target Runner, chọn Team, dùng Bundle ID đã đăng ký và bật Access Wi-Fi Information cùng Hotspot Configuration trong hồ sơ ký. Dự án đã khai báo hai entitlement, quyền Bluetooth, mạng cục bộ, mic và chế độ nền. Xcode tải Google Nearby qua Swift Package Manager. Chọn iPhone thật trong Xcode và chạy. Để phát bản ký cho người thử, tạo bản lưu trữ trong Xcode hoặc dùng `flutter build ipa` với cấu hình ký của Team. [Google Nearby cho Swift](https://developers.google.com/nearby/connections/swift/get-started) · [Flutter iOS](https://docs.flutter.dev/deployment/ios)

## Thử tại điểm dừng

1. Dùng một Android làm máy tạo phòng, một iPhone và một Android khác tham gia. Ngắt kết nối khỏi router, tắt dữ liệu di động, giữ Bluetooth và Wi-Fi bật trên cả ba. Cấp quyền mạng cục bộ trên iPhone. Nếu iOS hỏi tham gia mạng trực tiếp của thiết bị, xác nhận.
2. Cả ba chọn **Bộ đàm đoàn → Máy gần**. Dùng cùng mã phòng. Chờ mỗi máy báo đủ ba thành viên rồi nói lần lượt và ghi lại máy nào nghe được.
3. Kết nối tai nghe Bluetooth hỗ trợ mic thoại cho từng máy. Bật **Bộ đàm khi khóa màn hình** khi Tour đang mở rồi khóa máy. Đợi 5 phút, nói lại từ từng máy. Kiểm tra âm thanh đi qua tai nghe, nhạc trong Tour hạ âm lượng khi có thoại, và phiên dừng khi tháo tai nghe.
4. Khi còn khóa màn hình, đưa máy tham gia ra ngoài vùng phủ rồi quay lại. Giữ máy tạo phòng chạy và ghi thời gian tìm lại đoàn. Thử lại khi màn hình mở để so sánh. Sau gián đoạn cuộc gọi hoặc mất tai nghe, bật lại chế độ khóa màn hình để cấp lại phiên mic.
5. Ghi mẫu máy, hệ điều hành, tai nghe, khoảng cách, hướng truyền và mã ca thử. Không lưu mã đoàn hay bản ghi cuộc nói chuyện vào báo cáo.

Nếu máy tạo phòng rời đi, đoàn cần máy đó quay lại hoặc tạo phòng mới. Tốc độ và tầm kết nối phụ thuộc thiết bị và đường truyền do Google Nearby chọn. Khả năng duy trì hoặc khám phá lại khi iOS khóa máy cần đo trên thiết bị thật. Việc đóng hẳn ứng dụng hoặc tắt Bluetooth không nằm trong ca duy trì phiên.

