import SwiftUI

/// 档案柜里一行：火漆、标题、封存日与情绪标签，再加倒计时或开封标记。
struct CapsuleRowView: View {
    @EnvironmentObject private var clock: NetworkClock

    let capsule: TimeCapsule
    var action: () -> Void

    private var state: CapsuleState { capsule.state(now: clock.now()) }

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: 12) {
                WaxSeal(broken: state != .sealed, size: 46)
                    .padding(.top, 2)

                VStack(alignment: .leading, spacing: 4) {
                    Text(capsule.title.isEmpty ? "未命名胶囊" : capsule.title)
                        .font(.system(size: 15.5, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 6) {
                        Text("封存于 \(TimeText.day(capsule.sealedAt))")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.muted)
                        Circle()
                            .fill(Theme.muted.opacity(0.5))
                            .frame(width: 2.5, height: 2.5)
                        HStack(spacing: 3) {
                            Image(systemName: capsule.mood.symbol)
                                .font(.system(size: 8.5, weight: .bold))
                            Text(capsule.mood.label)
                                .font(.system(size: 10.5, weight: .semibold))
                        }
                        .foregroundStyle(Theme.brass)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Theme.brassSoft))
                    }

                    statusLine
                        .padding(.top, 4)
                }

                Spacer(minLength: 4)

                trailing
                    .padding(.top, 6)
            }
            .padding(13)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Theme.card)
                    RadialGradient(colors: [(state == .sealed ? Theme.wax : Theme.brass).opacity(0.10), .clear],
                                   center: UnitPoint(x: 1, y: 0),
                                   startRadius: 2,
                                   endRadius: 320)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(state == .opened ? Theme.brass.opacity(0.28) : Theme.line, lineWidth: 1)
            )
            .shadow(color: Theme.ink.opacity(0.06), radius: 12, x: 0, y: 6)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var statusLine: some View {
        switch state {
        case .sealed:
            TimelineView(.periodic(from: Date(), by: 1)) { _ in
                CountdownStrip(countdown: capsule.countdown(now: clock.now()))
            }
        case .ready:
            DoneChip(text: "已到期 · 可以开封")
        case .opened:
            DoneChip(text: capsule.sealedDays(now: clock.now()) >= 1
                     ? "已开封 · 封存 \(capsule.sealedDays(now: clock.now())) 天"
                     : "已开封")
        }
    }

    @ViewBuilder
    private var trailing: some View {
        switch state {
        case .sealed:
            HStack(spacing: 3.5) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 9, weight: .bold))
                Text("锁定")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.4)
            }
            .foregroundStyle(Theme.wax)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(Theme.waxSoft))
            .overlay(Capsule().stroke(Theme.wax.opacity(0.24), lineWidth: 1))
        case .ready, .opened:
            Image(systemName: "chevron.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.brass.opacity(0.75))
        }
    }
}

/// 「已到期 / 已开封」的小绿标。
struct DoneChip: View {
    let text: String

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "checkmark")
                .font(.system(size: 9, weight: .bold))
            Text(text)
                .font(.system(size: 11.5, weight: .semibold))
        }
        .foregroundStyle(Theme.ok)
        .padding(.horizontal, 9)
        .padding(.vertical, 3)
        .background(Capsule().fill(Theme.okSoft))
        .overlay(Capsule().stroke(Theme.ok.opacity(0.24), lineWidth: 1))
    }
}
