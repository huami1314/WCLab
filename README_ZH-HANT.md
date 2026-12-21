<p align="center">
  <img src="Sources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="WCLab" width="112" height="112">
</p>

<h1 align="center">WCLab</h1>

[![Version](https://img.shields.io/badge/version-2.0.3-07C160)](https://github.com/huami1314/WCLab/releases/latest)
[![Platform](https://img.shields.io/badge/iOS-15.0%20%E2%80%93%2027.4%20beta-black?logo=apple)](#相容性)
[![SwiftUI](https://img.shields.io/badge/Swift-SwiftUI-orange?logo=swift)](https://github.com/huami1314/WCLab)
[![License](https://img.shields.io/badge/license-GPLv3-blue)](LICENSE)

[简体中文](README.md) · [English](README_EN.md) · **繁體中文** · [Tiếng Việt](README_VI.md)

微信實驗室：在 iPhone 上直接開關微信的灰度實驗。不注入、不重簽微信，也不需要越獄，改的是微信本地的實驗快取。由 [huami1314](https://github.com/huami1314) 開發。

## 功能

| 分類 | 說明 |
| --- | --- |
| 精選實驗 | 液態玻璃、首頁右上角搜尋、雙擊未讀、半屏相簿、圖片堆疊、朋友圈個人頁改版等，按分類開關 |
| 遠端清單 | 分類和功能來自 [WCABTestConfig](https://github.com/huami1314/WCABTestConfig/releases/tag/wclab) 的 `WCLabFeatures.json`，啟動時自動同步，沒網路時用 App 內建的預設清單 |
| 灰度設定 | 匯入 WCCC 加密設定、Base64 或明文 JSON，支援從其它 App 分享進來；匯出目前設定；批次寫入時可以單獨排除某些功能 |
| 鍵值 | 檢視目前帳號的全部實驗鍵值，搜尋、新增、修改、還原 |
| 備份 | 每次寫入前自動備份，最多保留 15 份；手動備份、還原、清空 |
| 熱更新 | 檢視微信熱更新版本，備份、還原、清空 |
| 多開與多帳號 | 分身各自一個容器，可以切換；多帳號時可以一次寫入全部帳號，也可以只改一個 |
| 逃逸通道 | hotd0g（預設，無需 App Group）/ worse_query 可切換，另一條自動備援 |

一個功能可能要同時改好幾個鍵，開關時整組寫入、整組還原。關掉開關會還原成第一次修改前的原始狀態，原本沒有的鍵會被刪除。

寫入前請先徹底退出微信，寫完再啟動。微信啟動後可能把記憶體裡的實驗表寫回去，覆蓋這次的修改，所以預設開啟「寫入後鎖定快取」。確認功能生效後可以解鎖，讓微信恢復正常同步。

## 逃逸通道

側載版有兩條通道，在「關於 → 沙盒設定 → 利用鏈」裡切換，**預設 hotd0g**，另一條仍會自動備援。

| 通道 | 原理 | 需要 App Group | 可達範圍 |
| --- | --- | --- | --- |
| `hotd0g`（預設） | 讓 `siriactionsd` 解析偽造的 File Provider 書籤，拿它簽發的 sandbox extension | 不需要 | `/private/var/mobile/{Containers,Media}`，微信容器就在這裡 |
| `worse_query` | App Group 容器 + `Library/Caches` 軟連結 + 容器查詢 | 需要一個可用 Group | 容器、部分系統路徑；從 iOS 27.3 beta 2 起被修 |

hotd0g 不需要 App Group，所以**自簽 / 沒有 Group 的憑證也能用**；代價是它靠 iCloud Drive 的 File Provider 書籤做引導，裝置上要能用到 iCloud Drive。`worse_query` 需要簽名裡至少有一個可用的 App Group，簽名工具改寫了 Group 時可以在「關於 → 沙盒設定 → App Group」裡手動指定。

兩條都失敗時會明確寫出各自的原因，「關於 → 沙盒設定 → 執行沙盒自檢」裡能看到逐條嘗試的結果。

## 相容性

hotd0g 上游支援 **iOS 15.0 – 27.3 RC**，在 iOS 27.3.1 和 27.4 beta 1 上也可用；但本 App 本身最低 **iOS 16.0**（用了 NavigationStack 等 iOS 16 API），iOS 15 上裝不上；實測 iOS 27.0.1 和 27.3.1 可用；`worse_query` 在 iOS 27.3 beta 2 及以下可用，iOS 26.x 需要 alt flags。能否存取微信容器以「關於 → 沙盒設定 → 執行沙盒自檢」的結果為準。

簽名時如果提示描述檔不允許某個 Group，把 `WCLab.entitlements` 裡對應的那行刪掉即可——側載版不依賴 Group 也能透過 hotd0g 運作，App 裡也不會再內建任何 Group 名稱。

巨魔（TrollStore）使用者直接裝 `.tipa`。它用 ldid 偽簽了 `com.apple.private.security.no-sandbox`（保留自己的容器、去掉沙盒）加 `AppDataContainers`，行程不走逃逸就能直接讀寫微信容器，不受 iOS 版本限制（裝得上巨魔即可），最低系統 16.0。沙盒自檢會顯示 `direct: ok`。

## 下載

在 [Releases](https://github.com/huami1314/WCLab/releases/latest) 下載：側載用 `.ipa`，巨魔用 `.tipa`。也可以在 [Actions](https://github.com/huami1314/WCLab/actions) 裡下載最新提交的建置。

## 遠端清單格式

```json
{
  "timestamp": 1796546374,
  "categories": [
    { "id": "moments", "title": "朋友圈", "symbol": "camera.aperture" }
  ],
  "features": [
    {
      "id": "moments_flutter_user_page",
      "title": "朋友圈個人頁改版",
      "desc": "新版 Flutter 個人頁：年/月/日分欄與相簿入口",
      "category": "moments",
      "keys": [
        { "key": "clicfg_moments_flutter_user_page", "value": "1" },
        { "key": "clicfg_moments_jump_to_self_page", "value": "1" }
      ]
    }
  ]
}
```

`symbol` 是 SF Symbols 名稱。`category` 填分類的 `id`，沒填或找不到時歸到最後一個分類。遠端同步只寫清單裡列出的鍵，不會動其它實驗。內建的預設清單在 [Sources/Resources/WCLabFeatures.json](Sources/Resources/WCLabFeatures.json)。

## 建置

需要 Xcode、[XcodeGen](https://github.com/yonaskolb/XcodeGen) 和 [ldid](https://github.com/ProcursusTeam/ldid)（`brew install ldid`）。

```sh
.github/scripts/build-ipa.sh
```

一次編譯出兩個產物：側載用的 `build/WCLab_<版本>.ipa`（ad-hoc 簽名）和巨魔用的 `build/WCLab_<版本>.tipa`（ldid 偽簽越沙盒 entitlement）。build 號取 UTC+8 時間的月日時分。

## 鳴謝

- [lostfnm — hotd0g](https://github.com/lostfnm/hotd0g)：預設通道的原始研究（GPL-3.0）
- [rooootdev — blobswap](https://github.com/rooootdev/blobswap)：引導取真實 File Provider 識別的做法（GPL-3.0）
- [forcequitOS / Taj C — worse_query](https://github.com/forcequitOS/worse_query)
- [PIE-xu — WCDuoGlass](https://github.com/PIE-xu/WCDuoGlass)
- [huami1314 — WCABTestConfig](https://github.com/huami1314/WCABTestConfig)

## 免責聲明

本專案僅供學習交流。修改前請備份資料，修改微信實驗快取可能導致微信功能異常，使用者須自行承擔風險。

## 授權

[GNU GPL v3](LICENSE) · Copyright © 2026 huamidev。
