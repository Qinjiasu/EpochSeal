import Foundation

/// 时间文案：档案上的年月日、倒计时的天时分秒，全部按本机时区显示（时间本身已是校准后的标准时间）。
///
/// 这里不用 `DateFormatter`：静态的 formatter 是非 Sendable 的共享状态，在 Swift 6 里不安全；
/// 用 `Calendar` 拆出年月日再拼字符串，既没有并发问题，也不用跟着系统语言变形。
enum TimeText {
    static var calendar: Calendar { Calendar.current }

    private static func parts(_ date: Date) -> DateComponents {
        calendar.dateComponents([.year, .month, .day, .hour, .minute, .weekday], from: date)
    }

    /// `2026.12.16 21:47`
    static func dateTime(_ date: Date) -> String {
        let c = parts(date)
        return String(format: "%04d.%02d.%02d %02d:%02d",
                      c.year ?? 0, c.month ?? 0, c.day ?? 0, c.hour ?? 0, c.minute ?? 0)
    }

    /// `2026.12.16`
    static func day(_ date: Date) -> String {
        let c = parts(date)
        return String(format: "%04d.%02d.%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// `2026年12月16日 星期三 21:47`
    static func long(_ date: Date) -> String {
        let c = parts(date)
        return "\(c.year ?? 0)年\(c.month ?? 0)月\(c.day ?? 0)日 "
            + weekdayName(c.weekday ?? 1)
            + String(format: " %02d:%02d", c.hour ?? 0, c.minute ?? 0)
    }

    /// `20261216-2147`，给导出的文件名。
    static func fileStamp(_ date: Date) -> String {
        let c = parts(date)
        return String(format: "%04d%02d%02d-%02d%02d",
                      c.year ?? 0, c.month ?? 0, c.day ?? 0, c.hour ?? 0, c.minute ?? 0)
    }

    /// 「2026年12月16日 星期三」给表盘用。
    static func clockDate(_ date: Date) -> String {
        let c = parts(date)
        return "\(c.year ?? 0)年\(c.month ?? 0)月\(c.day ?? 0)日 \(weekdayName(c.weekday ?? 1))"
    }

    static func weekdayName(_ weekday: Int) -> String {
        let names = ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"]
        let index = weekday - 1
        guard names.indices.contains(index) else { return "" }
        return names[index]
    }

    static func timezoneLabel(_ date: Date = Date()) -> String {
        let tz = TimeZone.current
        let seconds = tz.secondsFromGMT(for: date)
        let sign = seconds >= 0 ? "+" : "-"
        let total = abs(seconds)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        return String(format: "%@ · UTC%@%02d:%02d", tz.identifier, sign, hours, minutes)
    }

    static func unixEpoch(_ date: Date) -> String {
        String(Int(date.timeIntervalSince1970))
    }
}

/// 一颗胶囊距离解锁还剩多少时间，拆成天 / 时 / 分 / 秒。
struct Countdown: Equatable {
    let days: Int
    let hours: Int
    let minutes: Int
    let seconds: Int
    let isFinished: Bool

    init(unlockAt: Date, now: Date) {
        let remaining = unlockAt.timeIntervalSince(now)
        isFinished = remaining <= 0
        let total = max(0, Int(remaining.rounded(.down)))
        days = total / 86_400
        hours = (total % 86_400) / 3_600
        minutes = (total % 3_600) / 60
        seconds = total % 60
    }

    var compactText: String {
        if isFinished { return "已到期" }
        if days > 0 { return "\(days) 天 \(hours) 小时" }
        if hours > 0 { return "\(hours) 小时 \(minutes) 分" }
        return "\(minutes) 分 " + String(format: "%02d", seconds) + " 秒"
    }
}
