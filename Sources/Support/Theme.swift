import SwiftUI

/// 档案纸、黄铜与火漆的配色：与 Mini-App 预览同一套颜色，深色模式另取一档。
///
/// 全部写成只读计算属性：既跟着系统的深浅色走，也不留下共享的可变状态。
enum Theme {
    // 纸面
    static var paper: Color { .adaptive(light: "EDE4D4", dark: "080C13") }
    static var paper2: Color { .adaptive(light: "E3D8C4", dark: "0C1220") }
    static var card: Color { .adaptive(light: "FBF7EF", dark: "111826") }
    static var card2: Color { .adaptive(light: "F4EDDF", dark: "161F2E") }

    // 墨水
    static var ink: Color { .adaptive(light: "1A2130", dark: "EDE6D6") }
    static var ink2: Color { .adaptive(light: "495264", dark: "B7BECD") }
    static var muted: Color { .adaptive(light: "84796A", dark: "8A93A4") }
    static var line: Color { .adaptive(light: "DCD2BE", dark: "2C3546") }
    static var line2: Color { .adaptive(light: "E9E0CE", dark: "232C3C") }

    // 深蓝表盘
    static var deep: Color { Color(hex: "111B2B") }
    static var deep2: Color { Color(hex: "0A1220") }

    // 黄铜 / 火漆 / 已到期
    static var brass: Color { .adaptive(light: "8F6224", dark: "D9A95D") }
    static var brass2: Color { .adaptive(light: "C3934A", dark: "E7C284") }
    static var brassSoft: Color { .adaptive(light: "F1E6D2", dark: "2A2317") }
    static var wax: Color { .adaptive(light: "A32B25", dark: "D0524A") }
    static var wax2: Color { .adaptive(light: "C4453B", dark: "E2756C") }
    static var waxSoft: Color { .adaptive(light: "F6E3DE", dark: "331B18") }
    static var ok: Color { .adaptive(light: "2C7551", dark: "63C79C") }
    static var okSoft: Color { .adaptive(light: "E3EFE8", dark: "18291F") }
    static var amber: Color { .adaptive(light: "9A6414", dark: "DDAA55") }

    // 付费墙（深蓝配金）
    static var proTop: Color { Color(hex: "152238") }
    static var proBottom: Color { Color(hex: "0A1220") }
    static var proText: Color { Color(hex: "F1EAD9") }
    static var proGold: Color { Color(hex: "D9A95D") }
    static var proGoldSoft: Color { Color(hex: "F0D3A2") }

    static let corner: CGFloat = 16

    static func display(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func text(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
}
