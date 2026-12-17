import SwiftUI
import UIKit

/// 胶囊详情：没到期只给火漆和倒计时，到期才允许揭开。
struct CapsuleViewerView: View {
    @EnvironmentObject private var store: CapsuleStore
    @EnvironmentObject private var clock: NetworkClock
    @Environment(\.dismiss) private var dismiss

    let capsuleID: UUID

    @State private var confirmDelete = false
    @State private var breaking = false
    @State private var exportURL: URL?
    @State private var copied = false
    @State private var shareItems: ShareItems?

    private var capsule: TimeCapsule? { store.capsule(capsuleID) }

    var body: some View {
        NavigationStack {
            Group {
                if let capsule {
                    content(for: capsule)
                } else {
                    Text("这颗胶囊已经不在了")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Text(capsule?.state(now: clock.now()).englishLabel ?? "Capsule")
                        .font(Theme.display(10, weight: .semibold))
                        .tracking(2)
                        .foregroundStyle(Theme.muted)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                        .font(.system(size: 14.5, weight: .medium))
                        .foregroundStyle(Theme.ink2)
                }
            }
            .confirmationDialog("删除这颗胶囊？", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("删除", role: .destructive) {
                    store.delete(capsuleID)
                    dismiss()
                }
                Button("取消", role: .cancel) {}
            } message: {
                Text("正文、图片与到期提醒会一起删掉，删了就找不回来。")
            }
            .onChange(of: capsule?.openedAt) { _, _ in
                prepareExport()
            }
            .onAppear {
                prepareExport()
            }
            .sheet(item: $shareItems) { payload in
                ActivityShareSheet(items: payload.items)
                    .appAppearance()
            }
        }
    }

    @ViewBuilder
    private func content(for capsule: TimeCapsule) -> some View {
        let now = clock.now()
        if capsule.state(now: now) == .sealed {
            // 封着的时候每秒重算一次：倒计时在走，到点那一刻会自动翻成「可以揭开」
            TimelineView(.periodic(from: Date(), by: 1)) { _ in
                detail(capsule, now: clock.now())
            }
        } else {
            detail(capsule, now: now)
        }
    }

    private func detail(_ capsule: TimeCapsule, now: Date) -> some View {
        let state = capsule.state(now: now)
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                hero(for: capsule, state: state, now: now)

                switch state {
                case .sealed:
                    VStack(spacing: 14) {
                        CountdownStrip(countdown: capsule.countdown(now: now))
                            .frame(maxWidth: .infinity)
                        lockedNote(live: now, capsule: capsule)
                    }
                case .ready:
                    readyBlock(capsule: capsule, now: now)
                case .opened:
                    openedBlock(capsule: capsule)
                }

                if state != .opened {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: capsule.sealedWithStandardTime ? "checkmark.shield" : "exclamationmark.triangle")
                            .font(.system(size: 11, weight: .semibold))
                        Text(capsule.sealedWithStandardTime
                             ? "封存时已按联网标准时间校准，改手机时间也提前不了。"
                             : "这颗封存时没有联网校时，倒计时现在按本机时钟走，联网后会自动校准。")
                            .font(.system(size: 11.5))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundStyle(capsule.sealedWithStandardTime ? Theme.muted : Theme.amber)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Button {
                        shareItems = SealShareItems.sealed(capsule, now: now)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 12, weight: .semibold))
                            Text("分享封存纪念卡")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .foregroundStyle(Theme.brass)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Theme.brass.opacity(0.35), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)

                    Text("分享出去的只有封存时长和解锁时刻，信里的内容不会离开这台 iPhone。")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button(role: .destructive) {
                    confirmDelete = true
                } label: {
                    Text("删除这颗胶囊")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(Theme.wax)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.waxSoft))
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 28)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - 上半部分

    private func hero(for capsule: TimeCapsule, state: CapsuleState, now: Date) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 14) {
                WaxSeal(broken: state != .sealed, size: 76)
                VStack(alignment: .leading, spacing: 5) {
                    Text(capsule.title.isEmpty ? "未命名胶囊" : capsule.title)
                        .font(Theme.display(21, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 6) {
                        Text(capsule.mood.label)
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(Theme.brass)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Theme.brassSoft))
                        if capsule.isDemo {
                            Text("示例")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(Theme.muted)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
                        }
                    }
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 0) {
                metaCell(title: "封存于", value: TimeText.dateTime(capsule.sealedAt))
                Rectangle().fill(Theme.line2).frame(width: 1, height: 30)
                metaCell(title: "解锁于", value: TimeText.dateTime(capsule.unlockAt))
            }
            .padding(.vertical, 9)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card2))
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.card))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(state == .opened ? Theme.brass.opacity(0.3) : Theme.line, lineWidth: 1)
        )
    }

    private func metaCell(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.system(size: 9.5))
                .tracking(1)
                .foregroundStyle(Theme.muted)
            Text(value)
                .font(Theme.mono(11.5, weight: .medium))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - 未到期

    private func lockedNote(live: Date, capsule: TimeCapsule) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 7) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 12, weight: .semibold))
                Text("火漆完好，内容被锁在时间后面")
                    .font(.system(size: 13, weight: .bold))
            }
            .foregroundStyle(Theme.wax)

            Text("到期会自动解封，现在谁也看不到——包括你。正文与图片在解锁前不会读出、也不会显示。")
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(3)

            Text("封存时长 \(capsule.spanText(now: live))")
                .font(Theme.mono(11))
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.waxSoft))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.wax.opacity(0.18), lineWidth: 1))
    }

    // MARK: - 到期可揭

    private func readyBlock(capsule: TimeCapsule, now: Date) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                Text("到期了。火漆可以在这里揭开了。")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(Theme.ok)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 13)
            .padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.okSoft))

            Button(action: { breakSeal(capsule) }) {
                HStack(spacing: 7) {
                    Image(systemName: "seal")
                        .font(.system(size: 15, weight: .semibold))
                    Text(breaking ? "开封中…" : "揭开封存")
                }
            }
            .buttonStyle(InkButtonStyle(background: Theme.brass, foreground: Color(hex: "FFF6EE")))
            .disabled(breaking)

            Text("封存了 \(capsule.spanText(now: now))")
                .font(Theme.mono(11))
                .foregroundStyle(Theme.muted)
        }
    }

    // MARK: - 已开封

    private func openedBlock(capsule: TimeCapsule) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 12) {
                Text(capsule.body)
                    .font(.system(size: 15.5))
                    .foregroundStyle(Theme.ink)
                    .lineSpacing(6)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)

                if let image = ImageStore.load(capsule.imageName) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                Rectangle().fill(Theme.line2).frame(height: 1)

                Text("封存于 \(TimeText.dateTime(capsule.sealedAt)) · 开封于 \(TimeText.dateTime(capsule.openedAt ?? Date()))")
                    .font(Theme.mono(10.5))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.card)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Theme.brass.opacity(0.22), lineWidth: 1)
                    )
            )

            HStack(spacing: 10) {
                Button {
                    UIPasteboard.general.string = capsule.body
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation { copied = true }
                    Task {
                        try? await Task.sleep(nanoseconds: 1_600_000_000)
                        withAnimation { copied = false }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 12, weight: .semibold))
                        Text(copied ? "已复制" : "复制正文")
                    }
                }
                .buttonStyle(GhostButtonStyle())

                if let exportURL {
                    ShareLink(item: exportURL) {
                        HStack(spacing: 6) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 12, weight: .semibold))
                            Text("导出 .txt")
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .foregroundStyle(Theme.ink2)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
                    }
                }
            }

            Button {
                shareItems = SealShareItems.opened(capsule)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 12, weight: .semibold))
                    Text("分享解锁纪念卡给朋友")
                        .font(.system(size: 14, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .foregroundStyle(Theme.brass)
                .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Theme.brass.opacity(0.35), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            Text("纪念卡只写封存时长和开封时刻；信里的字和图片都不会被带出去。")
                .font(.system(size: 11))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - 动作

    private func breakSeal(_ capsule: TimeCapsule) {
        guard !breaking else { return }
        breaking = true
        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
        withAnimation(.easeInOut(duration: 0.55)) {
            store.open(capsule.id, at: clock.now())
        }
        Task {
            try? await Task.sleep(nanoseconds: 650_000_000)
            breaking = false
            prepareExport()
        }
    }

    /// 导出用的 .txt：抬头三行加正文，存到临时目录再交给分享面板。
    private func prepareExport() {
        guard let capsule, capsule.openedAt != nil else {
            exportURL = nil
            return
        }
        let text = """
        \(capsule.title)

        封存于 \(TimeText.dateTime(capsule.sealedAt))
        解锁于 \(TimeText.dateTime(capsule.unlockAt))
        开封于 \(TimeText.dateTime(capsule.openedAt ?? capsule.unlockAt))

        \(capsule.body)

        — EpochSeal · @Qgg1688
        """
        let safeName = capsule.title
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let name = (safeName.isEmpty ? "EpochSeal" : String(safeName.prefix(28)))
            + "-" + TimeText.fileStamp(capsule.sealedAt) + ".txt"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        do {
            try text.write(to: url, atomically: true, encoding: .utf8)
            exportURL = url
        } catch {
            exportURL = nil
        }
    }
}
