import Combine
import Foundation

/// 胶囊档案柜：一份 JSON 加上一个图片文件夹，全部躺在应用自己的沙盒里。
@MainActor
final class CapsuleStore: ObservableObject {
    /// 免费版最多封存几颗（示例胶囊不算）。
    static let freeLimit = 2

    @Published private(set) var capsules: [TimeCapsule] = []
    @Published private(set) var lastError: String?

    /// 刚封存好的那颗胶囊：首页用它递上「分享封存纪念卡」。
    @Published private(set) var lastSealedID: UUID?

    private let fileName = "capsules.json"
    private let seedKey = "epochseal.seeded.v2"

    init() {
        load()
        seedDemoIfNeeded()
    }

    // MARK: - 读

    private var fileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent(fileName)
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        capsules = (try? decoder.decode([TimeCapsule].self, from: data)) ?? []
    }

    private func persist() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            let data = try encoder.encode(capsules)
            try data.write(to: fileURL, options: .atomic)
            lastError = nil
        } catch {
            lastError = "写入失败：\(error.localizedDescription)"
        }
    }

    // MARK: - 计数

    /// 只数用户自己封存的胶囊，示例胶囊不占免费额度。
    var userCapsuleCount: Int { capsules.filter { !$0.isDemo }.count }

    func canSealAnother(isPro: Bool) -> Bool {
        isPro || userCapsuleCount < Self.freeLimit
    }

    func stats(now: Date) -> CapsuleStats {
        CapsuleStats(capsules: capsules, now: now)
    }

    func filtered(_ filter: CapsuleFilter, now: Date) -> [TimeCapsule] {
        let visible: [TimeCapsule]
        switch filter {
        case .all:
            visible = capsules
        case .sealed:
            visible = capsules.filter { $0.openedAt == nil }
        case .opened:
            visible = capsules.filter { $0.openedAt != nil }
        }
        return visible.sorted { lhs, rhs in
            let l = rank(lhs, now: now)
            let r = rank(rhs, now: now)
            if l != r { return l < r }
            switch l {
            case 2:
                return (lhs.openedAt ?? lhs.unlockAt) > (rhs.openedAt ?? rhs.unlockAt)
            default:
                return lhs.unlockAt < rhs.unlockAt
            }
        }
    }

    private func rank(_ capsule: TimeCapsule, now: Date) -> Int {
        switch capsule.state(now: now) {
        case .sealed: return 0
        case .ready: return 1
        case .opened: return 2
        }
    }

    func counts(now: Date) -> (all: Int, sealed: Int, opened: Int) {
        let all = capsules.count
        let opened = capsules.filter { $0.openedAt != nil }.count
        return (all, all - opened, opened)
    }

    // MARK: - 写

    @discardableResult
    func seal(title: String,
              mood: MoodTag,
              body: String,
              unlockAt: Date,
              sealedAt: Date,
              imageData: Data?,
              standardTime: Bool) -> TimeCapsule? {
        let id = UUID()
        var imageName: String?
        if let imageData {
            do {
                imageName = try ImageStore.save(imageData, id: id)
            } catch {
                lastError = "图片没存下来：\(error.localizedDescription)"
                return nil
            }
        }
        let capsule = TimeCapsule(id: id,
                              title: title,
                              mood: mood,
                              body: body,
                              sealedAt: sealedAt,
                              unlockAt: unlockAt,
                              imageName: imageName,
                              isDemo: false,
                              sealedWithStandardTime: standardTime)
        capsules.append(capsule)
        persist()
        lastSealedID = capsule.id
        return capsule
    }

    func open(_ id: UUID, at date: Date) {
        guard let index = capsules.firstIndex(where: { $0.id == id }) else { return }
        guard capsules[index].openedAt == nil, date >= capsules[index].unlockAt else { return }
        capsules[index].openedAt = date
        persist()
    }

    func delete(_ id: UUID) {
        guard let index = capsules.firstIndex(where: { $0.id == id }) else { return }
        ImageStore.delete(capsules[index].imageName)
        capsules.remove(at: index)
        persist()
    }

    func capsule(_ id: UUID) -> TimeCapsule? {
        capsules.first { $0.id == id }
    }

    // MARK: - 示例

    /// 首次启动放两颗示例：一颗已经到期（真机审核时点开就能看到信），一颗还在封着。
    private func seedDemoIfNeeded() {
        guard !UserDefaults.standard.bool(forKey: seedKey) else { return }
        guard capsules.isEmpty else {
            UserDefaults.standard.set(true, forKey: seedKey)
            return
        }
        let now = Date()
        let openedSample = TimeCapsule(
            title: "给一年后的你",
            mood: .futureSelf,
            body: """
            一年前的今天，你在凌晨还盯着屏幕，想给未来留点什么。

            现在你应该已经知道那件事的结果了——不管是不是你想的那样，都没关系。慢一点也没事，别停就好。

            如果这一年里你又学会了新东西、又做成了几件小事，记得给自己倒杯茶，坐一会儿。你已经比一年前更靠近那个想成为的人了。
            """,
            sealedAt: now.addingTimeInterval(-365 * 86_400 - 3_600),
            unlockAt: now.addingTimeInterval(-300),
            isDemo: true
        )
        let sealedSample = TimeCapsule(
            title: "100 天后，看看自己走了多远",
            mood: .goal,
            body: """
            写下这条的时候，手上还有几件事没收尾。

            100 天后打开这里：做到了几件？没做到的那几件，是难，还是只是没开始？
            """,
            sealedAt: now.addingTimeInterval(-2 * 3_600),
            unlockAt: now.addingTimeInterval(100 * 86_400),
            isDemo: true
        )
        capsules = [sealedSample, openedSample]
        persist()
        UserDefaults.standard.set(true, forKey: seedKey)
    }
}

enum CapsuleFilter: String, CaseIterable, Identifiable {
    case all
    case sealed
    case opened

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: return "全部"
        case .sealed: return "封存中"
        case .opened: return "已开封"
        }
    }

    var sectionTitle: String {
        switch self {
        case .all: return "Sealed Archive · 封存档案"
        case .sealed: return "Sealed · 封存中"
        case .opened: return "Opened · 已开封"
        }
    }
}
