import Foundation

/// 时间文案：档案上的年月日、倒计时的天时分秒，全部按本机时区显示（时间本身已是校准后的标准时间）。
enum TimeText {
    static var calendar: Calendar { Calendar.current }

    private static let dateTimeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_Hans_CN")
        f.dateFormat = "yyyy.MM.dd HH:mm"
        return f
    }()

    private static let dayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_Hans_CN")
        f.dateFormat = "yyyy.MM.dd"
        return f
    }()

    private static let longFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_Hans_CN")
        f.dateFormat = "yyyy年M月d日 EEEE HH:mm"
        return f
    }()

    private static let fileNameFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMdd-HHmm"
        return f
    }()

    static func dateTime(_ date: Date) -> String { dateTimeFormatter.string(from: date) }
    static func day(_ date: Date) -> String { dayFormatter.string(from: date) }
    static func long(_ date: Date) -> String { longFormatter.string(from: date) }
    static func fileStamp(_ date: Date) -> String { fileNameFormatter.string(from: date) }

    /// 「2026年12月16日 星期三」+ 时:分:秒 的拼装给表盘用。
    static func clockDate(_ date: Date) -> String {
        let comps = calendar.dateComponents([.year, .month, .day, .weekday], from: date)
        let year = comps.year ?? 0
        let month = comps.month ?? 0
        let dayOfMonth = comps.day ?? 0
        let weekday = weekdayName(comps.weekday ?? 1)
        return "\(year)年\(month)月\(dayOfMonth)日 \(weekday)"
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
        let name = tz.identifier
        return String(format: "%@ · UTC%@%02d:%02d", name, sign, hours, minutes)
    }

    static func unixEpoch(_ date: Date) -> String {
        let seconds = Int(date.timeIntervalSince1970)
        return String(seconds)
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
        return "\(minutes) 分 \(String(format: "%02d", seconds)) 秒"
    }
}

extension Date {
    /// 30 秒粒度刷新用：把时间抹到最近的一秒，避免每秒重算整页。
    func roundedToSecond() -> Date {
        Date(timeIntervalSince1970: timeIntervalSince1970.rounded(.down))
    }
}
