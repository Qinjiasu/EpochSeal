import SwiftUI
import UIKit

/// 外观：跟随系统 / 白天 / 晚上。手动选的那一档记在本机，下次打开还是它。
enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "白天"
        case .dark: return "晚上"
        }
    }

    var symbol: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// 全 App 共用的一份外观状态：改一次，根视图和弹出层立刻换色。
@MainActor
final class AppearanceStore: ObservableObject {
    static let shared = AppearanceStore()

    static let defaultsKey = "epochseal.appearance"

    private let defaults: UserDefaults

    @Published private(set) var mode: AppAppearance = .system

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.string(forKey: Self.defaultsKey) ?? ""
        mode = AppAppearance(rawValue: stored) ?? .system
    }

    var colorScheme: ColorScheme? { mode.colorScheme }

    func select(_ next: AppAppearance) {
        guard next != mode else { return }
        mode = next
        defaults.set(next.rawValue, forKey: Self.defaultsKey)
    }

    /// 顶栏那颗一键按钮：现在是晚上就切回白天，否则切到晚上。
    func toggle(currentlyDark: Bool) {
        select(currentlyDark ? .light : .dark)
    }
}

/// 把当前外观落到这一层视图上（主界面与各个弹出层共用）。
private struct AppearanceModifier: ViewModifier {
    @EnvironmentObject private var appearance: AppearanceStore

    func body(content: Content) -> some View {
        content.preferredColorScheme(appearance.colorScheme)
    }
}

extension View {
    /// 让这一层（通常是弹出的 sheet）跟主界面同一套明暗。
    func appAppearance() -> some View {
        modifier(AppearanceModifier())
    }
}

/// 顶栏右上角的 ☀️ / 🌙：亮着时显示月亮，暗着时显示太阳，按一下就换。
struct ThemeToggleButton: View {
    var size: CGFloat = 32
    var corner: CGFloat? = nil

    @EnvironmentObject private var appearance: AppearanceStore
    @Environment(\.colorScheme) private var colorScheme

    private var isDark: Bool {
        switch appearance.mode {
        case .dark: return true
        case .light: return false
        case .system: return colorScheme == .dark
        }
    }

    private var radius: CGFloat { corner ?? size / 2 }

    var body: some View {
        Button {
            appearance.toggle(currentlyDark: isDark)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Image(systemName: isDark ? "sun.max.fill" : "moon.fill")
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundStyle(isDark ? Theme.brass2 : Theme.ink2)
                .frame(width: size, height: size)
                .background(RoundedRectangle(cornerRadius: radius).fill(Theme.card))
                .overlay(RoundedRectangle(cornerRadius: radius).stroke(Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isDark ? "切换到白天模式" : "切换到晚上模式")
    }
}

/// 设置页里的三段选择：跟随系统 / 白天 / 晚上。
struct AppearancePicker: View {
    var tint: Color = Theme.brass

    @EnvironmentObject private var appearance: AppearanceStore

    var body: some View {
        HStack(spacing: 6) {
            ForEach(AppAppearance.allCases) { mode in
                chip(mode)
            }
        }
    }

    private func chip(_ mode: AppAppearance) -> some View {
        let isOn = appearance.mode == mode
        return Button {
            appearance.select(mode)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: mode.symbol)
                    .font(.system(size: 13, weight: .semibold))
                Text(mode.label)
                    .font(.system(size: 11.5, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .foregroundStyle(isOn ? Color.adaptive(light: "FFF6EE", dark: "1A2130") : Theme.ink2)
            .background(RoundedRectangle(cornerRadius: 10).fill(isOn ? tint : Theme.card2))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isOn ? Color.clear : Theme.line, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(mode.label)
    }
}
