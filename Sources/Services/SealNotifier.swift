@preconcurrency import UserNotifications
import Combine
import Foundation

/// 到期提醒：每颗封着的胶囊排一条本地通知，到解锁那一刻响。
///
/// 全由 `UNUserNotificationCenter` 在本机排定，不经过任何服务器；取消或删除胶囊会同步撤掉。
@MainActor
final class SealNotifier: ObservableObject {
    static let shared = SealNotifier()

    @Published private(set) var status: UNAuthorizationStatus = .notDetermined
    @Published private(set) var scheduledCount: Int = 0

    private let prefix = "epochseal.capsule."
    private let center = UNUserNotificationCenter.current()

    var isAuthorized: Bool {
        switch status {
        case .authorized, .provisional, .ephemeral:
            return true
        default:
            return false
        }
    }

    var statusText: String {
        switch status {
        case .authorized, .provisional, .ephemeral:
            return "已开启"
        case .denied:
            return "已关闭（在系统设置里打开）"
        case .notDetermined:
            return "未开启"
        @unknown default:
            return "未知"
        }
    }

    func refreshStatus() async {
        let settings = await center.notificationSettings()
        status = settings.authorizationStatus
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await refreshStatus()
            return granted
        } catch {
            await refreshStatus()
            return false
        }
    }

    /// 按当前档案重排通知：先撤旧的，再给还没到期的封存胶囊各排一条。
    func sync(capsules: [TimeCapsule], enabled: Bool, now: Date) async {
        await refreshStatus()
        await cancelScheduled()
        guard enabled else {
            scheduledCount = 0
            return
        }
        guard isAuthorized else {
            scheduledCount = 0
            return
        }

        var count = 0
        for capsule in capsules where !capsule.isDemo {
            guard capsule.openedAt == nil else { continue }
            let interval = capsule.unlockAt.timeIntervalSince(now)
            guard interval > 1 else { continue }

            let content = UNMutableNotificationContent()
            content.title = "火漆可以揭开了"
            content.body = "《\(capsule.title)》到期 · \(TimeText.dateTime(capsule.unlockAt))"
            content.sound = .default
            content.userInfo = ["capsuleID": capsule.id.uuidString]

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            let request = UNNotificationRequest(identifier: "\(prefix)\(capsule.id.uuidString)",
                                               content: content,
                                               trigger: trigger)
            do {
                try await center.add(request)
                count += 1
            } catch {
                continue
            }
        }
        scheduledCount = count
    }

    func cancelScheduled() async {
        let pending = await center.pendingNotificationRequests()
        let ids = pending.map(\.identifier).filter { $0.hasPrefix(prefix) }
        guard !ids.isEmpty else { return }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }
}
