import SwiftUI

/// 碰到免费额度或 Pro 功能时弹出来的付费墙。
struct ProPaywallView: View {
    let reason: String

    @EnvironmentObject private var storeManager: StoreManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(spacing: 9) {
                    Text("EPOCHSEAL PRO")
                        .font(Theme.mono(10, weight: .medium))
                        .tracking(2.6)
                        .foregroundStyle(Theme.brass)

                    Text("¥8.00 / $0.99 终身版 · 一次买断")
                        .font(Theme.display(21, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 18)

                    Text("无订阅、无续费 · 支持家人共享")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.muted)

                    Text(reason)
                        .font(.system(size: 12.5))
                        .foregroundStyle(Theme.ink2)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 26)
                        .padding(.top, 2)
                }
                .padding(.top, 18)

                VStack(alignment: .leading, spacing: 13) {
                    featureRow(icon: "infinity",
                               title: "无限时间胶囊",
                               detail: "免费版 \(CapsuleStore.freeLimit) 颗，Pro 想封多少封多少")
                    featureRow(icon: "photo",
                               title: "图片附件一起封",
                               detail: "照片压好存进本机沙盒，和信一起锁到解锁那天")
                    featureRow(icon: "bell.badge",
                               title: "到期本地通知",
                               detail: "到点提醒你回来揭火漆，通知只在本机排定")
                    featureRow(icon: "person.2",
                               title: "支持家人共享",
                               detail: "同一家庭组共用一次买断，后续版本不再收费")
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Theme.card)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
                )
                .padding(.horizontal, 16)

                Spacer(minLength: 0)

                if let error = storeManager.errorMessage {
                    Text(error)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.wax)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                VStack(spacing: 12) {
                    Button {
                        Task {
                            let success = await storeManager.purchasePro()
                            if success { dismiss() }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            if storeManager.isPurchasing {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(Theme.paper)
                            } else {
                                Text("以 \(storeManager.displayPrice) 解锁终身版")
                                    .font(.system(size: 16, weight: .bold))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .foregroundStyle(Theme.paper)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.ink))
                    }
                    .buttonStyle(.plain)
                    .disabled(storeManager.isPurchasing)

                    HStack(spacing: 22) {
                        Button("恢复购买") {
                            Task {
                                await storeManager.restorePurchases()
                                if storeManager.isPro { dismiss() }
                            }
                        }
                        Button("以后再说") { dismiss() }
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.muted)
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 14)
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                        .font(.system(size: 14, weight: .semibold))
                }
            }
        }
        .presentationDetents([.large])
    }

    private func featureRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.wax)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(detail)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
