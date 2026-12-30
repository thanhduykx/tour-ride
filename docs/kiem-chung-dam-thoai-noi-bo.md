# Thử đàm thoại iPhone và Android khi mất Internet

**Quyết định cần đưa ra** — Có thể mở phòng thoại cho 2–4 máy cùng Wi-Fi tại điểm dừng hay không? Chỉ thử khi xe đã đỗ hoặc với người ngồi sau. Các ngưỡng dưới đây là mục tiêu đề xuất, chưa có kết quả đo trên máy thật.

## Dựng phòng thử

1. Dùng hai iPhone, hai Android khác hãng và tai nghe Bluetooth. Nối cả nhóm vào router đã ngắt đường Internet, cho phép các máy thấy nhau. Tắt dữ liệu di động từng máy. Lặp lại với một Android phát [LocalOnlyHotspot](https://developer.android.com/develop/connectivity/wifi/localonlyhotspot), cần quyền `NEARBY_WIFI_DEVICES` khi nhắm API 33+.
2. Một Android làm chủ phòng. Quét QR ngắn hạn để xác thực máy chủ và xin vào phòng. Chủ phòng duyệt thành viên và chuyển tiếp thông tin thiết lập cuộc gọi (SDP/ICE) qua LAN. Thử truyền âm thanh [WebRTC trực tiếp giữa từng cặp máy](https://webrtc.org/getting-started/peer-connections). Kiểm tra đường truyền thực tế trong thống kê ICE. Không phụ thuộc máy chủ Internet để đăng nhập, cấp vé mới hay chuyển tiếp âm thanh.
3. Khi app đang mở, xin quyền mic và quyền mạng nội bộ trên [iOS](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy) và [Android khi nhắm API 37+](https://developer.android.com/privacy-and-security/local-network-permission). Với cuộc gọi do người dùng bắt đầu, cấu hình [playAndRecord và audio nền trên iOS](https://developer.apple.com/documentation/avfaudio/avaudiosession/category-swift.struct/playandrecord) và khởi động [dịch vụ microphone trên Android](https://developer.android.com/develop/background-work/services/fgs/service-types) khi app còn hiển thị.

## Ma trận kiểm thử

| Ca thử | Cách đo và điều kiện đạt |
|---|---|
| Mở phòng khi đã mất mạng | Thử 10 lần từ lúc chủ phòng duyệt máy cuối. Ít nhất 9 lần cả nhóm nghe được nhau trong 10 giây. Từ chối QR hết hạn và máy chưa được duyệt trong mọi lần. |
| Độ trễ từng chiều | Phát 20 tín hiệu ngắn mỗi chiều iOS ↔ Android. Dùng máy ghi hai kênh đo chênh lệch giữa tín hiệu gốc và tiếng phát ở đầu nhận, cách ly hai đầu để tránh nghe trực tiếp. Mục tiêu p95 ≤ 500 ms từng chiều và nhận đủ 20 tín hiệu. |
| Khóa màn hình | Giữ cuộc gọi đã thiết lập 30 phút. Mỗi 5 phút kiểm tra từng máy nghe và nói khi khóa. Yêu cầu không rớt phiên. Đo riêng mức hao pin từng máy. |
| Gián đoạn | Thử cuộc gọi đến, tắt tai nghe và bật lại. Khi mất tai nghe, dừng phát và tắt mic, không tự phát ra loa ngoài. Chỉ mở lại mic khi người dùng xác nhận. Ghi nhận chất lượng nhạc khi [Bluetooth chuyển A2DP sang HFP](https://developer.apple.com/forums/thread/804205). |
| Mất liên lạc | Tách một máy khỏi Wi-Fi rồi tắt máy chủ phòng ở lượt khác. Trong 10 giây, hiển thị đúng người mất kết nối hoặc đóng phòng nếu mất chủ phòng. Khi Internet trở lại, chỉ tham gia một phòng, không phát lại lời nói cũ. |

**Ghi kết quả** theo mẫu máy, hệ điều hành, tai nghe, loại Wi-Fi, trạng thái màn hình và từng lượt. Chỉ lưu số đo, không lưu nội dung thoại. Nếu khóa màn hình không đạt, chỉ mở thử nghiệm khi app hiển thị. Nếu kết nối LAN không đạt, giữ bản đồ và điểm hẹn đã tải, báo rõ thoại không khả dụng.

## Hai giới hạn cần kiểm tra riêng

- **Nhấn để nói (PTT) khi app đã bị tạm ngưng** khác với duy trì cuộc gọi. [Apple Push to Talk](https://developer.apple.com/documentation/pushtotalk/creating-a-push-to-talk-app/) thường dùng APNs để đánh thức app. Với Wi-Fi đã cấu hình và máy chủ push nội bộ, có thể nghiên cứu [Local Push Connectivity](https://developer.apple.com/documentation/networkextension/local-push-connectivity) nếu Apple cấp quyền `app-push-provider`. Chỉ công bố sau khi thử nhận tin thoại mới lúc màn hình khóa.
- **Không có Wi-Fi chung** có thể thử [Google Nearby Connections giữa Android và iOS](https://developers.google.com/nearby) bằng [luồng âm thanh](https://developers.google.com/nearby/connections/swift/exchange-data). Các [kiểu kết nối](https://developers.google.com/nearby/connections/strategies) phụ thuộc tầm sóng. Kết quả trong phòng không chứng minh khả năng liên lạc giữa các xe cách xa nhau.
