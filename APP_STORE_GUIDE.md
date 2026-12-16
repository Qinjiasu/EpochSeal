# EpochSeal 上架指南

## 1. App Store Connect 标识

| 项目 | 值 |
|---|---|
| App 名称 | EpochSeal |
| 副标题（30 字内） | 联网校时 · 火漆封存的时间胶囊 |
| Bundle ID | `com.qgg.epochseal` |
| SKU | `com-qgg-epochseal` |
| 主要语言 | 简体中文（zh-Hans） |
| 类别 | 生活（主要）/ 效率（次要） |
| 价格 | ¥8.00 / $0.99（中国区与美国区定价，其余地区按 Apple 自动换算） |
| 内购 | `com.qgg.epochseal.pro.lifetime` · 非消耗型 · $0.99 · 家人共享 · 175 地区 |
| 版权 | © 2026 xiangqin cao |
| 支持网址 | https://qinjiasu.github.io/EpochSeal/support.html |
| 隐私政策 | https://qinjiasu.github.io/EpochSeal/privacy-policy.html |
| 支持邮箱 | gegesuiyuan@gmail.com |

## 2. 商店文案（可直接粘贴）

**描述（中文）**

> 有些话，只能等到那一天再说。
>
> EpochSeal 是一个真正锁得住的时间胶囊：写一封信、附一张照片、设一个解锁时间，盖上火漆封存。没到期之前，App 里只有标题和倒计时——正文你自己也看不到。
>
> **它为什么锁得住**
> · 启动时向 okx、Cloudflare、Apple 等公开时间接口要标准时间，算上网络延迟后对准，不认你手机上的时间。
> · 校准结果同时记成「服务器时间 + 开机时长」，把系统时间往回调，只会让火漆锁得更久。
> · 断网时如实标成「离线本机时钟，待联网解锁」，不假装自己校准过。
>
> **怎么用**
> · 四类情绪标签：致未来的自己 / 目标立誓 / 纪念留存 / 秘密存档。
> · 2000 字长信，一张配图（Pro），1 个月 / 100 天 / 1 年 / 自定义解锁时间。
> · 到期揭开封存，读完可以复制正文，也可以导出 .txt 存到文件 App。
> · 到期本地通知（Pro），到点提醒你回来揭火漆。
>
> **它不做什么**
> · 没有账号、没有服务器、不上传你的信与照片，也不做任何统计追踪。
>
> 免费版可以封存 2 颗胶囊；¥8.00 / $0.99 一次买断解锁无限胶囊、图片附件与到期通知，支持家人共享，没有订阅。

**关键词（100 字符内）**

```
时间胶囊,给未来的信,火漆,倒计时,封存,纪念,誓言,日记,定时解锁,time capsule,letter,future
```

**宣传文本（170 字内）**

```
改手机时间也偷看不到的时间胶囊：联网校准标准时间，火漆封存，到期才解封。
```

**英文（美国区参考）**

- Name: EpochSeal — Time Capsule
- Subtitle: Network-verified sealed letters
- Description: Write a letter to your future self, attach a photo, and seal it with wax until the day you choose. EpochSeal verifies the real time against public time servers, so changing the iPhone clock won't open the seal early. Free: 2 capsules. One-time $0.99 unlocks unlimited capsules, photo attachments and unlock-day reminders. No account, no server, nothing leaves your iPhone.

## 3. 审核备注（App Review Information → Notes）

> EpochSeal is a local-only time capsule app. No login is required.
>
> 1. **Why the app makes network requests**: to verify the real time, it requests a public timestamp from `www.okx.com/api/v5/time`, `www.cloudflare.com/cdn-cgi/trace` and `www.apple.com/library/test/success.html` (using the HTTP `Date` header), plus `worldtimeapi.org` as a last fallback. It reads only the timestamp — no user content is sent, and no account or identifier exists.
> 2. **Demo capsules**: on first launch the archive contains two sample capsules. The first one ("给一年后的你") has already reached its unlock time, so you can tap it and press "揭开封存" to see the letter inside immediately. The second one is still sealed and shows the countdown.
> 3. **To test sealing quickly**: tap the red "+" button, fill in a title and a letter, then tap "想马上看开封效果？试试 60 秒后解锁 ›" and "火漆封存". After 60 seconds the wax can be broken.
> 4. **In-app purchase**: `com.qgg.epochseal.pro.lifetime` is a non-consumable one-time purchase (¥8.00 / $0.99) that unlocks unlimited capsules, photo attachments and unlock-day notifications. The free version allows 2 capsules and has no time limit.
> 5. **Notifications**: only local `UNUserNotificationCenter` reminders on the unlock day; the app has no push server.
> 6. **Photo access**: only through the system photo picker (`PhotosPicker`), one image at a time.

## 4. 截图准备

| 序号 | 画面 | 文案建议 |
|---|---|---|
| 1 | 首页表盘 + 两颗示例（一颗锁定、一颗已到期） | 联网校时，改手机时间也没用 |
| 2 | 未到期详情（大火漆 + 倒计时） | 没到期，正文你自己也看不到 |
| 3 | 封存表单（标题 / 标签 / 信 / 解锁时间） | 写一封信，盖上火漆 |
| 4 | 已开封的信 + 导出按钮 | 到那天，火漆才揭得开 |
| 5 | 付费墙 | ¥8.00 一次买断，无限胶囊 |

尺寸：6.9 吋（1320×2868）与 6.5 吋（1242×2688）各一套即可，App Store Connect 允许只传 6.9 吋。

## 5. 审核容易卡的点

- **2.1 需要真机视频**：四款同批应用 12-15 被 2.1 拒过，重提时附上真机录屏最稳。录屏脚本：启动 → 表盘校时胶囊变绿「已校准」→ 打开示例胶囊 → 揭开封存读信 → 新建一颗设 60 秒解锁 → 等待 → 揭封 → 完成。
- **3.1.1 内购**：付费墙里必须有价格、恢复购买与「以后再说」，本工程已具备；不要在 UI 里出现「去官网购买」之类的外链。
- **5.1.1 权限说明**：`NSPhotoLibraryUsageDescription` 已写在 `Info.plist`，说明只用于随信封存一张图片。
- **2.3.1 隐藏功能**：付费墙与免费额度必须在界面里写清，本工程在封存表单底部与设置页都写了「免费版可封存 2 颗」。
- **2.5.1 私有 API / 后台**：没有任何后台模式、没有私有 API；校时发生在前台。

## 6. 签名与上传

- 分发证书：`Apple Distribution` `388TD3UDKT`；Team ID `A24PNS4YTS`；API Key `57XKCYTU6Z`。
- App Store 描述文件：`downloads/profiles/epochseal.mobileprovision`（UUID 见交付报告）。
- 由主代理统一打包 `scripts/signing_bundle.tar.gz.enc` 后走 `macos-15` 云端 `xcodebuild archive` + `xcrun altool` 上传；注意 `altool` 失败也可能返回 0，需解析日志。
- 构建号：`MARKETING_VERSION 1.0.0`、`CURRENT_PROJECT_VERSION 1`；重传时只加 `CURRENT_PROJECT_VERSION`。
