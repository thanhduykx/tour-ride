# Tour | Kế hoạch ứng dụng đi theo đoàn

Một ứng dụng Flutter cho iPhone và Android. Cả đoàn dùng chung một phòng khi có mạng. Mỗi người vẫn biết đường đến điểm hẹn khi mất sóng.

**Giả định để lập kế hoạch** — Chuyến xe máy tại Việt Nam, 4–12 thành viên, một lập trình viên toàn thời gian, thử trên hai iPhone và hai Android. Tên Tour là tên làm việc. Các mốc và ngưỡng nghiệm thu là đề xuất, chưa phải số đo thực tế.

**Bản thử nghiệm trong 16 tuần** — Ưu tiên tuyến đã tải, điểm tập kết, chia sẻ vị trí tự nguyện, phòng thoại, nhạc cá nhân và cảnh báo camera có nguồn. Thử đàm thoại qua Wi-Fi nội bộ song song, chỉ mở cho nhóm nhỏ nếu đạt.

**Quyết định quan trọng** — Người lái xe máy tại Việt Nam dùng hướng dẫn trực quan. Tai nghe, đàm thoại, đọc chỉ dẫn và nhạc trong ứng dụng dành cho người ngồi sau hoặc khi đã đỗ xe hợp lệ. [01], [02]

## 01 · Một chuyến đi từ đầu đến cuối

Ví dụ đoàn tám người đi từ TP.HCM đến Đà Lạt. Trước khi rời nơi có sóng, cả nhóm thống nhất một điểm hẹn dự phòng và thời gian chờ nếu lạc nhau.

### Trước khi xuất phát

1. **Trưởng đoàn** tạo chuyến, chọn xe máy, giờ đi, điểm đón, điểm nghỉ, cây xăng và điểm tập kết. Chỉ định phó đoàn và người chốt đoàn. Khóa danh sách sau khi mọi người vào bằng QR hoặc mã mời.
2. **Mỗi thành viên** chọn vai trò lái xe hoặc ngồi sau, đặt biệt danh và quyết định có chia sẻ vị trí hay không. Tải đúng phiên bản tuyến, kiểm tra dung lượng, pin, GPS và khả năng mở bản đồ khi tắt mạng.
3. **Trưởng đoàn** xem “7/8 máy đã tải tuyến 3”. Người chưa tải được hướng dẫn khắc phục. Việc tắt chia sẻ vị trí không làm mất quyền tải tuyến.

### Trên đường

Màn hình lái xe ưu tiên mũi tên, khoảng cách và điểm hẹn kế tiếp, chữ lớn, tương phản cao, không yêu cầu chạm. Người ngồi sau có thể báo “Cần đổ xăng” hoặc “Đợi ở trạm tới”. Người chốt đoàn thấy ai chưa xác nhận đến trạm và lần cập nhật cuối.

### Nếu cả tám người đều lái xe

Trước khi đi, từng người có thể bật báo đến trạm tự động. Máy chỉ gửi “Đã vào vùng trạm B” khi GPS đủ chính xác và người đó ở trong vùng liên tục 60 giây. Không gửi tọa độ dọc đường nếu họ không cho phép. Khi mất mạng, máy lưu giờ đến để đồng bộ sau. Trưởng đoàn vẫn điểm danh tại chỗ trước khi đi tiếp.

### Khi mất sóng và khi kết thúc

Hai máy mất sóng tiếp tục theo tuyến 3. Nếu trưởng đoàn đổi điểm hẹn, mọi người vẫn dùng điểm cũ cho đến khi cả nhóm xác nhận thay đổi tại nơi dừng. Khi đến nơi, đối chiếu người thật, đóng phòng, ngừng chia sẻ và cho phép xóa gói chuyến.

> **Nguyên tắc của đoàn** — Không tách nhóm dựa vào vị trí cũ. Hết thời gian chờ thì thực hiện phương án liên lạc đã thống nhất trước chuyến. Ứng dụng không thay thế việc điểm danh.

## 02 · Khi mất kết nối

Tai nghe kết nối với điện thoại của từng người. Để hai người nói chuyện được với nhau, hai điện thoại vẫn cần một đường truyền chung.

| Khả năng | Có Internet | Chung Wi-Fi, mất Internet | Không còn liên kết |
|---|---|---|---|
| Đàm thoại | Phòng LiveKit cho cả đoàn | Thử phòng nội bộ 2–4 máy tại điểm dừng | Không có thoại trực tiếp |
| Bản đồ và GPS | Tuyến mới và tuyến đã tải | Theo tuyến đã tải nếu GPS còn tốt | Giống chế độ Wi-Fi nội bộ |
| Tính lại tuyến | Dùng dịch vụ xe máy đã kiểm chứng | Cần bộ định tuyến cục bộ đã kiểm chứng | Cũng cần bộ định tuyến và vùng đã tải |
| Vị trí đoàn | Dấu thời gian, độ chính xác | Lần cuối đồng bộ với máy chủ | Vị trí cuối có ghi tuổi dữ liệu |
| Nhạc và camera | Nhạc riêng, dữ liệu mới nếu có | Tệp trên máy, cảnh báo có sẵn | Như cột bên trái, ghi rõ độ mới |
| Nhắn và điểm danh | Có xác nhận của máy chủ | Lưu nháp hoặc xếp hàng nếu còn hạn | Không hiển thị “đã gửi” |

### Chuyển trạng thái mà không gây hiểu nhầm

- Đo riêng kết nối máy chủ, luồng thoại và độ chính xác GPS. Biểu tượng Wi-Fi không chứng minh cả ba hoạt động. Thoại lỗi thì vẫn giữ bản đồ và đồng bộ nếu còn dùng được.
- Quá 30 giây không cập nhật thì làm mờ vị trí và hiện thời gian đã trôi qua. Sau 5 phút ẩn ghim khỏi bản đồ, vẫn giữ trạng thái mất liên lạc trong danh sách.
- Có mạng lại thì lấy trạng thái mới nhất, kiểm tra quyền, đối chiếu phiên bản tuyến, gửi các sự kiện còn hạn. Khôi phục nghe nếu người dùng vẫn trong phiên hợp lệ. Luôn giữ mic tắt sau khi kết nối lại.

### Khi cần đàm thoại không có Internet

Thử một Android hoặc router phát Wi-Fi nội bộ. Một Android điều phối kết nối, các cặp máy truyền thoại WebRTC trực tiếp. Không phụ thuộc máy chủ ngoài khi vào phòng. Nếu cách nhau ngoài vùng phủ, cần hạ tầng truyền tin khác. Không hứa cự ly theo km hoặc tự chuyển tiếp qua nhiều xe. [17], [18], [19]

> Xem [quy trình thử phòng nội bộ](kiem-chung-dam-thoai-noi-bo.md) để đo khi tắt Internet, khóa màn hình, mất tai nghe và mất máy chủ phòng.

## 03 · Tận dụng dự án Flutter hiện tại

Giữ các màn hình và dịch vụ dùng được trong thư mục Tour. Trước khi thêm chức năng nhóm, cần tách dữ liệu bản đồ khỏi giao diện và kiểm tra lại các giả định của bản mẫu.

| Điểm kiểm tra trong mã | Rủi ro của bản mẫu | Việc cần hoàn thành |
|---|---|---|
| pubspec.yaml và lib/main.dart | Tên bản mẫu gắn với một sản phẩm bên thứ ba. Khai báo gói chưa chứng minh hai nền tảng chạy được. | Dùng tên riêng, kiểm tra hai cấu hình native, khóa phiên bản, kiểm tra giấy phép và lỗ hổng, chạy phân tích tĩnh và build. |
| routing_service.dart | Cấu hình motorbike trả về driving. Tuyến ô tô có thể dẫn xe máy vào đường cấm. | Tách loại xe. Chặn phương án thay thế bằng ô tô. Dùng bộ tuyến kiểm chứng trước khi bật. [01] |
| navigation_screen.dart | Đã có đọc tiếng Việt và chuyển bước khi cách điểm rẽ dưới 25 m. Dễ nhảy bước trên đường song hành hoặc bỏ qua khi GPS trễ. | Khớp theo hướng và quãng đường dọc tuyến. Kiểm tra từng lệnh có đúng tọa độ. Chặn đọc khi ở chế độ lái xe máy. |
| api_config.dart và map_screen.dart | Tải camera trong 5 km quanh điểm hiện tại rồi lọc theo các đỉnh tuyến có thể bỏ sót cả phần sau của chuyến. | Kiểm tra toàn hành lang tuyến, cả đường song hành và điểm giữa hai đỉnh. |
| speed_camera_service.dart | Lỗi mạng và danh sách trống có thể cho cùng kết quả. | Phân biệt dữ liệu sẵn có, chưa tải, lỗi, quá hạn, ngoài vùng phủ. Giữ gói tốt gần nhất. |
| search_panel.dart và geocoding_service.dart | Gọi Nominatim công cộng theo từng phím. Chờ 350 ms vẫn không đáp ứng điều khoản. | Chỉ gửi khi bấm tìm, định danh ứng dụng thật, giới hạn tổng 1 yêu cầu/giây, lưu đệm hoặc chọn dịch vụ cho phép gợi ý. [05] |
| test/services_test.dart | Phép thử mẫu không kiểm tra nghiệp vụ. | Bổ sung hành trình GPS ghi sẵn, lỗi mạng, dữ liệu rỗng và hai tài khoản khác đoàn. |

### Quy tắc khi bắt đầu triển khai

Chụp lại phiên bản mã đang làm, tạo nhánh riêng sau khi có kho Git, chạy thử Android và iOS trước khi chọn SDK. Chỉ thay từng dịch vụ sau khi có ca kiểm thử bảo vệ hành vi cũ. Không phụ thuộc máy chủ OSRM mẫu khi phát hành.

> Đánh giá dựa trên mã đọc ngày 30/12/2026. Một số tệp đã thay đổi trong lúc lập kế hoạch. Cần đối chiếu lại khi bắt đầu triển khai. Chưa biên dịch hoặc chạy trên điện thoại.

## 04 · Chọn bản đồ và tuyến xe máy

Để thử ngay, giữ MapLibre và dùng tuyến do trưởng đoàn chuẩn bị. Trong hai tuần đầu, đánh giá HERE Navigate nếu lấy được quyền dùng thử. Chỉ chuyển SDK sau khi có báo giá, đủ quyền sử dụng và kiểm thử đúng tuyến.

| Phương án | Lợi thế | Điều phải xác minh |
|---|---|---|
| MapLibre và dữ liệu mở | Tận dụng giao diện Flutter. Bản plugin hiện hành hỗ trợ vùng ngoại tuyến trên Android và iOS. Có thể nạp tuyến GPX do nhóm tạo. [04], [06] | Cần nguồn bản đồ cho phép tải vùng. Phải tự xử lý tiến độ và dữ liệu camera. MapLibre tự nó không tính tuyến. |
| HERE SDK Navigate | Tài liệu có tính tuyến và cảnh báo camera ngoại tuyến trên Flutter. Việt Nam nằm trong danh sách hỗ trợ camera. [07], [08], [10] | Cần thỏa thuận riêng. Chế độ scooter chủ yếu dành cho xe nhỏ trong đô thị, tránh đường có tốc độ trên 60 km/h. Kiểm tra đường dài, đèo và cảnh báo thực tế. [09], [11] |
| VIETMAP | API mô tả định tuyến xe máy tại Việt Nam, dữ liệu biển báo và vị trí camera tốc độ. [12] | Hỏi rõ sản phẩm nào trả cảnh báo cho ứng dụng ngoài, SDK hai hệ điều hành, quyền lưu ngoại tuyến, phí và điều kiện hiển thị. |

### Điều kiện để chốt nhà cung cấp

1. **Quyền sử dụng** — Xác nhận bằng văn bản phạm vi lưu trên từng máy, thời hạn, cách cập nhật, bản quyền hiển thị và khả năng chia sẻ tuyến cho thành viên. Không sao chép gói độc quyền giữa các máy.
2. **Đúng loại xe** — Thử ít nhất 20 tuyến tham chiếu gồm đường cấm xe máy, lối vào cao tốc, cầu vượt, đường song hành, quốc lộ và đèo. Đối chiếu đường đi với biển báo đã xác minh. Có một lỗi đi vào đoạn cấm thì chặn phát hành cấu hình đó.
3. **Hoạt động ngoại tuyến** — Tải vùng rồi tắt dữ liệu, đóng và mở lại app. Thử dẫn đường, lệch tuyến, cảnh báo và giọng Việt khi cần. Ghi kết quả riêng cho iOS và Android, từng loại xe.

> **Nếu chưa có hợp đồng** — Bản thử dùng tuyến đã rà soát, có điểm rẽ do trưởng đoàn nhập, bản đồ có quyền tải và báo lệch tuyến. Không tải hàng loạt từ tile.openstreetmap.org. Với OSM, hiển thị ghi công và tuân thủ ODbL. [04], [32]

## 05 · Gói chuyến đi và cảnh báo camera

Mục tiêu là mở lại được chuyến trên đèo sau khi ứng dụng bị đóng. Mọi phụ thuộc cần cho tuyến phải có trên máy từ trước.

### Tải và xác minh trước chuyến

1. Gói gồm mã chuyến, phiên bản, loại xe, đường đi, lệnh rẽ, trạm dừng, điểm hẹn, thông tin liên hệ được đồng ý chia sẻ. Mỗi nguồn bản đồ và camera có ngày cập nhật, phạm vi, hạn sử dụng và quyền lưu riêng.
2. Ước tính dung lượng, kiểm tra chỗ trống, tải tiếp nếu bị ngắt. Kiểm tra toàn vẹn và phiên bản. Với SDK thương mại, dùng cơ chế tải chính thức của SDK. Chỉ thay gói cũ sau khi gói mới đã được xác minh.
3. Phân biệt “Tuyến đã sẵn sàng”, “Thiếu bản đồ nền” và “Chưa có dữ liệu camera”. Mở thử khi không có mạng. Tuyến GPX thiếu lệnh rẽ chỉ cho phép xem đường và điểm hẹn.

### Cách xử lý khi đang đi

Khớp GPS với đoạn đường phù hợp theo hướng, khoảng cách và tiến độ gần nhất. Nếu độ chính xác kém, tạm ngừng đổi bước. Khi lệch tuyến liên tục, báo lệch và giữ tuyến cũ. Chỉ tính lại khi có bộ định tuyến xe máy đã đạt kiểm thử. Nếu không, đề nghị tìm chỗ đỗ an toàn để xem bản đồ.

| Tình huống | Phản hồi của ứng dụng |
|---|---|
| Camera đã xác minh phía trước | Ưu tiên sự kiện SDK. Với dữ liệu được phép xử lý, lọc theo đường, chiều và khoảng cách dọc tuyến. Báo một lần khi đến gần, xóa khi đã qua. |
| Giao lộ, đường song hành, mất GPS | Không khẳng định điểm nằm trên làn đang đi nếu độ tin cậy thấp. Không phát lặp khi đứng yên hoặc GPS dao động. |
| Tốc độ và độ mới | Chỉ hiện giới hạn có nguồn cho đúng loại xe. Không cộng mặc định 5 km/h. Ghi “Chưa có dữ liệu” nếu thiếu, không suy ra đoạn đường không có camera. |
| Tra cứu vi phạm | Tách khỏi cảnh báo trên đường. Khi đã đỗ, người dùng có thể mở VNeTraffic hoặc trang chính thức của CSGT. Không thu biển số cho bản thử. [13] |

> **Giới hạn công bố** — HERE liệt kê Việt Nam trong vùng hỗ trợ. Ở nhiều nước, dữ liệu chủ yếu gồm camera cố định. SDK không cho biết camera đang bật hay tắt. Cần đo độ phủ trên từng tuyến khi ngoại tuyến. Không hứa bao phủ mọi camera AI hoặc đèn đỏ. Không lấy dữ liệu từ màn hình của app khác. [10]

## 06 · Phòng thoại, tai nghe và nhạc

Mỗi đoàn có một phòng riêng. Người đủ điều kiện chủ động tham gia, nghe trước và nhấn giữ để nói. Tránh mở mic cả đoàn vì tiếng gió, hao pin và nguy cơ phát âm thanh riêng tư.

### Hai chế độ độc lập với vai trò trưởng đoàn

- **Lái xe máy tại Việt Nam** — Chỉ hiện hướng rẽ và cảnh báo trực quan. Dừng thu, phát thoại, nhạc và đọc chỉ dẫn của Tour. Không tự mở lại khi tốc độ về 0 ở đèn đỏ. Người lái chỉ chuyển chế độ khi đã đỗ hợp lệ. [01], [02]
- **Ngồi sau hoặc đã đỗ** — Kiểm tra tai nghe, xin quyền mic khi cần và cho phép nghe mà không nói. Nhấn giữ để nói trong phiên đã mở, thả tay hoặc gián đoạn là tắt mic. Có nút rời phòng rõ ràng.

### Một bộ điều phối âm thanh trên mỗi máy

| Sự kiện | Cách ứng dụng xử lý |
|---|---|
| Cuộc gọi điện thoại, rút tai nghe | Ngừng thu và phát, trả quyền âm thanh cho hệ điều hành. Không tự chuyển cuộc trò chuyện ra loa ngoài. Chờ người dùng xác nhận trước khi mở mic lại. |
| Đến lượt nói | Máy chủ cấp quyền phát mic cho một người tối đa 20 giây. Hết hạn hoặc đứt mạng thì thu hồi lượt. Hiển thị người đang nói và người chờ. Đo độ trễ từ lúc nhấn đến lúc được nói. |
| Nhắc rẽ và thoại đến cùng lúc | Giảm hoặc dừng nhạc. Giữ hướng rẽ trên màn hình, ưu tiên thoại đang diễn ra, chỉ đọc lệnh còn hiệu lực sau đó. Không phát lệnh rẽ đã qua. |
| Muốn nghe nhạc | Bản đầu chọn tệp hợp lệ trên máy, có danh sách và tiếp tục đúng vị trí. Chỉ tự phát lại nếu trước đó đang phát và người dùng chưa bấm dừng. |
| Muốn nghe cùng bài | Bản sau thử chia sẻ danh sách và mốc phát cho tệp mà mỗi người có quyền nghe. Không chuyển nhạc qua máy chủ thoại. Không trộn luồng Spotify với thoại. [22] |

### Điều phải thử trên máy thật

Bluetooth có thể chuyển từ A2DP sang HFP khi bật mic, khiến nhạc ngắt hoặc giảm chất lượng. Trên iOS cấu hình phiên âm thanh đúng mục đích. Trên Android khởi động dịch vụ mic khi app còn hiển thị và đã được cấp quyền. Tách thử cuộc gọi đang mở khỏi đánh thức ứng dụng để nhận thoại mới. [20], [21], [23], [24]

> Nút tai nghe tùy mẫu thiết bị. Nếu nút không đáng tin cậy, giữ chức năng nhấn nói trong ứng dụng cho người ngồi sau hoặc khi đã đỗ. Không cam kết mọi tai nghe điều khiển được phòng.

## 07 · Một ứng dụng, một máy chủ chung

Chọn Flutter cho ứng dụng di động và ASP.NET Core cho máy chủ điều phối. LiveKit chuyển tiếp âm thanh bằng WebRTC. Bản thử chạy các thành phần máy chủ trên cùng một máy ảo Linux. [14], [15]

### Phân chia trách nhiệm

| Thành phần | Vai trò và ranh giới |
|---|---|
| Flutter và SQLite | Giao diện tiếng Việt, vai trò, bản đồ, tiến độ tuyến, hàng đợi, phiên thoại và nhạc. Lưu gói chuyến độc lập với tài khoản đang trực tuyến. |
| Swift và Kotlin | Chỉ nối chức năng đặc thù qua plugin hoặc platform channel khi cần. Quản lý Bluetooth, gián đoạn, GPS nền và quyền hệ điều hành. [25] |
| ASP.NET Core và PostgreSQL | Một ứng dụng máy chủ quản lý thành viên, chuyến, cấp quyền thoại và đồng bộ. REST cho thao tác cần xác nhận, WebSocket cho vị trí và trạng thái trực tiếp. |
| LiveKit SFU và TURN | SFU chuyển luồng mic đến người nghe. Cấu hình UDP, TLS và đường dự phòng TURN khi mạng chặn kết nối trực tiếp. Không chuyển gói âm thanh qua REST. [15] |
| Dữ liệu bản đồ | Ứng dụng tải vùng qua SDK hoặc nguồn có giấy phép. Máy chủ chỉ lưu thông tin và tuyến có quyền lưu, không sao chép kho bản đồ của nhà cung cấp. |

### Cấu trúc đề xuất, giữ nguyên gốc Flutter

- **lib/features/** chia theo tour, map, navigation, intercom, music và offline. Mỗi tính năng tách giao diện khỏi quy tắc nghiệp vụ.
- **lib/services/** đặt lớp kết nối bản đồ, vị trí, lưu trữ, mạng và âm thanh. Thay nhà cung cấp qua giao diện thống nhất. **test/** chứa hành trình mẫu và bộ kiểm thử.
- **server/** chứa API, nghiệp vụ, cơ sở dữ liệu, migrations và kiểm thử tích hợp. **infra/** giữ cấu hình Docker Compose và hướng dẫn phục hồi. **docs/** chứa quyết định và biên bản thử.

> Một máy chủ giảm công vận hành ban đầu nhưng là điểm lỗi chung. Khi máy chủ ngừng, bản đồ đã tải vẫn mở. Chỉ tách máy chủ thoại khi đo thấy nghẽn băng thông, CPU hoặc độ trễ.

## 08 · Hợp đồng dữ liệu và đồng bộ

Mục tiêu chính là không để mất hoặc nhân đôi thao tác sau một đoạn đường chập chờn. Tin đến muộn phải mang đúng thời điểm và đúng phiên bản của chuyến.

### Các thao tác tối thiểu

| Giao diện | Quy ước |
|---|---|
| POST /v1/trips | Tạo chuyến và trưởng đoàn trong cùng giao dịch. Trả mã chuyến, thời điểm hết hạn và phiên bản đầu. |
| POST /v1/trips/{id}/join | Đổi mã mời lấy yêu cầu gia nhập. Chống đoán mã, trùng người và vượt số chỗ. Trưởng đoàn duyệt trước khi nhận dữ liệu riêng. |
| GET /v1/trips/{id}/snapshot | Trả danh sách thành viên, trạm, phiên bản tuyến, thời điểm cập nhật và số thứ tự sự kiện cuối. Hỗ trợ kiểm tra phiên bản bằng ETag. |
| PUT /v1/trips/{id}/route | Chỉ người có quyền sửa. Yêu cầu phiên bản gốc bằng If-Match. Trả 412 khi xung đột. Tạo bản mới ở trạng thái chờ xác nhận. |
| POST /v1/trips/{id}/voice-token | Kiểm tra tư cách thành viên và chế độ sử dụng, chỉ cấp quyền cần thiết cho phòng hiện hành. Không cấp quyền quản trị cho điện thoại. |
| POST /v1/trips/{id}/events | Nhận điểm danh, yêu cầu dừng và xác nhận tuyến. Khóa duy nhất theo chuyến, người gửi và mã sự kiện. Gửi lại trả cùng kết quả. |
| WSS /v1/live | Sau xác thực, nhận vị trí và trạng thái thoại theo đoàn. Kiểm tra quyền khi gia nhập và khi gửi. Tách kênh này khỏi âm thanh. |

### Quy tắc khi mất mạng

1. **Lưu cục bộ** — SQLite lưu bản tuyến và sự kiện chưa xác nhận trong cùng giao dịch khi cần. Mỗi sự kiện có mã duy nhất, giờ tạo, hạn gửi, phiên bản tuyến và người gửi.
2. **Kết nối lại** — Thử lại với khoảng chờ tăng dần có độ trễ ngẫu nhiên. Xác thực lại trước, lấy bản mới nhất, so sánh lượt đồng bộ rồi mới gửi các mục còn hợp lệ. Lỗi quyền thì dừng và thông báo.
3. **Chống phát lại sai** — Giữ điểm danh kèm giờ thực, bỏ yêu cầu dừng đã quá 2 phút. Không xếp hàng mic, vị trí cũ hoặc thông báo khẩn. Tuyến bị xung đột cần trưởng đoàn xử lý khi đã đỗ.

> “Đã lưu trên máy”, “Máy chủ đã nhận” và “Thành viên đã xác nhận” là ba trạng thái khác nhau. Chỉ trạng thái cuối cho biết một người đã phản hồi.

## 09 · Riêng tư và quyền truy cập

Một người có thể dùng GPS để theo tuyến riêng mà không đưa vị trí của mình lên bản đồ đoàn. Tách hai lựa chọn ngay lần đầu và giải thích ai nhìn thấy gì, trong bao lâu. [03]

### Dữ liệu tối thiểu cho bản thử

| Dữ liệu | Cách dùng | Thời hạn đề xuất |
|---|---|---|
| Thành viên và vai trò | Biệt danh, mã thành viên, quyền theo chuyến. Không yêu cầu biển số hoặc danh bạ. | Xóa thông tin chuyến ở máy chủ sau 24 giờ kể từ khi đóng nếu không có lý do hợp lệ để giữ. |
| Vị trí trực tiếp | Tắt mặc định. Chỉ gửi khi đã đồng ý. Giữ điểm mới nhất trong bộ nhớ, không ghi lịch sử hành trình hoặc tọa độ vào nhật ký. | Ẩn ngay khi tắt trên máy. Máy chủ xóa khi nhận lệnh, sau tối đa 5 phút mất cập nhật hoặc khi đóng phòng. |
| Gói bản đồ, điểm hẹn | Lưu riêng cho ứng dụng. Phần dữ liệu cá nhân cần được bảo vệ bằng khóa hệ thống. | Xóa thủ công được. Mặc định dọn gói sau 24 giờ kể từ cuối chuyến, tuân thủ hạn giấy phép ngắn hơn. |
| Thoại và nhạc | Chuyển tiếp mic theo thời gian thực, nhạc đọc tại máy. | Không ghi âm, không tải tệp nhạc lên máy chủ. |

### Bảo vệ phòng khi có sự cố

- **Mời và thu hồi** — Mã mời ngẫu nhiên, thời hạn ngắn, có thể khóa. Thu hồi quyền API và ngắt phiên trực tiếp khi bị loại. Với LiveKit tự quản, vé cũ có thể vẫn dùng được đến khi hết hạn. Dùng vé ngắn hạn và chuyển các thành viên hợp lệ sang phòng mới nếu cần cô lập ngay. [16]
- **Hạ tầng** — Dùng HTTPS, WSS và truyền media có mã hóa. Không quảng bá mã hóa đầu cuối nếu chưa cấu hình và kiểm thử phân phối khóa. Cất bí mật máy chủ ngoài ứng dụng. Lọc nhật ký, sao lưu có mã hóa và diễn tập phục hồi. [26]
- **Quyền người dùng** — Không xin cùng lúc GPS, mic, camera quét QR và Wi-Fi nội bộ. Có nhập mã bằng tay, nghe không mic, bản đồ tĩnh nếu từ chối GPS. Ngừng cập nhật nền khi rời chuyến hoặc hết hạn.

> Trước khi phát hành, rà soát thông báo dữ liệu, luồng rút đồng ý và xóa tài khoản, nơi xử lý dữ liệu, thời hạn bản sao lưu và nghĩa vụ với từng nhà cung cấp. Các mốc lưu ở trên là lựa chọn thiết kế.

## 10 · Lộ trình 16 tuần

Ước lượng cho một người làm toàn thời gian, có thiết bị thử và máy Mac hoặc CI macOS. Mục tiêu ở tuần 16 là bản thử kín đi được một chuyến thật. Thời gian duyệt cửa hàng và đàm phán giấy phép tính riêng.

| Tuần | Hạng mục ưu tiên | Điều kiện chuyển giai đoạn |
|---|---|---|
| 1–2 | Chạy bản mẫu trên hai nền tảng. Thử bản đồ ngoại tuyến, phòng thoại 4 máy, Wi-Fi không Internet. Lấy báo giá. | Có biên bản đo, quyết định nguồn bản đồ và giới hạn của thoại nội bộ. Nếu chậm giấy phép, đi bằng tuyến chuẩn bị sẵn. |
| 3–4 | Tạo chuyến, mời QR, duyệt, phân vai, đóng phòng. Dựng API, cơ sở dữ liệu, bản dựng tự động. | Hai đoàn độc lập, mã hết hạn bị từ chối, không xem chéo chuyến. Cài được bản thử lên cả hai hệ điều hành. |
| 5–6 | Tạo tuyến, trạm nghỉ, tải vùng, kiểm tra dung lượng, lưu phiên bản, khởi động nguội. | Tắt mạng và mở lại vẫn có tuyến, lệnh rẽ đã chuẩn bị và điểm tập kết. Thử tệp lỗi và hết bộ nhớ. |
| 7–8 | GPS, chuyển bước, cảnh báo lệch, camera và hiển thị khi lái. | Qua bộ hành trình chuẩn. Công bố đúng phạm vi camera đã xác minh. Không mở tính lại tuyến nếu chưa đủ điều kiện. |
| 9–10 | Phòng LiveKit, nhấn nói, ngắt tai nghe, khóa màn hình, nhạc cá nhân và nhắc rẽ. | Bốn máy thật nghe rõ, không tự bật mic hoặc phát loa ngoài khi gián đoạn. Chế độ lái im lặng. |
| 11–12 | Vị trí tự nguyện, điểm danh, báo cần dừng, đồng bộ khi có sóng, quản lý quyền. | Mất mạng giữa chuyến không làm đổi điểm hẹn âm thầm. Không nhân đôi điểm danh. Tắt chia sẻ có hiệu lực. |
| 13–14 | Thử tải, phục hồi, tối ưu pin và sửa lỗi. Kiểm tra dữ liệu bản đồ, quyền riêng tư và nội dung cửa hàng. | Đạt điều kiện ở mục 11. Kiểm tra phục hồi sau khi máy chủ khởi động lại. Chốt danh sách máy và tính năng hỗ trợ. |
| 15–16 | Thử kín với 4 người, sau đó tối đa 12 người. Một chuyến ngắn và một chuyến có vùng mất sóng. | Kiểm đủ người ở mỗi trạm, lập báo cáo lỗi, chặn mở rộng nếu có lỗi tuyến cấm, mất riêng tư hoặc dữ liệu sai. |

> **Nếu trễ tiến độ** — Lùi nghe nhạc đồng bộ, thao tác bằng nút tai nghe, tính lại tuyến ngoại tuyến và phòng nội bộ nâng cao. Giữ ưu tiên cho tuyến đã tải, điểm hẹn, thoại trực tuyến và quyền riêng tư.

## 11 · Tiêu chí nghiệm thu

Các ngưỡng sau là mục tiêu để quyết định có mở thử rộng hơn. Đo riêng từng máy, từng phiên bản hệ điều hành và từng loại mạng. Không dùng dữ liệu mô phỏng để khẳng định chất lượng ngoài đường.

| Nhóm kiểm thử | Thiết lập và ngưỡng đề xuất |
|---|---|
| Mở tuyến khi mất mạng | Hai iPhone và hai Android khác hãng. Mỗi máy mở lại 5 lần sau khi tắt mạng. Yêu cầu 20/20 lần có bản đồ vùng đã tải, điểm hẹn và tuyến đúng phiên bản trong 10 giây. |
| Xe máy và GPS | 20 tuyến tham chiếu, gồm cao tốc, cấm rẽ, cầu vượt, hầm và hai đường sát nhau. Không đưa vào đoạn cấm trong bộ thử. Khi GPS sai lớn, không tự nhảy qua ngã rẽ. |
| Camera | Phát lại 30 lượt tiếp cận có dữ liệu đã biết và 20 lượt đi ngược hoặc song hành. Mục tiêu báo đúng ít nhất 29/30, sai tối đa 1/20, không báo lặp. Đo riêng tỷ lệ các điểm thực có mặt trong dữ liệu. |
| Thoại Internet | 4 máy thật, sau đó 12 kết nối. Đo 100 âm thử trên mạng ổn định. Mục tiêu 95% có trễ một chiều ≤ 500 ms. Thử mất gói và chuyển Wi-Fi sang 4G. Ghi riêng thời gian xin lượt nói. |
| Thoại Wi-Fi nội bộ | 9/10 lượt vào phòng trong 10 giây, khóa màn hình 30 phút, mất chủ phòng phải báo trong 10 giây. Thử riêng phiên đã mở và nhận thoại mới. Nếu chỉ đạt khi app đang mở, giới hạn rõ tính năng đó. |
| Pin, nhiệt, tai nghe | Đo ít nhất 2 giờ, ghi pin mỗi 15 phút ở cùng độ sáng. Mục tiêu ban đầu ≤ 15% pin/giờ khi dẫn đường sáng màn hình. So sánh riêng ca khóa màn hình, nhạc và thoại. Không có cuộc gọi làm mic tự bật. |
| Đồng bộ và quyền | 30 lần rớt mạng, gửi trùng, lệch đồng hồ, đổi tuyến, hết quyền và bị loại. Không lộ vị trí khác đoàn, không nhắc cũ, không báo sai đã nhận. |

### Cách thu thập bằng chứng

- Kiểm thử tự động quy tắc âm thanh, tính khoảng cách, chống lặp, hết hạn và quyền. Kiểm thử API với PostgreSQL thật, kiểm tra hợp đồng REST và sự kiện thời gian thực mỗi lần thay đổi.
- Thử máy thật tại chỗ trước. Khi đi thực địa, người ngồi sau ghi lỗi. Lưu số đo, phiên bản ứng dụng, điều kiện mạng và mã ca thử. Loại thông tin cá nhân khỏi báo cáo.

## 12 · Chi phí và phát hành

Dùng một máy ảo cho bản thử, theo dõi chi phí trên mỗi giờ thoại và mỗi chuyến đã tải bản đồ. Chi phí bản đồ có thể quyết định việc mở rộng sản phẩm.

| Khoản | Cách lập ngân sách |
|---|---|
| Máy chủ, tên miền và sao lưu | Đặt trần thử nghiệm 20–50 USD/tháng cho hạ tầng. Đây là mức dự trù, cần kiểm tra băng thông ra, IPv4 công cộng, UDP và vùng đặt máy trước khi thuê. |
| Phát hành iOS | Apple Developer Program niêm yết 99 USD/năm, có thể khác theo khu vực. Cần máy Mac hoặc CI macOS có Xcode để ký và tạo bản iOS. [27], [28] |
| Phát hành Android | APK ký số dùng để thử trực tiếp, AAB dùng cho Google Play. Tài khoản nhà phát triển Google Play có phí đăng ký 25 USD một lần. [29], [30] |
| Bản đồ và camera | Xin báo giá theo lượt, số người dùng, tải vùng, dung lượng, thời hạn ngoại tuyến và quyền phát hành. Không tính bằng 0 khi chưa có xác nhận. [11], [12] |
| Thiết bị và nhân lực | Dự kiến mượn bốn điện thoại và hai loại tai nghe. Chưa tính công phát triển, Mac/CI, thiết bị phải mua, thuế hoặc phí vượt mức. |

**Ngân sách cho 4 tháng** — Nếu mở mới cả hai tài khoản và dùng hạ tầng ở mức trên thì dự trù 204–324 USD trước các khoản chưa xác định. Nếu đã có tài khoản, chỉ cộng phần cần gia hạn hoặc phát sinh.

### Ước lượng lưu lượng thoại

Một người phát liên tục ở 32 kbit/s, chín người nghe. Máy chủ gửi ra khoảng 32 × 9 × 3.600 / 8 = 129.600 kB, tương đương 129,6 MB mỗi giờ. Mười giờ là 1,296 GB. Đây chỉ là âm thanh, chưa cộng tiêu đề gói tin, truyền lại, chuyển tiếp, vị trí và bản đồ. Đo lưu lượng thực trước khi chọn gói máy chủ.

### Phát hành theo thứ tự

1. CI kiểm tra định dạng, phân tích tĩnh, kiểm thử, khóa phiên bản và quét phụ thuộc. Giữ khóa ký trong kho bí mật. Dùng môi trường thử riêng, phát APK nội bộ và TestFlight.
2. Chuẩn bị chính sách riêng tư, mô tả quyền nền, tài khoản duyệt và hướng dẫn thử khi mất mạng. Nếu dùng tài khoản Play cá nhân tạo sau 13/11/2023, dự trù tối thiểu 12 người tham gia thử kín liên tục 14 ngày trước khi xin quyền phát hành. [31]
3. Phát hành từng nhóm nhỏ. Có cờ tắt riêng nhà cung cấp camera hoặc thoại khi lỗi. Giữ phiên bản API tương thích với ứng dụng đã cài và gói chuyến đã tải.

## 13 · Mười ngày đầu tiên

Cuối tuần thứ hai cần có bằng chứng để quyết định nên đầu tư vào tính năng nào. Một hành trình có thể mở lại khi mất sóng và một cuộc gọi thật giữa iPhone với Android là hai kết quả quan trọng nhất.

| Ngày | Việc làm | Bằng chứng cần giữ |
|---|---|---|
| 1–2 | Kiểm kê phiên bản mã, tạo bản dựng Android và iOS. Gửi yêu cầu báo giá khi được ủy quyền. Chuẩn bị thiết bị và dữ liệu thử. | Danh sách lỗi chặn build, phiên bản công cụ, clip hoặc ảnh hai máy mở được cùng một tuyến. |
| 3–4 | Nạp một tuyến xe máy có ba trạm. Tải vùng hợp lệ, tắt mạng và mở lại. Thử lệch, thiếu giọng Việt, thiếu vùng và tải bị ngắt. | Kích thước gói, thời gian tải, thời gian mở lại, kết quả rẽ và camera theo từng máy. |
| 5–6 | Dựng một phòng LiveKit có cấp vé theo thành viên. Thử hai rồi bốn máy. Thử rút tai nghe, nhận cuộc gọi và khóa màn hình. | Độ trễ, thời gian vào phòng, mức giảm chất lượng nhạc và trạng thái mic sau gián đoạn. |
| 7–8 | Ngắt đường Internet của router và tắt dữ liệu di động. Chạy bài thử thoại nội bộ. Thử mất chủ phòng và có mạng trở lại. | Bảng đạt hoặc không đạt cho từng cặp thiết bị. Nếu chưa ổn, tách khỏi phạm vi ra mắt. |
| 9–10 | Đối chiếu báo giá, giấy phép, kết quả máy thật. Chọn dịch vụ bản đồ, chốt cam kết và cập nhật kế hoạch 14 tuần tiếp. | Quyết định nhà cung cấp hoặc tuyến chuẩn bị sẵn. Danh sách tính năng bật, thử giới hạn và tạm hoãn. |

### Ba hướng mở rộng sau chuyến thử

1. **Đỡ lạc đoàn** — Ghép cặp bạn đồng hành, hiển thị độ trễ so với điểm hẹn, nhắc chốt đoàn khi có người chưa đến. Chỉ dùng dữ liệu người đó đồng ý chia sẻ.
2. **Chuẩn bị tour dễ hơn** — Nhập và xuất GPX có quyền sử dụng, ước lượng khoảng cách giữa các trạm xăng, chia chi phí và lưu danh sách đồ cần mang ngay cả khi mất sóng.
3. **Giao tiếp khi không có Internet** — Nếu nhóm thực sự cần liên lạc ngoài tầm Wi-Fi, đánh giá thiết bị truyền tin chuyên dụng có giao diện tích hợp, kiểm tra quy định và thử thực địa trước khi chọn mua.

> **Khuyến nghị** — Chốt bản thử dựa trên ba câu hỏi. Cả nhóm có mở đúng tuyến sau khi mất sóng không? Có biết ai đã đến điểm hẹn không? Thoại và nhạc có dừng đúng lúc, đúng người không?

## 14 · Tài liệu đối chiếu

Chọn số nguồn để mở trang gốc. Đối chiếu lại phí, điều kiện cấp phép và chính sách nền tảng trước ngày phát hành.

- [01] Quốc hội · Luật Trật tự, an toàn giao thông đường bộ, Điều 25 và 33
- [02] Bộ Công an · Quy định sử dụng thiết bị âm thanh khi lái xe máy
- [03] Cổng thông tin Chính phủ · Luật Bảo vệ dữ liệu cá nhân, Điều 31
- [04] OpenStreetMap · Ghi công và giấy phép dữ liệu ODbL
- [05] OSMF · Giới hạn sử dụng Nominatim công cộng
- [06] MapLibre GL · Khả năng tải vùng trên Flutter
- [07] HERE · Tính năng theo phiên bản SDK Flutter và chế độ ngoại tuyến
- [08] HERE · Tải bản đồ và tính tuyến với OfflineRoutingEngine
- [09] HERE · Các hạn chế của cấu hình scooter
- [10] HERE · Cảnh báo và danh sách quốc gia có dữ liệu camera
- [11] HERE · Quy trình đăng ký SDK Navigate
- [12] VIETMAP · API bản đồ Việt Nam, loại xe và dữ liệu giao thông
- [13] Bộ Công an · Các kênh tra cứu vi phạm giao thông chính thức
- [14] LiveKit · Các nền tảng có SDK, bao gồm Flutter
- [15] LiveKit · Triển khai máy ảo, Docker Compose và TURN/TLS
- [16] LiveKit · Vòng đời và giới hạn thu hồi vé tự quản
- [17] Android · Wi-Fi nội bộ không cần Internet
- [18] WebRTC · Kết nối trực tiếp, ICE và trao đổi thông tin phiên
- [19] Google Nearby · Kết nối gần giữa Android và iOS
- [20] Apple Developer Forums · Âm thanh Bluetooth A2DP và HFP
- [21] Android · Dịch vụ chạy nền có thông báo cho mic và vị trí
- [22] Spotify · Chính sách phát và phối trộn nội dung
- [23] Apple · Nhận và phát thoại với Push to Talk
- [24] LiveKit Flutter · Cấu hình micro và âm thanh nền
- [25] Flutter · Kết nối mã Dart với Swift và Kotlin
- [26] LiveKit · Mã hóa đầu cuối và quản lý khóa
- [27] Flutter · Xcode, ký ứng dụng iOS và TestFlight
- [28] Apple · Phí chương trình nhà phát triển
- [29] Flutter · Tạo và ký APK, AAB cho Android
- [30] Google Play · Điều kiện và phí tài khoản nhà phát triển
- [31] Google Play · Thử nghiệm kín cho tài khoản cá nhân mới
- [32] OSMF · Quy định tải trước và dùng ngoại tuyến máy chủ bản đồ

[01]: https://datafiles.chinhphu.vn/cpp/files/vbpq/2026/3/55-vbhn-vpqh.pdf#page=24
[02]: https://xaydungchinhsach.chinhphu.vn/muc-phat-nguoi-dang-dieu-khien-xe-mo-to-xe-gan-may-su-dung-thiet-bi-am-thanh-tru-thiet-bi-tro-thinh-11926033005294129.htm
[03]: https://xaydungchinhsach.chinhphu.vn/quy-dinh-bao-ve-du-lieu-ca-nhan-doi-voi-du-lieu-vi-tri-ca-nhan-du-lieu-sinh-trac-hoc-119250730155653784.htm
[04]: https://www.openstreetmap.org/copyright
[05]: https://operations.osmfoundation.org/policies/nominatim/
[06]: https://pub.dev/packages/maplibre_gl
[07]: https://docs.here.com/here-sdk/docs/flutter-introduction-feature-list
[08]: https://docs.here.com/here-sdk/docs/flutter-offline-maps
[09]: https://docs.here.com/here-sdk/docs/flutter-routing-options
[10]: https://docs.here.com/here-sdk/docs/flutter-navigation-warners#coverage-for-safety-cameras
[11]: https://docs.here.com/here-sdk/docs/flutter-get-started
[12]: https://maps.vietmap.vn/docs/vi/map-api/overview/
[13]: https://bocongan.gov.vn/bai-viet/canh-bao-thu-doan-gia-danh-co-quan-cong-an-gui-tin-nhan-phat-nguoi-kem-duong-link-gia-mao-de-lua-dao-chiem-doat-tai-san-1788945012
[14]: https://docs.livekit.io/transport/sdk-platforms/
[15]: https://docs.livekit.io/transport/self-hosting/vm/
[16]: https://docs.livekit.io/frontends/reference/tokens-grants/
[17]: https://developer.android.com/develop/connectivity/wifi/localonlyhotspot
[18]: https://webrtc.org/getting-started/peer-connections
[19]: https://developers.google.com/nearby
[20]: https://developer.apple.com/forums/thread/804205
[21]: https://developer.android.com/develop/background-work/services/fgs/service-types
[22]: https://developer.spotify.com/policy
[23]: https://developer.apple.com/documentation/pushtotalk/creating-a-push-to-talk-app/
[24]: https://github.com/livekit/client-sdk-flutter/blob/main/README.md
[25]: https://docs.flutter.dev/platform-integration/platform-channels
[26]: https://docs.livekit.io/transport/encryption/
[27]: https://docs.flutter.dev/deployment/ios
[28]: https://developer.apple.com/programs/enroll/
[29]: https://docs.flutter.dev/deployment/android
[30]: https://support.google.com/googleplay/android-developer/answer/6112435?hl=en
[31]: https://support.google.com/googleplay/android-developer/answer/14151465?hl=en
[32]: https://operations.osmfoundation.org/policies/tiles/
