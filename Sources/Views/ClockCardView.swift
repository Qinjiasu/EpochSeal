import SwiftUI

/// 标准时间表盘：大号等宽数字、转动的秒针，下面写清校时来源。
struct ClockCardView: View {
    @EnvironmentObject private var clock: NetworkClock
    let now: Date

    private var parts: (hour: String, minute: String, second: String) {
        let comps = TimeText.calendar.dateComponents([.hour, .minute, .second], from: now)
        return (String(format: "%02d", comps.hour ?? 0),
                String(format: "%02d", comps.minute ?? 0),
                String(format: "%02d", comps.second ?? 0))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                Text("Standard Time · 标准时间")
                    .font(Theme.display(10.5, weight: .semibold))
                    .tracking(2.6)
                    .foregroundStyle(Color(hex: "9C9078"))
                    .lineLimit(1)

                Spacer(minLength: 8)

                Button {
                    Task { await clock.calibrate() }
                } label: {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(dotColor)
                            .frame(width: 6, height: 6)
                            .overlay(Circle().stroke(dotColor.opacity(0.18), lineWidth: 3))
                        Text(clock.badgeText)
                            .font(.system(size: 10.5, weight: .semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(pillTextColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        Capsule().fill(pillBackground)
                    )
                    .overlay(Capsule().stroke(pillStroke, lineWidth: 1))
                }
                .buttonStyle(.plain)
                .disabled(clock.status == .syncing)
            }

            HStack(alignment: .bottom, spacing: 12) {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text("\(parts.hour):\(parts.minute):")
                        .font(Theme.mono(46, weight: .bold))
                        .tracking(-1.8)
                        .foregroundStyle(Color(hex: "F6F1E4"))
                    Text(parts.second)
                        .font(Theme.mono(34, weight: .bold))
                        .foregroundStyle(Theme.proGold)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)

                Spacer(minLength: 0)

                ClockDial(date: now)
                    .frame(width: 54, height: 54)
                    .padding(.bottom, 3)
            }
            .padding(.top, 8)

            HStack(spacing: 9) {
                Text(TimeText.clockDate(now))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: "E9E4D6"))
                Text(TimeText.timezoneLabel(now))
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color(hex: "98A0AE"))
            }
            .padding(.top, 8)

            Rectangle()
                .fill(LinearGradient(colors: [Theme.proGold.opacity(0.34), Color.white.opacity(0.06)],
                                     startPoint: .leading,
                                     endPoint: .trailing))
                .frame(height: 1)
                .padding(.vertical, 10)

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("UNIX EPOCH")
                    .font(Theme.display(9, weight: .semibold))
                    .tracking(1.8)
                    .foregroundStyle(Color(hex: "8E8676"))
                Text(TimeText.unixEpoch(now))
                    .font(Theme.mono(12.5, weight: .medium))
                    .foregroundStyle(Color(hex: "C0B49B"))

                Spacer(minLength: 6)

                Text(clock.sourceText)
                    .font(.system(size: 10))
                    .foregroundStyle(clock.isOffline ? Theme.proGold.opacity(0.9) : Color(hex: "8B93A2"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .padding(16)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(LinearGradient(colors: [Color(hex: "152238"), Color(hex: "0B1420"), Color(hex: "131E30")],
                                         startPoint: .topLeading,
                                         endPoint: .bottomTrailing))
                RadialGradient(colors: [Color(hex: "D9A95D").opacity(0.20), .clear],
                               center: UnitPoint(x: 0.95, y: 0.02),
                               startRadius: 2,
                               endRadius: 260)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color(hex: "D9A95D").opacity(0.16), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.22), radius: 18, x: 0, y: 10)
    }

    private var dotColor: Color {
        switch clock.status {
        case .synced: return Color(hex: "6ED3A9")
        case .syncing: return Color(hex: "C9A05C")
        case .offline, .unverified: return Color(hex: "C9A05C")
        }
    }

    private var pillTextColor: Color {
        clock.status == .synced ? Color(hex: "BFE9D6") : Color(hex: "CFC6B2")
    }

    private var pillBackground: Color {
        clock.status == .synced ? Color(hex: "78DCB4").opacity(0.10) : Color.white.opacity(0.06)
    }

    private var pillStroke: Color {
        clock.status == .synced ? Color(hex: "78DCB4").opacity(0.32) : Color.white.opacity(0.20)
    }
}

/// 小秒针盘：一圈刻度加一根随秒走动的指针。
struct ClockDial: View {
    let date: Date

    private var angle: Double {
        let comps = TimeText.calendar.dateComponents([.second, .nanosecond], from: date)
        let seconds = Double(comps.second ?? 0) + Double(comps.nanosecond ?? 0) / 1_000_000_000
        return seconds * 6
    }

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.16), lineWidth: 1.2)
                Circle()
                    .stroke(Color.white.opacity(0.30),
                            style: StrokeStyle(lineWidth: 2.2, dash: [1.6, 3.2]))
                    .padding(size * 0.08)
                ZStack {
                    Capsule()
                        .fill(Theme.proGold)
                        .frame(width: 2.2, height: size * 0.30)
                        .offset(y: -size * 0.15)
                }
                .frame(width: size, height: size)
                .rotationEffect(.degrees(angle))
                Circle()
                    .fill(Theme.proGold)
                    .frame(width: 5, height: 5)
            }
            .frame(width: size, height: size)
        }
    }
}
