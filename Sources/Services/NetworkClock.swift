import Combine
import Foundation

/// 标准时间：用 `URLSession` 向多个权威来源要时间，取服务器时间再补上一半往返时延。
///
/// 手机系统时间可以被用户随手改掉，而火漆要守的是真实的时间，所以：
/// 1. 联网时按 okx / Cloudflare / Apple / worldtimeapi 的顺序依次尝试，任一个成功就校准；
/// 2. 校准结果同时记为「服务器时间 + 当时的开机时长」，之后即使断网或把系统时间往回调，
///    也只会沿着单调时钟往前走，不会倒退；
/// 3. 一个来源都没通，就诚实标成「离线本机时钟，待联网解锁」。
@MainActor
final class NetworkClock: ObservableObject {
    enum Status: Equatable {
        case unverified   // 还没校准，也没留下过锚点
        case syncing      // 正在核对
        case synced       // 已按标准时间校准
        case offline      // 这次没连上，退回离线计时
    }

    static let shared = NetworkClock()

    @Published private(set) var status: Status = .unverified
    @Published private(set) var offset: TimeInterval = 0
    @Published private(set) var source: String?
    @Published private(set) var lastSyncedAt: Date?

    private struct Anchor: Codable {
        var serverTime: Date
        var uptime: TimeInterval
        var source: String
    }

    private struct TimeSource {
        enum Kind { case okx, cloudflareTrace, appleHeader, worldTime }
        let host: String
        let url: URL
        let kind: Kind
    }

    private let anchorKey = "epochseal.clock.anchor.v1"
    private var anchor: Anchor?
    private var isCalibrating = false
    private lazy var session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 6
        config.timeoutIntervalForResource = 8
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.httpShouldSetCookies = false
        return URLSession(configuration: config)
    }()

    private let sources: [TimeSource] = [
        TimeSource(host: "okx.com",
                   url: URL(string: "https://www.okx.com/api/v5/public/time")!,
                   kind: .okx),
        TimeSource(host: "cloudflare.com",
                   url: URL(string: "https://www.cloudflare.com/cdn-cgi/trace")!,
                   kind: .cloudflareTrace),
        TimeSource(host: "apple.com",
                   url: URL(string: "https://www.apple.com/library/test/success.html")!,
                   kind: .appleHeader),
        TimeSource(host: "worldtimeapi.org",
                   url: URL(string: "https://worldtimeapi.org/api/timezone/Etc/UTC")!,
                   kind: .worldTime)
    ]

    init() {
        loadAnchor()
        if anchor != nil {
            status = .offline
            source = anchor?.source
        }
    }

    // MARK: - 读数

    /// 现在的标准时间。已经校准时 = 本机时间 + 偏移；离线时至少不回退到校准过的时刻之前。
    func now() -> Date {
        let device = Date()
        switch status {
        case .synced:
            return device.addingTimeInterval(offset)
        case .offline, .unverified, .syncing:
            guard let anchor else { return device }
            let monotonic = anchor.serverTime.addingTimeInterval(
                ProcessInfo.processInfo.systemUptime - anchor.uptime
            )
            return max(device, monotonic)
        }
    }

    var isStandard: Bool { status == .synced }

    var badgeText: String {
        switch status {
        case .synced:
            if abs(offset) >= 0.5 {
                let seconds = Int(abs(offset).rounded())
                return "已校准 · 本机\(offset > 0 ? "慢" : "快") \(seconds)s"
            }
            return "已校准"
        case .syncing:
            return "校时中…"
        case .offline:
            return "离线本机时钟"
        case .unverified:
            return "本机时钟"
        }
    }

    var sourceText: String {
        switch status {
        case .synced:
            let host = source ?? "标准时间"
            return abs(offset) < 0.5 ? "校时来源：\(host) · 与本机一致" : "校时来源：\(host)"
        case .syncing:
            return "正在向时间服务器核对…"
        case .offline:
            return "离线本机时钟，待联网解锁"
        case .unverified:
            return "校时来源：设备时钟"
        }
    }

    var isOffline: Bool { status == .offline || status == .unverified }

    // MARK: - 校准

    func calibrate() async {
        guard !isCalibrating else { return }
        isCalibrating = true
        status = .syncing
        defer { isCalibrating = false }

        for source in sources {
            if let serverSeconds = await fetch(from: source) {
                apply(serverSeconds: serverSeconds, host: source.host)
                return
            }
        }
        // 一个来源都没通：不管是第一次还是第 n 次，都算这次离线
        status = .offline
        if let anchor { source = anchor.source }
    }

    private func apply(serverSeconds: TimeInterval, host: String) {
        let serverDate = Date(timeIntervalSince1970: serverSeconds)
        offset = serverDate.timeIntervalSince(Date())
        self.source = host
        lastSyncedAt = Date()
        status = .synced
        let anchor = Anchor(serverTime: serverDate,
                            uptime: ProcessInfo.processInfo.systemUptime,
                            source: host)
        self.anchor = anchor
        if let data = try? JSONEncoder().encode(anchor) {
            UserDefaults.standard.set(data, forKey: anchorKey)
        }
    }

    /// 单个来源：量往返时延，读服务器时间，补一半 RTT。
    private func fetch(from source: TimeSource) async -> TimeInterval? {
        var request = URLRequest(url: source.url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 6)
        request.httpMethod = source.kind == .appleHeader ? "HEAD" : "GET"
        request.setValue("EpochSeal/1.0", forHTTPHeaderField: "User-Agent")

        let started = Date()
        do {
            let (data, response) = try await session.data(for: request)
            let rtt = Date().timeIntervalSince(started)
            let http = response as? HTTPURLResponse
            guard let http, (200..<400).contains(http.statusCode) else { return nil }

            let headerSeconds = Self.parseHTTPDate(http.value(forHTTPHeaderField: "Date"))
            var serverSeconds = Self.parseBody(data, kind: source.kind)
            if serverSeconds == nil { serverSeconds = headerSeconds }
            guard let serverSeconds, Self.isPlausible(serverSeconds) else { return nil }
            return serverSeconds + min(rtt, 3) / 2
        } catch {
            return nil
        }
    }

    private static func parseBody(_ data: Data, kind: TimeSource.Kind) -> TimeInterval? {
        switch kind {
        case .okx:
            guard
                let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                let rows = root["data"] as? [[String: Any]],
                let raw = rows.first?["ts"] as? String,
                let ms = Double(raw)
            else { return nil }
            return ms / 1000
        case .cloudflareTrace:
            let text = String(decoding: data, as: UTF8.self)
            for line in text.split(separator: "\n") where line.hasPrefix("ts=") {
                if let seconds = Double(line.dropFirst(3)) { return seconds }
            }
            return nil
        case .appleHeader:
            return nil
        case .worldTime:
            guard
                let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                let seconds = root["unixtime"] as? Double
            else { return nil }
            return seconds
        }
    }

    /// RFC 1123 的 `Date` 头，用固定 locale 解析，免得跟着系统语言变形。
    private static func parseHTTPDate(_ value: String?) -> TimeInterval? {
        guard let value else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "GMT")
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        guard let date = formatter.date(from: value) else { return nil }
        return date.timeIntervalSince1970
    }

    private static func isPlausible(_ seconds: TimeInterval) -> Bool {
        // 2023-01-01 之后、2100 年之前的时间才算数，挡住返回 0 或本地纪元的接口。
        seconds > 1_672_531_200 && seconds < 4_102_444_800
    }

    // MARK: - 锚点

    private func loadAnchor() {
        guard
            let data = UserDefaults.standard.data(forKey: anchorKey),
            let saved = try? JSONDecoder().decode(Anchor.self, from: data)
        else { return }
        anchor = saved
        lastSyncedAt = saved.serverTime
    }
}
