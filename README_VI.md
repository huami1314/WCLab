<p align="center">
  <img src="Sources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="WCLab" width="112" height="112">
</p>

<h1 align="center">WCLab</h1>

[![Version](https://img.shields.io/badge/version-2.0.3-07C160)](https://github.com/huami1314/WCLab/releases/latest)
[![Platform](https://img.shields.io/badge/iOS-15.0%20%E2%80%93%2027.4%20beta-black?logo=apple)](#tương-thích)
[![SwiftUI](https://img.shields.io/badge/Swift-SwiftUI-orange?logo=swift)](https://github.com/huami1314/WCLab)
[![License](https://img.shields.io/badge/license-GPLv3-blue)](LICENSE)

[简体中文](README.md) · [English](README_EN.md) · [繁體中文](README_ZH-HANT.md) · **Tiếng Việt**

Phòng thí nghiệm WeChat: bật/tắt trực tiếp các cờ thử nghiệm của WeChat trên iPhone. Không inject, không ký lại WeChat, không cần jailbreak — chỉ sửa bộ nhớ đệm thử nghiệm cục bộ của WeChat. Phát triển bởi [huami1314](https://github.com/huami1314).

## Tính năng

| Mục | Mô tả |
| --- | --- |
| Thử nghiệm tuyển chọn | Liquid Glass, nút tìm kiếm ở trang chủ, nhấn đúp chưa đọc, album nửa màn hình, xếp ảnh, giao diện trang cá nhân Moments… bật/tắt theo danh mục |
| Danh mục từ xa | Danh mục và tính năng lấy từ `WCLabFeatures.json` của [WCABTestConfig](https://github.com/huami1314/WCABTestConfig/releases/tag/wclab), tự đồng bộ khi khởi động; dùng danh mục tích hợp khi không có mạng |
| Nhập cấu hình gray | Nhập cấu hình mã hoá WCCC, Base64 hoặc JSON thuần, kể cả chia sẻ từ app khác; xuất cấu hình hiện tại; loại trừ từng tính năng khi ghi hàng loạt |
| Giá trị key | Xem, tìm, thêm, sửa và khôi phục toàn bộ key thử nghiệm của tài khoản hiện tại |
| Sao lưu | Tự sao lưu trước mỗi lần ghi, giữ tối đa 15 bản; sao lưu, khôi phục, xoá thủ công |
| Cập nhật nóng | Xem phiên bản cập nhật nóng của WeChat, sao lưu, khôi phục, xoá |
| Đa bản & đa tài khoản | Mỗi bản có vùng chứa riêng, có thể chuyển; ghi cho tất cả tài khoản hoặc chỉ một |
| Chuỗi khai thác | hotd0g (mặc định, không cần App Group) / worse_query, có thể chuyển, cái còn lại dùng làm dự phòng |

Một tính năng thường cần nhiều key, nên khi bật/tắt sẽ ghi và khôi phục cả nhóm. Tắt công tắc sẽ trả về trạng thái trước lần sửa đầu tiên, các key vốn không có sẽ bị xoá.

Hãy thoát hẳn WeChat trước khi ghi rồi mở lại. WeChat có thể ghi đè bảng thử nghiệm trong bộ nhớ khi khởi động, nên mặc định bật "khoá bộ nhớ đệm sau khi ghi". Khi tính năng đã chạy, hãy mở khoá để WeChat đồng bộ lại bình thường.

## Chuỗi khai thác

Bản sideload có hai chuỗi, chuyển trong **Giới thiệu → Cài đặt hộp cát → Chuỗi khai thác**. **Mặc định là hotd0g**, chuỗi còn lại vẫn được thử làm dự phòng.

| Chuỗi | Cơ chế | Cần App Group | Phạm vi |
| --- | --- | --- | --- |
| `hotd0g` (mặc định) | Nhờ `siriactionsd` phân giải một bookmark File Provider giả rồi dùng sandbox extension nó cấp | Không | `/private/var/mobile/{Containers,Media}` — nơi chứa vùng chứa WeChat |
| `worse_query` | Vùng chứa App Group + symlink `Library/Caches` + truy vấn vùng chứa | Có, một group khả dụng | Vùng chứa và một số đường dẫn hệ thống; đã bị vá từ iOS 27.3 beta 2 |

hotd0g không cần App Group nên **chứng chỉ tự ký không có group vẫn dùng được**; đổi lại nó khởi tạo qua bookmark File Provider của iCloud Drive, nên iCloud Drive phải dùng được trên máy. `worse_query` cần ít nhất một App Group khả dụng trong chữ ký; nếu công cụ ký ghi đè group, hãy đặt thủ công trong **Giới thiệu → Cài đặt hộp cát → App Group**.

Khi cả hai đều thất bại, lý do của từng chuỗi được ghi rõ, và **Giới thiệu → Cài đặt hộp cát → Chạy tự kiểm tra hộp cát** hiển thị từng lần thử.

## Tương thích

Bản thân hotd0g hỗ trợ **iOS 15.0 – 27.3 RC** (theo tài liệu upstream) và cũng hoạt động trên iOS 27.3.1 và 27.4 beta 1, nhưng app này yêu cầu **iOS 16.0 trở lên** (dùng NavigationStack và các API iOS 16 khác), nên không cài được trên iOS 15. Đã kiểm chứng trên iOS 27.0.1 và 27.3.1. `worse_query` dùng được đến iOS 27.3 beta 2 và cần alt flags trên iOS 26.x. Việc có truy cập được vùng chứa WeChat hay không lấy theo kết quả **Giới thiệu → Cài đặt hộp cát → Chạy tự kiểm tra hộp cát**.

Nếu khi ký báo profile không cho phép một group, hãy xoá dòng đó trong `WCLab.entitlements` — hotd0g vẫn chạy mà không cần group, và app không còn nhúng sẵn tên group nào.

Người dùng TrollStore cài thẳng `.tipa`. Bản này được ldid ký giả với `com.apple.private.security.no-sandbox` (giữ vùng chứa riêng, bỏ hộp cát) và `AppDataContainers`, nên tiến trình đọc/ghi trực tiếp vùng chứa WeChat mà không cần khai thác, không phụ thuộc phiên bản iOS (miễn cài được TrollStore), tối thiểu iOS 16.0. Tự kiểm tra hộp cát sẽ hiện `direct: ok`.

## Tải về

Tải `.ipa` cho sideload hoặc `.tipa` cho TrollStore tại [Releases](https://github.com/huami1314/WCLab/releases/latest). Bản dựng của commit mới nhất cũng có trong [Actions](https://github.com/huami1314/WCLab/actions).

## Định dạng danh mục từ xa

```json
{
  "timestamp": 1796546374,
  "categories": [
    { "id": "moments", "title": "Moments", "symbol": "camera.aperture" }
  ],
  "features": [
    {
      "id": "moments_flutter_user_page",
      "title": "Giao diện trang cá nhân Moments",
      "desc": "Trang cá nhân Flutter mới: tab năm/tháng/ngày và lối vào album",
      "category": "moments",
      "keys": [
        { "key": "clicfg_moments_flutter_user_page", "value": "1" },
        { "key": "clicfg_moments_jump_to_self_page", "value": "1" }
      ]
    }
  ]
}
```

`symbol` là tên SF Symbols. `category` là `id` của danh mục; để trống hoặc không tìm thấy thì tính năng vào danh mục cuối. Đồng bộ từ xa chỉ ghi các key có trong danh mục, không đụng tới thử nghiệm khác. Danh mục tích hợp nằm ở [Sources/Resources/WCLabFeatures.json](Sources/Resources/WCLabFeatures.json).

## Build

Cần Xcode, [XcodeGen](https://github.com/yonaskolb/XcodeGen) và [ldid](https://github.com/ProcursusTeam/ldid) (`brew install ldid`).

```sh
.github/scripts/build-ipa.sh
```

Một lần build ra hai sản phẩm: `build/WCLab_<phiên bản>.ipa` (ký ad-hoc) cho sideload và `build/WCLab_<phiên bản>.tipa` (ldid ký giả entitlement bỏ hộp cát) cho TrollStore. Số build lấy theo tháng-ngày-giờ-phút UTC+8.

## Ghi công

- [lostfnm — hotd0g](https://github.com/lostfnm/hotd0g): nghiên cứu gốc của chuỗi mặc định (GPL-3.0)
- [rooootdev — blobswap](https://github.com/rooootdev/blobswap): cách khởi tạo để lấy File Provider identifier thật (GPL-3.0)
- [forcequitOS / Taj C — worse_query](https://github.com/forcequitOS/worse_query)
- [PIE-xu — WCDuoGlass](https://github.com/PIE-xu/WCDuoGlass)
- [huami1314 — WCABTestConfig](https://github.com/huami1314/WCABTestConfig)

## Miễn trừ trách nhiệm

Dự án chỉ dành cho học tập và nghiên cứu. Hãy sao lưu dữ liệu trước; sửa bộ nhớ đệm thử nghiệm của WeChat có thể làm hỏng tính năng, người dùng tự chịu rủi ro.

## Giấy phép

[GNU GPL v3](LICENSE) · Copyright © 2026 huamidev.
