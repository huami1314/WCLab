<p align="center">
  <img src="Sources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="WCLab" width="112" height="112">
</p>

<h1 align="center">WCLab</h1>

[![Version](https://img.shields.io/badge/version-2.0.3-07C160)](https://github.com/huami1314/WCLab/releases/latest)
[![Platform](https://img.shields.io/badge/iOS-15.0%20%E2%80%93%2027.4%20beta-black?logo=apple)](#兼容性)
[![SwiftUI](https://img.shields.io/badge/Swift-SwiftUI-orange?logo=swift)](https://github.com/huami1314/WCLab)
[![License](https://img.shields.io/badge/license-GPLv3-blue)](LICENSE)

**简体中文** · [English](README_EN.md) · [繁體中文](README_ZH-HANT.md) · [Tiếng Việt](README_VI.md)

微信实验室：在 iPhone 上直接开关微信的灰度实验。不注入、不重签微信，也不需要越狱，改的是微信本地的实验缓存。由 [huami1314](https://github.com/huami1314) 开发。

## 功能

| 分类 | 说明 |
| --- | --- |
| 精选实验 | 液态玻璃、首页右上角搜索、双击未读、半屏相册、图片堆叠、朋友圈个人页改版等，按分类开关 |
| 远程清单 | 分类和功能来自 [WCABTestConfig](https://github.com/huami1314/WCABTestConfig/releases/tag/wclab) 的 `WCLabFeatures.json`，启动时自动同步，没网时用 App 内置的默认清单 |
| 灰度配置 | 导入 WCCC 加密配置、Base64 或明文 JSON，支持从其它 App 分享进来；导出当前配置；批量写入时可以单独排除某些功能 |
| 键值 | 查看当前账号的全部实验键值，搜索、新增、修改、还原 |
| 备份 | 每次写入前自动备份，最多保留 15 份；手动备份、还原、清空 |
| 热更新 | 查看微信热更新版本，备份、恢复、清空 |
| 多开与多账号 | 分身各自一个容器，可以切换；多账号时可以一次写入全部账号，也可以只改一个 |
| 逃逸通道 | hotd0g（默认，无需 App Group）/ worse_query 可切换，另一条自动兜底 |

一个功能可能要同时改好几个键，开关时整组写入、整组还原。关掉开关会恢复成第一次修改前的原始状态，原本没有的键会被删除。

写入前请先彻底退出微信，写完再启动。微信启动后可能把内存里的实验表写回去，覆盖这次的修改，所以默认开启“写入后锁定缓存”。确认功能生效后可以解锁，让微信恢复正常同步。

## 逃逸通道

侧载版有两条通道，在“关于 → 沙盒设置 → 利用链”里切换，**默认 hotd0g**，另一条仍会自动兜底。

| 通道 | 原理 | 需要 App Group | 可达范围 |
| --- | --- | --- | --- |
| `hotd0g`（默认） | 让 `siriactionsd` 解析伪造的 File Provider 书签，拿它签发的 sandbox extension | 不需要 | `/private/var/mobile/{Containers,Media}`，微信容器就在这里 |
| `worse_query` | App Group 容器 + `Library/Caches` 软链 + 容器查询 | 需要一个可用 Group | 容器、部分系统路径；从 iOS 27.3 beta 2 起被修 |

hotd0g 不需要 App Group，所以**自签名 / 没有 Group 的证书也能用**；代价是它靠 iCloud Drive 的 File Provider 书签做引导，设备上要能用到 iCloud Drive。`worse_query` 需要签名里至少有一个可用的 App Group，签名工具改写了 Group 时可以在“关于 → 沙盒设置 → App Group”里手动指定。

两条都失败时会明确写出各自的原因，“关于 → 沙盒设置 → 运行沙盒自检”里能看到逐条尝试的结果。

## 兼容性

hotd0g 上游支持 **iOS 15.0 – 27.3 RC**，在 iOS 27.3.1 和 27.4 beta 1 上也可用；但本 App 自身最低 **iOS 16.0**（用了 NavigationStack 等 iOS 16 API），iOS 15 上装不上；实测 iOS 27.0.1 和 27.3.1 可用；`worse_query` 在 iOS 27.3 beta 2 及以下可用，iOS 26.x 需要 alt flags。能否访问微信容器以“关于 → 沙盒设置 → 运行沙盒自检”的结果为准。

签名时如果提示描述文件不允许某个 Group，把 `WCLab.entitlements` 里对应的那行删掉即可——侧载版不依赖 Group 也能通过 hotd0g 工作，App 里也不会再内置任何 Group 名字。

巨魔（TrollStore）用户直接装 `.tipa`。它用 ldid 伪签了 `com.apple.private.security.no-sandbox`（保留自己的容器、去掉沙盒）加 `AppDataContainers`，进程不走逃逸就能直接读写微信容器，不受 iOS 版本限制（装得上巨魔即可），最低系统 16.0。沙盒自检会显示 `direct: ok`。

## 下载

在 [Releases](https://github.com/huami1314/WCLab/releases/latest) 下载：侧载用 `.ipa`，巨魔用 `.tipa`。也可以在 [Actions](https://github.com/huami1314/WCLab/actions) 里下载最新提交的构建。

## 远程清单格式

```json
{
  "timestamp": 1796546374,
  "categories": [
    { "id": "moments", "title": "朋友圈", "symbol": "camera.aperture" }
  ],
  "features": [
    {
      "id": "moments_flutter_user_page",
      "title": "朋友圈个人页改版",
      "desc": "新版 Flutter 个人页：年/月/日分栏与相册入口",
      "category": "moments",
      "keys": [
        { "key": "clicfg_moments_flutter_user_page", "value": "1" },
        { "key": "clicfg_moments_jump_to_self_page", "value": "1" }
      ]
    }
  ]
}
```

`symbol` 是 SF Symbols 名称。`category` 填分类的 `id`，没填或找不到时归到最后一个分类。远程同步只写清单里列出的键，不会动其它实验。内置的默认清单在 [Sources/Resources/WCLabFeatures.json](Sources/Resources/WCLabFeatures.json)。

## 构建

需要 Xcode、[XcodeGen](https://github.com/yonaskolb/XcodeGen) 和 [ldid](https://github.com/ProcursusTeam/ldid)（`brew install ldid`）。

```sh
.github/scripts/build-ipa.sh
```

一次编译出两个产物：侧载用的 `build/WCLab_<版本>.ipa`（ad-hoc 签名）和巨魔用的 `build/WCLab_<版本>.tipa`（ldid 伪签越沙盒 entitlement）。build 号取 UTC+8 时间的月日时分。

## 鸣谢

- [lostfnm — hotd0g](https://github.com/lostfnm/hotd0g)：默认通道的原始研究（GPL-3.0）
- [rooootdev — blobswap](https://github.com/rooootdev/blobswap)：引导取真实 File Provider 标识的做法（GPL-3.0）
- [forcequitOS / Taj C — worse_query](https://github.com/forcequitOS/worse_query)
- [PIE-xu — WCDuoGlass](https://github.com/PIE-xu/WCDuoGlass)
- [huami1314 — WCABTestConfig](https://github.com/huami1314/WCABTestConfig)

## 免责声明

本项目仅供学习交流。修改前请备份数据，修改微信实验缓存可能导致微信功能异常，使用者须自行承担风险。

## 许可证

[GNU GPL v3](LICENSE) · Copyright © 2026 huamidev。
