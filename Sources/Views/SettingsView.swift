import SwiftUI

/// 设置：Pro 状态、标准时间、到期通知、数据与链接。
struct SettingsView: View {
    @EnvironmentObject private var store: CapsuleStore
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var clock: NetworkClock
    @EnvironmentObject private var notifier: SealNotifier
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var showPaywall = false
    @State private var calibrating = false
    @State private var shareItems: ShareItems?

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    proCard
                    appearanceCard
                    clockCard
                    notifyCard
                    privacyCard
                    linksCard
                    Text("EpochSeal \(versionText) · 一次买断，无订阅")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 28)
            }
            .scrollIndicators(.hidden)
            .background(Theme.paper.ignoresSafeArea())
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("完成") { dismiss() }
                        .font(.system(size: 14.5, weight: .semibold))
                }
            }
            .sheet(isPresented: $showPaywall) {
                ProPaywallView(reason: "解锁无限胶囊、图片附件与到期通知")
                    .appAppearance()
            }
            .sheet(item: $shareItems) { payload in
                ActivityShareSheet(items: payload.items)
                    .appAppearance()
            }
            .task {
                await notifier.refreshStatus()
            }
        }
    }

    // MARK: - Pro

    private var proCard: some View {
        Button {
            if !storeManager.isPro { showPaywall = true }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11)
                        .fill(Theme.proGold.opacity(0.18))
                    Image(systemName: storeManager.isPro ? "checkmark.seal.fill" : "seal")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.proGold)
                }
                .frame(width: 42, height: 42)

                VStack(alignment: .leading, spacing: 3) {
                    Text(storeManager.isPro ? "EpochSeal Pro 已解锁" : "解锁 EpochSeal Pro")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.proText)
                    Text(storeManager.isPro
                         ? "无限胶囊、图片附件、到期通知 · 终身有效"
                         : "¥8.00 / $0.99 终身买断 · 已封存 \(store.userCapsuleCount) / \(CapsuleStore.freeLimit) 颗")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.proGoldSoft.opacity(0.85))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 4)

                if !storeManager.isPro {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.proGold)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(LinearGradient(colors: [Theme.proTop, Theme.proBottom],
                                             startPoint: .topLeading,
                                             endPoint: .bottomTrailing))
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Theme.proGold.opacity(0.28), lineWidth: 1)
                }
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - 外观

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title: "APPEARANCE · 白天 / 晚上")
            AppearancePicker()
            Text("「白天 / 晚上」是手动切的，不跟着手机变；选「跟随系统」就按 iPhone 的深色模式走。顶栏右上角的 ☀️ / 🌙 也能一键换。")
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    // MARK: - 标准时间

    private var clockCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title: "STANDARD TIME · 标准时间")

            HStack(spacing: 8) {
                Circle()
                    .fill(clock.status == .synced ? Theme.ok : Theme.amber)
                    .frame(width: 7, height: 7)
                Text(clock.badgeText)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 4)
                Button {
                    Task {
                        calibrating = true
                        await clock.calibrate()
                        calibrating = false
                    }
                } label: {
                    Text(calibrating ? "校准中…" : "立即校准")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.ink2)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(Theme.card2))
                        .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(calibrating || clock.status == .syncing)
            }

            Text(clock.sourceText)
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.muted)

            if let last = clock.lastSyncedAt {
                Text("上次核对：\(TimeText.dateTime(last))")
                    .font(Theme.mono(10.5))
                    .foregroundStyle(Theme.muted)
            }

            Text("封存与解锁都按联网标准时间计算，轮流问 okx、Cloudflare、Apple 要时间；改了手机时间，也只能看着火漆继续锁着。")
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(2)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    // MARK: - 通知

    private var notifyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionLabel(title: "REMINDER · 到期提醒")

            HStack(spacing: 8) {
                Text("通知权限")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 4)
                Text(notifier.statusText)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(notifier.isAuthorized ? Theme.ok : Theme.muted)
            }

            Text(storeManager.isPro
                 ? "已排 \(notifier.scheduledCount) 条到期提醒，到点由系统在本机弹出。"
                 : "到期提醒是 Pro 功能；免费版只显示倒计时，不弹通知。")
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)

            if !notifier.isAuthorized {
                Button {
                    Task {
                        await notifier.requestAuthorization()
                        await notifier.sync(capsules: store.capsules,
                                            enabled: storeManager.isPro,
                                            now: clock.now())
                    }
                } label: {
                    Text("开启通知")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(GhostButtonStyle())
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    // MARK: - 隐私

    private var privacyCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            SectionLabel(title: "PRIVACY · 数据在哪")
            bullet("胶囊正文与图片只写在这台 iPhone 的沙盒里，不上传任何服务器。")
            bullet("校时只向时间接口要一个时间戳，不发送你的内容，也没有账号。")
            bullet("删除 App 等于连同所有胶囊一起删除，卸载前先导出要留下的信。")
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Circle()
                .fill(Theme.brass.opacity(0.6))
                .frame(width: 4, height: 4)
                .padding(.top, 6)
            Text(text)
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - 链接

    private var linksCard: some View {
        VStack(spacing: 0) {
            linkRow(title: "推荐给朋友", symbol: "square.and.arrow.up") {
                shareItems = ShareItems(items: [SealShare.invite])
            }
            Rectangle().fill(Theme.line2).frame(height: 1)
            linkRow(title: "隐私政策", symbol: "hand.raised") {
                openURL(URL(string: "https://qinjiasu.github.io/EpochSeal/privacy-policy.html")!)
            }
            Rectangle().fill(Theme.line2).frame(height: 1)
            linkRow(title: "技术支持", symbol: "questionmark.circle") {
                openURL(URL(string: "https://qinjiasu.github.io/EpochSeal/support.html")!)
            }
            Rectangle().fill(Theme.line2).frame(height: 1)
            linkRow(title: "𝕏 @Qgg1688", symbol: "at") {
                openURL(URL(string: "https://x.com/Qgg1688")!)
            }
            Rectangle().fill(Theme.line2).frame(height: 1)
            linkRow(title: "恢复购买", symbol: "arrow.clockwise") {
                Task { await storeManager.restorePurchases() }
            }
            if let error = storeManager.errorMessage {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.wax)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 10)
            }
        }
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
    }

    private func linkRow(title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.ink2)
                    .frame(width: 20)
                Text(title)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.muted)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
        }
        .buttonStyle(.plain)
    }
}
