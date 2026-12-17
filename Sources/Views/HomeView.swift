import Combine
import SwiftUI

/// 首页：标准时间表盘、三联数字、档案柜。
struct HomeView: View {
    @EnvironmentObject private var store: CapsuleStore
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var clock: NetworkClock
    @EnvironmentObject private var notifier: SealNotifier

    @Environment(\.openURL) private var openURL
    @State private var filter: CapsuleFilter = .all
    @State private var now = Date()
    @State private var sheet: HomeSheet?
    @State private var shareItems: ShareItems?
    @State private var sealShareID: UUID?

    private let ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, 14)
                    .padding(.top, 4)

                ClockCardView(now: clock.now())
                    .padding(.horizontal, 14)
                    .padding(.top, 12)

                statsRow
                    .padding(.horizontal, 14)
                    .padding(.top, 12)

                if sealShareID != nil {
                    sealShareCard
                        .padding(.horizontal, 14)
                        .padding(.top, 12)
                }

                filterRow
                    .padding(.top, 14)

                SectionLabel(title: filter.sectionTitle, trailing: countText)
                    .padding(.horizontal, 15)
                    .padding(.top, 12)

                capsuleList

                XFooter()
                    .padding(.horizontal, 16)
                    .padding(.bottom, 20)
            }
        }
        .scrollIndicators(.hidden)
        .background(Theme.paper.ignoresSafeArea())
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    if let url = URL(string: "https://x.com/Qgg1688") { openURL(url) }
                } label: {
                    Text("𝕏")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.ink2)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(Theme.card))
                        .overlay(Circle().stroke(Theme.line, lineWidth: 1))
                }
                .accessibilityLabel("X @Qgg1688")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    sheet = .settings
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.ink2)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(Theme.card))
                        .overlay(Circle().stroke(Theme.line, lineWidth: 1))
                }
                .accessibilityLabel("设置")
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: startSealing) {
                    Image(systemName: "plus")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(Color(hex: "FFF6EE"))
                        .frame(width: 32, height: 32)
                        .background(
                            Circle().fill(LinearGradient(colors: [Theme.wax2, Theme.wax],
                                                         startPoint: .topLeading,
                                                         endPoint: .bottomTrailing))
                        )
                }
                .accessibilityLabel("封存新胶囊")
            }
        }
        .sheet(item: $sheet) { target in
            sheetContent(target)
                .appAppearance()
        }
        .sheet(item: $shareItems) { payload in
            ActivityShareSheet(items: payload.items)
                .appAppearance()
        }
        .onChange(of: store.lastSealedID) { _, sealed in
            guard sealed != nil else { return }
            withAnimation(.easeOut(duration: 0.2)) {
                sealShareID = sealed
            }
        }
        .onReceive(ticker) { date in
            now = date
        }
        .task {
            await clock.calibrate()
            await syncNotifications()
        }
        .onChange(of: store.capsules) { _, _ in
            Task { await syncNotifications() }
        }
        .onChange(of: storeManager.isPro) { _, _ in
            Task { await syncNotifications() }
        }
    }

    // MARK: - 顶部

    private var header: some View {
        HStack(spacing: 11) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(LinearGradient(colors: [Theme.deep, Theme.deep2],
                                         startPoint: .topLeading,
                                         endPoint: .bottomTrailing))
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Theme.proGold.opacity(0.42), lineWidth: 1)
                Image(systemName: "clock")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Theme.proGold)
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 2) {
                Text("EpochSeal")
                    .font(Theme.display(24, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text("联网校时时间胶囊")
                    .font(.system(size: 10.5, weight: .medium))
                    .tracking(1.6)
                    .foregroundStyle(Theme.muted)
            }

            Spacer(minLength: 6)

            ThemeToggleButton(size: 32)

            ProChip(isPro: storeManager.isPro) {
                if !storeManager.isPro {
                    sheet = .paywall("解锁无限胶囊、图片附件与到期通知")
                }
            }
        }
    }

    // MARK: - 三联数字

    /// 封存成功后递上来的分享卡：只分享纪念卡，正文一个字都不带。
    private var sealShareCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                WaxSeal(broken: false, size: 26)
                Text("刚封好的胶囊，记下这一刻")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Spacer(minLength: 4)
                Button {
                    dismissSealShare()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Theme.muted)
                        .frame(width: 22, height: 22)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("关掉这张分享卡")
            }

            Text("分享一张封存纪念卡给朋友：只显示封存时长与解锁时刻，信里的内容一个字也不会带出去。")
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Button {
                    shareSealedCapsule()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 11, weight: .semibold))
                        Text("分享封存纪念卡")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundStyle(Color(hex: "FFF6EE"))
                    .padding(.horizontal, 11)
                    .frame(height: 30)
                    .background(RoundedRectangle(cornerRadius: 9).fill(Theme.wax))
                }
                .buttonStyle(.plain)

                Button {
                    dismissSealShare()
                } label: {
                    Text("先不用")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                        .padding(.horizontal, 8)
                        .frame(height: 30)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 15).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(Theme.wax.opacity(0.26), lineWidth: 1))
    }

    private var stats: CapsuleStats { store.stats(now: clock.now()) }

    private var statsRow: some View {
        HStack(spacing: 0) {
            statCell(title: "封存中", value: "\(stats.sealed)", unit: "颗")
            divider
            statCell(title: "已开封", value: "\(stats.opened)", unit: "颗")
            divider
            statCell(title: "累计封存", value: "\(stats.sealedDays)", unit: "天")
        }
        .padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }

    private var divider: some View {
        Rectangle().fill(Theme.line2).frame(width: 1, height: 26)
    }

    private func statCell(title: String, value: String, unit: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.system(size: 10))
                .tracking(0.9)
                .foregroundStyle(Theme.muted)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(Theme.mono(19, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Text(unit)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 筛选

    private var filterRow: some View {
        let counts = store.counts(now: clock.now())
        return ScrollView(.horizontal) {
            HStack(spacing: 7) {
                chip(.all, counts.all)
                chip(.sealed, counts.sealed)
                chip(.opened, counts.opened)
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 2)
        }
        .scrollIndicators(.hidden)
    }

    private func chip(_ value: CapsuleFilter, _ count: Int) -> some View {
        FilterChip(title: value.label, count: count, isOn: filter == value) {
            withAnimation(.easeOut(duration: 0.15)) { filter = value }
        }
    }

    private var countText: String {
        let total = store.capsules.count
        let visible = store.filtered(filter, now: clock.now()).count
        return visible == total ? "\(total)" : "\(visible) / \(total)"
    }

    // MARK: - 列表

    private var capsuleList: some View {
        let items = store.filtered(filter, now: clock.now())
        return VStack(spacing: 10) {
            if items.isEmpty {
                emptyState
            } else {
                ForEach(items) { capsule in
                    CapsuleRowView(capsule: capsule) {
                        sheet = .viewer(capsule.id)
                    }
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 2)
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            WaxSeal(size: 54)
                .opacity(0.35)
                .padding(.bottom, 6)
            Text("档案柜还是空的")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.ink)
            Text("写一封给未来的信，盖上火漆。\n不到期的那一天，谁也不能偷看。")
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.card))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Theme.wax.opacity(0.28), style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
        )
    }

    // MARK: - 动作

    @ViewBuilder
    private func sheetContent(_ target: HomeSheet) -> some View {
        switch target {
        case .composer:
            ComposerView()
        case .settings:
            SettingsView()
        case .viewer(let id):
            CapsuleViewerView(capsuleID: id)
        case .paywall(let reason):
            ProPaywallView(reason: reason)
        }
    }

    private func shareSealedCapsule() {
        guard let id = sealShareID, let capsule = store.capsule(id) else { return }
        shareItems = SealShareItems.sealed(capsule, now: clock.now())
        dismissSealShare()
    }

    private func dismissSealShare() {
        withAnimation(.easeOut(duration: 0.2)) {
            sealShareID = nil
        }
    }

    private func startSealing() {
        if store.canSealAnother(isPro: storeManager.isPro) {
            sheet = .composer
        } else {
            sheet = .paywall("免费版可以封存 \(CapsuleStore.freeLimit) 颗胶囊")
        }
    }

    private func syncNotifications() async {
        await notifier.sync(capsules: store.capsules,
                            enabled: storeManager.isPro,
                            now: clock.now())
    }
}

/// 首页能推出来的几种面板，一次只开一个。
enum HomeSheet: Identifiable {
    case composer
    case settings
    case viewer(UUID)
    case paywall(String)

    var id: String {
        switch self {
        case .composer: return "composer"
        case .settings: return "settings"
        case .viewer(let id): return "viewer-\(id.uuidString)"
        case .paywall(let text): return "paywall-\(text)"
        }
    }
}
