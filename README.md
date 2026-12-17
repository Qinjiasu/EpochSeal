# EpochSeal

联网校时的时间胶囊：写一封信，设一个解锁时间，盖上火漆。没到期之前，App 连正文都不给你看，改手机时间也提前不了。零后端、零账号、零追踪的 iOS 17+ SwiftUI 工具。

| | |
|---|---|
| Bundle ID | `com.qgg.epochseal` |
| SKU | `com-qgg-epochseal` |
| 显示名称 | EpochSeal（副标题：联网校时时间胶囊） |
| 最低系统 | iOS 17.0 |
| Swift | 6.0（Xcode 26 / macos-15 runner） |
| 工程生成 | XcodeGen（`project.yml`） |
| 内购 | `com.qgg.epochseal.pro.lifetime` · $0.99 / ¥8.00 一次买断（NonConsumable，家人共享） |
| 免费额度 | 2 颗自建胶囊（示例胶囊不算） |
| 支持邮箱 | gegesuiyuan@gmail.com |
| 常驻入口 | `https://x.com/Qgg1688` |

## 构建与发布

- 工程与 `BillPulse` / `DropLedger` / `SnapBox` 同一套约定：`project.yml` + `GENERATE_INFOPLIST_FILE: NO` + `INFOPLIST_FILE: Resources/Info.plist`。
- 本仓库**不放自己的 CI 工作流**：签名与上传由 `Qinjiasu/ValuesCalc` 仓库里的统一打包工作流（`scripts/release_all.sh` + `SIGNING_KEY`）一次编译多款 App 完成。
- GitHub Pages 已用 `gh-pages` 分支（内容即 `docs/` 根目录，另带 `.nojekyll`）自动开启并构建完成，三页均 HTTP 200：
  - <https://qinjiasu.github.io/EpochSeal/>
  - [隐私政策](https://qinjiasu.github.io/EpochSeal/privacy-policy.html)
  - [技术支持](https://qinjiasu.github.io/EpochSeal/support.html)
- 改 `docs/` 后记得同步到 `gh-pages` 分支（Pages 实际发布的是那一支）。

## 快速开始

```bash
brew install xcodegen
cd EpochSeal
xcodegen generate
open EpochSeal.xcodeproj
```

在 **Signing & Capabilities** 里选 Team，插上 iPhone 就能跑。模拟器里用本地 `EpochSeal.storekit` 走通买断流程；想马上看开封效果，封存时点「试试 60 秒后解锁」。

## 功能

- **标准时间表盘**：大号等宽时间、转动秒针、本机时区、Unix Epoch，底下写清这次校时用的是哪个来源（`okx.com` / `cloudflare.com` / `apple.com` / `worldtimeapi.org`）。
- **真·联网校时**：`URLSession` 依次向四个来源要时间，`Date` 响应头与 JSON / `ts=` 文本都解析，量往返时延补一半 RTT；一个都连不上就明确标成「离线本机时钟，待联网解锁」。
- **防改表**：校准同时记下「服务器时间 + 当时开机时长」，之后断网或把系统时间往回调，也只会沿单调时钟往前走，不会倒退解锁。
- **火漆封存**：标题（40 字）、四类情绪标签、2000 字信件、1 个月 / 100 天 / 1 年 / 自定义解锁时间；封存时按一下火漆，给一层全屏封存动画。
- **严格锁定**：未到期只显示标题、封存日、倒计时与火漆；正文和图片存在磁盘与 `Capsule` 之外不参与渲染，详情页根本没有「读正文」的分支。
- **到期揭封**：到期后点「揭开封存」写入开封时刻，读信、复制正文、导出 `.txt` 交给系统分享面板。
- **图片附件（Pro）**：`PhotosPicker` 选图 → 压到长边 1280 / JPEG 0.72 → 存本机沙盒，解锁前不加载。
- **到期通知（Pro）**：`UNUserNotificationCenter` 的 `UNTimeIntervalNotificationTrigger`，按当前标准时间给每颗封着的胶囊排一条；删除即撤。
- **内购**：StoreKit 2，`Transaction.updates` 监听、恢复购买、本地 `EpochSeal.storekit` 配置、家人共享。
- **隐私**：没有服务器、没有分析 SDK、没有账号；胶囊与图片只写在本机 `Application Support`。

## 工程结构

```
EpochSeal/
├─ project.yml                      # XcodeGen 工程定义
├─ Resources/
│  ├─ Info.plist
│  ├─ EpochSeal.storekit            # 本地内购配置（$0.99 终身，无订阅组）
│  ├─ AppIcon-1024.png              # 1024×1024 RGB，无 alpha
│  ├─ PrivacyInfo.xcprivacy         # 隐私清单：UserDefaults / 开机时长，无追踪、无收集
│  ├─ Assets.xcassets/              # AppIcon + AccentColor（火漆红）
│  ├─ zh-Hans.lproj/InfoPlist.strings
│  └─ en.lproj/InfoPlist.strings
├─ Sources/
│  ├─ EpochSealApp.swift
│  ├─ Models/TimeCapsule.swift      # TimeCapsule / MoodTag / CapsuleState / CapsuleStats
│  ├─ Services/
│  │  ├─ NetworkClock.swift         # 多源校时 + 单调锚点
│  │  ├─ CapsuleStore.swift         # 本地档案柜（JSON + 图片目录）
│  │  ├─ SealNotifier.swift         # 到期本地通知
│  │  └─ StoreManager.swift         # StoreKit 2 终身买断
│  ├─ Support/                      # Theme / ColorHex / TimeText / ImageStore
│  └─ Views/
│     ├─ ContentView.swift · HomeView.swift
│     ├─ ClockCardView.swift · CapsuleRowView.swift
│     ├─ ComposerView.swift · CapsuleViewerView.swift
│     ├─ ProPaywallView.swift · SettingsView.swift
│     └─ Common/Components.swift    # 火漆、筛选胶囊、倒计时、页脚
├─ scripts/make_icon.py             # 1024 图标生成脚本（PIL）
├─ scripts/asc_setup.py             # ASC：注册 Bundle ID + 生成 App Store 描述文件
└─ docs/                            # Pages 源文件：首页 / 隐私政策 / 支持（同步到 gh-pages 分支）
```

## 出厂标配：白天 / 晚上 · 自愿分享（2026-12-17）

- **白天 / 晚上**：主页顶栏 ☀️ / 🌙 一键切换；设置页「APPEARANCE」三段选择「跟随系统 / 白天 / 晚上」。选择记在 `UserDefaults`（`epochseal.appearance`），根视图 `.preferredColorScheme` 落地，弹层用 `appAppearance()` 同步。
- **分享**：封存成功后主页递上一张可关掉的分享卡，胶囊详情里另有「分享封存纪念卡 / 分享解锁纪念卡」，走 `ImageRenderer` 画出的纪念卡图片 + 一段文案（封存时长、解锁 / 开封时刻、官网与 `𝕏 @Qgg1688`）。**绝不带胶囊标题与正文**。
- **审核红线**：分享纯自愿，不与免费额度、Pro 功能挂钩。

## 数据布局

| 内容 | 位置 |
|---|---|
| 胶囊数组（含封存 / 解锁 / 开封时间） | `Application Support/capsules.json`（ISO 8601 日期） |
| 图片附件（Pro） | `Application Support/Images/<capsule-uuid>.jpg` |
| 校时锚点 | `UserDefaults["epochseal.clock.anchor.v1"]`（服务器时间 + 开机时长） |
| 是否已放过示例 | `UserDefaults["epochseal.seeded.v2"]` |

## 上架

见 [APP_STORE_GUIDE.md](APP_STORE_GUIDE.md)：App Store Connect 标识、审核备注、截图与常见拒回点。
