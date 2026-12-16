import Foundation

/// 封存时选的情绪标签，四类就够，多了反而挑花眼。
enum MoodTag: String, Codable, CaseIterable, Identifiable {
    case futureSelf
    case goal
    case memory
    case secret

    var id: String { rawValue }

    var label: String {
        switch self {
        case .futureSelf: return "致未来的自己"
        case .goal: return "目标立誓"
        case .memory: return "纪念留存"
        case .secret: return "秘密存档"
        }
    }

    var symbol: String {
        switch self {
        case .futureSelf: return "paperplane.fill"
        case .goal: return "flag.fill"
        case .memory: return "sparkles"
        case .secret: return "lock.fill"
        }
    }
}

/// 一颗胶囊的三种状态：还锁着、到期可揭、已开封。
enum CapsuleState {
    case sealed
    case ready
    case opened

    var label: String {
        switch self {
        case .sealed: return "封存中"
        case .ready: return "可开封"
        case .opened: return "已开封"
        }
    }

    var englishLabel: String {
        switch self {
        case .sealed: return "Still Sealed"
        case .ready: return "Ready to Open"
        case .opened: return "Opened"
        }
    }
}

/// 一颗时间胶囊。正文与图片只有在开封之后才会被读到界面上。
struct TimeCapsule: Identifiable, Codable, Hashable {
    var id: UUID
    var title: String
    var mood: MoodTag
    var body: String
    var sealedAt: Date
    var unlockAt: Date
    var openedAt: Date?
    var imageName: String?
    var isDemo: Bool
    /// 封存那一刻是否已经由联网标准时间校准。
    var sealedWithStandardTime: Bool

    init(id: UUID = UUID(),
         title: String,
         mood: MoodTag,
         body: String,
         sealedAt: Date,
         unlockAt: Date,
         openedAt: Date? = nil,
         imageName: String? = nil,
         isDemo: Bool = false,
         sealedWithStandardTime: Bool = true) {
        self.id = id
        self.title = title
        self.mood = mood
        self.body = body
        self.sealedAt = sealedAt
        self.unlockAt = unlockAt
        self.openedAt = openedAt
        self.imageName = imageName
        self.isDemo = isDemo
        self.sealedWithStandardTime = sealedWithStandardTime
    }

    func state(now: Date) -> CapsuleState {
        if openedAt != nil { return .opened }
        return now >= unlockAt ? .ready : .sealed
    }

    func countdown(now: Date) -> Countdown {
        Countdown(unlockAt: unlockAt, now: now)
    }

    /// 封存了多少天：已开封按开封那一刻算，未开封按当前（或到期）时刻算。
    func sealedDays(now: Date) -> Int {
        let end = openedAt ?? min(now, unlockAt)
        return max(0, Int(end.timeIntervalSince(sealedAt) / 86_400))
    }

    /// 封存时长文案：不足一天按分钟说。
    func spanText(now: Date) -> String {
        let days = sealedDays(now: now)
        if days >= 1 { return "\(days) 天" }
        let end = openedAt ?? now
        let minutes = max(1, Int(end.timeIntervalSince(sealedAt) / 60))
        return "\(minutes) 分钟"
    }
}

/// 首页三联数字。
struct CapsuleStats {
    var sealed = 0
    var opened = 0
    var sealedDays = 0

    init(capsules: [TimeCapsule], now: Date) {
        for capsule in capsules {
            switch capsule.state(now: now) {
            case .sealed, .ready:
                sealed += 1
            case .opened:
                opened += 1
            }
            sealedDays += capsule.sealedDays(now: now)
        }
    }
}
