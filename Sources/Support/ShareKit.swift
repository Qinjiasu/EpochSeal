import SwiftUI
import UIKit

/// 一段文字，或者文字加一张纪念卡图片，交给系统分享面板。
struct ShareItems: Identifiable {
    let id = UUID()
    let items: [Any]
}

struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

/// 封存时长：满一天按天说，不满一天按小时、分钟说。
struct SealSpan {
    let value: Int
    let unit: String

    init(sealedAt: Date, end: Date) {
        let seconds = max(0, end.timeIntervalSince(sealedAt))
        let days = Int(seconds / 86_400)
        if days >= 1 {
            value = days
            unit = "天"
        } else if seconds >= 3_600 {
            value = Int(seconds / 3_600)
            unit = "小时"
        } else {
            value = max(1, Int(seconds / 60))
            unit = "分钟"
        }
    }

    var text: String { "\(value) \(unit)" }
}

/// 分享文案：绝不带胶囊正文与标题，只讲封存时长、解锁时刻和 App 本身。
enum SealShare {
    static let site = "https://qinjiasu.github.io/EpochSeal/"

    static let invite = """
    EpochSeal —— 给未来的自己写封信，盖上火漆锁进时间胶囊：不到解锁那一刻，谁也看不到，包括你自己。时间按联网标准时间校准，改手机时间也提前不了。

    iPhone 下载：\(site)
    作者 𝕏：@Qgg1688
    """

    static func sealed(_ span: SealSpan, unlockAt: Date) -> String {
        """
        我在 EpochSeal 封存了一颗时间胶囊：\(span.text)后依然封着，要到 \(TimeText.dateTime(unlockAt)) 才解锁。在那之前谁也看不到里面写了什么。

        给自己留个念想，你也可以写一封：\(site)
        作者 𝕏：@Qgg1688
        """
    }

    static func opened(_ span: SealSpan, at date: Date) -> String {
        """
        封了 \(span.text)，我在 EpochSeal 揭开了那颗时间胶囊（\(TimeText.dateTime(date))）。信里的内容只属于我自己，这里只是一张纪念卡。

        给未来的自己写封信：\(site)
        作者 𝕏：@Qgg1688
        """
    }
}

/// 一颗胶囊的分享内容：先一张固定的纪念卡图片，再一段说明文字。
@MainActor
enum SealShareItems {
    static func sealed(_ capsule: TimeCapsule, now: Date) -> ShareItems {
        let end = min(now, capsule.unlockAt)
        let span = SealSpan(sealedAt: capsule.sealedAt, end: end)
        var items: [Any] = [SealShare.sealed(span, unlockAt: capsule.unlockAt)]
        if let image = MemorialCard.image(span: span, unlockAt: capsule.unlockAt, openedAt: nil) {
            items.insert(image, at: 0)
        }
        return ShareItems(items: items)
    }

    static func opened(_ capsule: TimeCapsule) -> ShareItems {
        let openedAt = capsule.openedAt ?? capsule.unlockAt
        let span = SealSpan(sealedAt: capsule.sealedAt, end: openedAt)
        var items: [Any] = [SealShare.opened(span, at: openedAt)]
        if let image = MemorialCard.image(span: span, unlockAt: capsule.unlockAt, openedAt: openedAt) {
            items.insert(image, at: 0)
        }
        return ShareItems(items: items)
    }
}

/// 纪念卡的画面：深蓝档案纸、黄铜边、一枚火漆印加封存时长。
///
/// 颜色全写死在这里，不跟深浅色走——分享出去的那张图不该因为别人手机是深色就变色。
struct MemorialCardView: View {
    let span: SealSpan
    let unlockAt: Date
    let openedAt: Date?

    let ink = Color(hex: "F1EAD9")
    let muted = Color(hex: "A9A08C")
    let gold = Color(hex: "D9A95D")

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text("EPOCHSEAL")
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .tracking(4)
                    .foregroundStyle(gold)
                Spacer(minLength: 0)
                Text("时间胶囊")
                    .font(.system(size: 12, weight: .medium, design: .serif))
                    .foregroundStyle(muted)
            }

            Spacer(minLength: 12)

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(colors: [Color(hex: "E2705F"), Color(hex: "A32B25")],
                                       center: UnitPoint(x: 0.35, y: 0.28),
                                       startRadius: 1, endRadius: 60)
                    )
                Circle()
                    .stroke(Color(hex: "F1EAD9").opacity(0.22), lineWidth: 1.5)
                    .padding(7)
                Text(openedAt == nil ? "封" : "开")
                    .font(.system(size: 30, weight: .bold, design: .serif))
                    .foregroundStyle(Color(hex: "FFE9DC"))
            }
            .frame(width: 88, height: 88)

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(span.value)")
                    .font(.system(size: 64, weight: .bold, design: .monospaced))
                    .foregroundStyle(ink)
                Text(span.unit)
                    .font(.system(size: 20, weight: .medium, design: .serif))
                    .foregroundStyle(muted)
            }
            .padding(.top, 18)

            Text(openedAt == nil ? "封存至今" : "封存期满，已经开封")
                .font(.system(size: 14, weight: .semibold, design: .serif))
                .foregroundStyle(gold)
                .padding(.top, 4)

            Text(openedAt == nil
                 ? "解锁于 \(TimeText.dateTime(unlockAt))"
                 : "开封于 \(TimeText.dateTime(openedAt ?? unlockAt))")
                .font(.system(size: 13, weight: .regular, design: .monospaced))
                .foregroundStyle(muted)
                .padding(.top, 12)

            Spacer(minLength: 12)

            Rectangle()
                .fill(gold.opacity(0.3))
                .frame(height: 1)

            Text("给未来的自己写封信 · EpochSeal")
                .font(.system(size: 12, weight: .medium, design: .serif))
                .foregroundStyle(muted)
                .padding(.top, 12)
        }
        .padding(30)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            LinearGradient(colors: [Color(hex: "152238"), Color(hex: "0A1220")],
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 2)
                .stroke(gold.opacity(0.35), lineWidth: 1)
                .padding(10)
        )
    }
}

/// 把纪念卡画面渲染成 PNG 用的图片。
@MainActor
enum MemorialCard {
    static func image(span: SealSpan, unlockAt: Date, openedAt: Date?) -> UIImage? {
        let card = MemorialCardView(span: span, unlockAt: unlockAt, openedAt: openedAt)
            .frame(width: 540, height: 720)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 2
        return renderer.uiImage
    }
}
