<p align="center">
  <img src="Sources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="WCLab" width="112" height="112">
</p>

<h1 align="center">WCLab</h1>

[![Version](https://img.shields.io/badge/version-2.0.3-07C160)](https://github.com/huami1314/WCLab/releases/latest)
[![Platform](https://img.shields.io/badge/iOS-15.0%20%E2%80%93%2027.4%20beta-black?logo=apple)](#compatibility)
[![SwiftUI](https://img.shields.io/badge/Swift-SwiftUI-orange?logo=swift)](https://github.com/huami1314/WCLab)
[![License](https://img.shields.io/badge/license-GPLv3-blue)](LICENSE)

[简体中文](README.md) · **English** · [繁體中文](README_ZH-HANT.md) · [Tiếng Việt](README_VI.md)

WeChat Lab: toggle WeChat's experiment flags directly on iPhone. No injection, no re-signing WeChat, no jailbreak — it edits WeChat's local experiment cache. Made by [huami1314](https://github.com/huami1314).

## Features

| Section | Details |
| --- | --- |
| Curated experiments | Liquid Glass, search button on the home tab, double-tap unread, half-screen album, photo stacking, Moments profile redesign and more, toggled per category |
| Remote catalog | Categories and features come from `WCLabFeatures.json` in [WCABTestConfig](https://github.com/huami1314/WCABTestConfig/releases/tag/wclab), synced on launch; the built-in catalog is used offline |
| Gray-config import | Import WCCC-encrypted configs, Base64 or plain JSON, including from other apps; export the current config; exclude individual features from a batch write |
| Key values | Browse, search, add, edit and revert every experiment key of the current account |
| Backups | Automatic backup before each write, keeping up to 15; manual backup, restore and clear |
| Hot updates | Inspect WeChat's hot-update version, back it up, restore or clear it |
| Clones & multi-account | Each clone has its own container; write to all accounts at once or just one |
| Exploit chain | hotd0g (default, no App Group needed) / worse_query, switchable, the other one is used as fallback |

A feature often needs several keys, so a toggle writes and reverts a whole group. Turning a switch off restores the state from before the first edit, and keys that did not exist are removed.

Quit WeChat completely before writing, then start it again. WeChat may flush its in-memory experiment table back on launch and overwrite the change, so "lock the cache after writing" is on by default. Unlock it once the feature works, so WeChat can sync normally again.

## Exploit chains

Side-loaded builds have two chains, switched in **About → Sandbox Settings → Exploit**. **hotd0g is the default**, and the other one is still tried as a fallback.

| Chain | Mechanism | Needs App Group | Reaches |
| --- | --- | --- | --- |
| `hotd0g` (default) | Asks `siriactionsd` to resolve a forged File Provider bookmark and hands back the sandbox extension it issues | No | `/private/var/mobile/{Containers,Media}` — where the WeChat container lives |
| `worse_query` | App Group container + `Library/Caches` symlink + container query | Yes, one usable group | Containers and some system paths; fixed from iOS 27.3 beta 2 |

hotd0g needs no App Group, so it also works with **self-signed certificates that carry no group**; the trade-off is that it bootstraps through an iCloud Drive File Provider bookmark, so iCloud Drive must be usable on the device. `worse_query` needs at least one usable App Group in the signature; if your signing tool rewrites the group, set it manually in **About → Sandbox Settings → App Group**.

When both fail the reason for each is printed, and **About → Sandbox Settings → Run Sandbox Self-Check** shows every attempt.

## Compatibility

hotd0g itself supports **iOS 15.0 – 27.3 RC** (per its upstream documentation) and also works on iOS 27.3.1 and 27.4 beta 1, but this app requires **iOS 16.0 or later** (it uses NavigationStack and other iOS 16 APIs), so it cannot be installed on iOS 15. Verified on iOS 27.0.1 and 27.3.1. `worse_query` works up to iOS 27.3 beta 2 and needs alt flags on iOS 26.x. Whether the WeChat container is reachable is whatever **About → Sandbox Settings → Run Sandbox Self-Check** reports.

If signing complains that the profile does not allow a group, remove that line from `WCLab.entitlements` — hotd0g works without a group, and the app no longer ships any built-in group name.

TrollStore users install the `.tipa` directly. It is ldid pseudo-signed with `com.apple.private.security.no-sandbox` (keeps its own container, drops the sandbox) plus `AppDataContainers`, so the process reads and writes the WeChat container without any escape, on any iOS version TrollStore supports (16.0 minimum). The sandbox self-check shows `direct: ok`.

## Download

Grab the `.ipa` for sideloading or the `.tipa` for TrollStore from [Releases](https://github.com/huami1314/WCLab/releases/latest). Builds of the latest commit are also available under [Actions](https://github.com/huami1314/WCLab/actions).

## Remote catalog format

```json
{
  "timestamp": 1796546374,
  "categories": [
    { "id": "moments", "title": "Moments", "symbol": "camera.aperture" }
  ],
  "features": [
    {
      "id": "moments_flutter_user_page",
      "title": "Moments profile redesign",
      "desc": "New Flutter profile page with year/month/day tabs and an album entry",
      "category": "moments",
      "keys": [
        { "key": "clicfg_moments_flutter_user_page", "value": "1" },
        { "key": "clicfg_moments_jump_to_self_page", "value": "1" }
      ]
    }
  ]
}
```

`symbol` is an SF Symbols name. `category` is the category `id`; when it is empty or unknown the feature lands in the last category. Remote sync only writes the keys listed in the catalog and never touches other experiments. The built-in catalog lives in [Sources/Resources/WCLabFeatures.json](Sources/Resources/WCLabFeatures.json).

## Build

Requires Xcode, [XcodeGen](https://github.com/yonaskolb/XcodeGen) and [ldid](https://github.com/ProcursusTeam/ldid) (`brew install ldid`).

```sh
.github/scripts/build-ipa.sh
```

One build produces both artifacts: `build/WCLab_<version>.ipa` (ad-hoc signed) for sideloading and `build/WCLab_<version>.tipa` (ldid pseudo-signed with the no-sandbox entitlements) for TrollStore. The build number is the UTC+8 month-day-hour-minute.

## Credits

- [lostfnm — hotd0g](https://github.com/lostfnm/hotd0g): the original research behind the default chain (GPL-3.0)
- [rooootdev — blobswap](https://github.com/rooootdev/blobswap): the bootstrap that obtains a genuine File Provider identifier (GPL-3.0)
- [forcequitOS / Taj C — worse_query](https://github.com/forcequitOS/worse_query)
- [PIE-xu — WCDuoGlass](https://github.com/PIE-xu/WCDuoGlass)
- [huami1314 — WCABTestConfig](https://github.com/huami1314/WCABTestConfig)

## Disclaimer

This project is for learning and research. Back up your data first; editing WeChat's experiment cache can break WeChat features, and you accept the risk yourself.

## License

[GNU GPL v3](LICENSE) · Copyright © 2026 huamidev.
