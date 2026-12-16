import SwiftUI

/// 有点不规则的火漆蜡块：圆的半径带一点起伏，看起来像手指压出来的。
struct WaxBlob: Shape {
    var seed: Double = 0.4

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        var path = Path()
        let steps = 72
        for step in 0...steps {
            let angle = Double(step) / Double(steps) * 2 * .pi
            let wobble = 1 + 0.035 * sin(angle * 3 + seed) + 0.022 * cos(angle * 5 - seed)
            let point = CGPoint(x: center.x + CGFloat(cos(angle) * radius * wobble),
                                y: center.y + CGFloat(sin(angle) * radius * wobble))
            if step == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }
}

/// 火漆印章：完整时是封，揭开后裂开一道缝。
struct WaxSeal: View {
    var broken: Bool = false
    var size: CGFloat = 46
    var glyph: String? = nil

    private var text: String { glyph ?? (broken ? "开" : "封") }

    private var colors: [Color] {
        if broken {
            return [Color(hex: "C9866F"), Color(hex: "A75A4B"), Color(hex: "8C4237"), Color(hex: "5E2A22")]
        }
        return [Color(hex: "E2705F"), Theme.wax2, Theme.wax, Color(hex: "7C1C18")]
    }

    var body: some View {
        ZStack {
            WaxBlob(seed: broken ? 1.9 : 0.4)
                .fill(RadialGradient(colors: colors,
                                     center: UnitPoint(x: 0.34, y: 0.28),
                                     startRadius: 1,
                                     endRadius: size))
                .shadow(color: Color(hex: "8C1E19").opacity(broken ? 0.28 : 0.42),
                        radius: size * 0.16, x: 0, y: size * 0.1)

            WaxBlob(seed: broken ? 1.9 : 0.4)
                .stroke(Color.white.opacity(broken ? 0.16 : 0.22), lineWidth: 1)
                .padding(size * 0.14)

            if broken {
                Path { path in
                    path.move(to: CGPoint(x: size * 0.5, y: size * 0.08))
                    path.addLine(to: CGPoint(x: size * 0.44, y: size * 0.42))
                    path.addLine(to: CGPoint(x: size * 0.54, y: size * 0.58))
                    path.addLine(to: CGPoint(x: size * 0.48, y: size * 0.94))
                }
                .stroke(Color(hex: "3C100C").opacity(0.75), lineWidth: 1.4)
                .rotationEffect(.degrees(6))
            }

            Text(text)
                .font(.system(size: size * 0.34, weight: .bold, design: .serif))
                .foregroundStyle(Color(hex: "FFE9DC").opacity(broken ? 0.88 : 1))
                .shadow(color: Color(hex: "5A0E0A").opacity(0.55), radius: 0.6, x: 0, y: 0.8)
        }
        .frame(width: size, height: size)
        .opacity(broken ? 0.95 : 1)
    }
}

/// 右上角的 PRO / FREE 小章。
struct ProChip: View {
    let isPro: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(isPro ? "PRO" : "FREE")
                .font(Theme.mono(12, weight: .bold))
                .tracking(1)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .foregroundStyle(isPro ? Color(hex: "1A2130") : Theme.muted)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(isPro
                              ? AnyShapeStyle(LinearGradient(colors: [Theme.proGoldSoft, Theme.proGold],
                                                             startPoint: .top,
                                                             endPoint: .bottom))
                              : AnyShapeStyle(Theme.card))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(isPro ? Theme.proGold : Theme.line, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

/// 筛选条上的一颗胶囊按钮。
struct FilterChip: View {
    let title: String
    let count: Int
    let isOn: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                Text("\(count)")
                    .font(Theme.mono(11, weight: .semibold))
                    .foregroundStyle(isOn ? Theme.paper.opacity(0.75) : Theme.muted)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .foregroundStyle(isOn ? Theme.paper : Theme.ink2)
            .background(Capsule().fill(isOn ? Theme.ink : Theme.card))
            .overlay(Capsule().stroke(isOn ? Color.clear : Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

/// 小标题：大写手工字距，下面一条细线。
struct SectionLabel: View {
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(Theme.mono(10, weight: .medium))
                .tracking(1.8)
                .foregroundStyle(Theme.muted)
            Spacer(minLength: 8)
            if let trailing {
                Text(trailing)
                    .font(Theme.mono(11))
                    .foregroundStyle(Theme.muted)
            }
        }
        .padding(.bottom, 7)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Theme.line).frame(height: 1)
        }
    }
}

/// 档案卡片外框。
struct PaperCard<Content: View>: View {
    var padding: CGFloat
    var background: Color
    let content: Content

    init(padding: CGFloat = 14, background: Color = Theme.card, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.background = background
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .background(RoundedRectangle(cornerRadius: Theme.corner).fill(background))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner).stroke(Theme.line, lineWidth: 1)
            )
    }
}

/// 倒计时：天 / 时 / 分 / 秒，数字走等宽体。
struct CountdownStrip: View {
    let countdown: Countdown
    var compact: Bool = false

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            cell(value: "\(countdown.days)", unit: "天", big: true)
            separator
            cell(value: String(format: "%02d", countdown.hours), unit: "时")
            separator
            cell(value: String(format: "%02d", countdown.minutes), unit: "分")
            separator
            cell(value: String(format: "%02d", countdown.seconds), unit: "秒")
        }
    }

    private var separator: some View {
        Text(":")
            .font(Theme.mono(11))
            .foregroundStyle(Theme.muted.opacity(0.55))
            .padding(.bottom, 1)
    }

    private func cell(value: String, unit: String, big: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text(value)
                .font(Theme.mono(compact ? 15 : (big ? 19 : 17), weight: .bold))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
            Text(unit)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(Theme.muted)
        }
    }
}

/// 底部一行安静小字，含常驻的 @Qgg1688 入口。
struct XFooter: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 8) {
            Button {
                if let url = URL(string: "https://x.com/Qgg1688") {
                    openURL(url)
                }
            } label: {
                HStack(spacing: 7) {
                    Text("𝕏").font(.system(size: 15, weight: .bold))
                    Text("Follow").font(.system(size: 13.5))
                    Text("@Qgg1688").font(Theme.mono(13.5, weight: .bold))
                    Text("on X").font(.system(size: 13.5))
                }
                .foregroundStyle(Theme.ink2)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Capsule().fill(Theme.card))
                .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
            }
            .buttonStyle(.plain)

            Text("EpochSeal · 所有内容只保存在这台 iPhone 里")
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 10)
    }
}

/// 全局按钮样式：填满宽度的墨色主按钮。
struct InkButtonStyle: ButtonStyle {
    var background: Color = Theme.ink
    var foreground: Color = Theme.paper

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .foregroundStyle(foreground)
            .background(RoundedRectangle(cornerRadius: 14).fill(background))
            .opacity(configuration.isPressed ? 0.86 : 1)
    }
}

/// 浅色的次级按钮。
struct GhostButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .foregroundStyle(Theme.ink2)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line, lineWidth: 1))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
