import Foundation

/// 使用者的薪資與上班設定。時間以「當天午夜起算的分鐘數」儲存。
public struct WorkSchedule: Codable, Equatable, Sendable {
    public var monthlySalary: Double
    public var startMinutes: Int
    public var endMinutes: Int
    public var lunchEnabled: Bool
    public var lunchStartMinutes: Int
    public var lunchEndMinutes: Int
    /// Calendar weekday：1 = 週日 … 7 = 週六
    public var workdays: Set<Int>
    public var currencySymbol: String

    public init(monthlySalary: Double, startMinutes: Int, endMinutes: Int,
                lunchEnabled: Bool, lunchStartMinutes: Int, lunchEndMinutes: Int,
                workdays: Set<Int>, currencySymbol: String) {
        self.monthlySalary = monthlySalary
        self.startMinutes = startMinutes
        self.endMinutes = endMinutes
        self.lunchEnabled = lunchEnabled
        self.lunchStartMinutes = lunchStartMinutes
        self.lunchEndMinutes = lunchEndMinutes
        self.workdays = workdays
        self.currencySymbol = currencySymbol
    }

    public static let `default` = WorkSchedule(
        monthlySalary: 50_000,
        startMinutes: 9 * 60, endMinutes: 18 * 60,
        lunchEnabled: true, lunchStartMinutes: 12 * 60, lunchEndMinutes: 13 * 60,
        workdays: [2, 3, 4, 5, 6], currencySymbol: "NT$")
}

public enum WorkStatus: Equatable, Sendable {
    case dayOff, beforeWork, working, onBreak, afterWork
}

public struct EarningsSnapshot: Equatable, Sendable {
    public var status: WorkStatus
    public var earnedToday: Double
    public var dailySalary: Double
    public var earnedThisMonth: Double
    /// 今天工作進度 0…1（不含午休）
    public var progress: Double
    public var perSecond: Double
    public var hourly: Double
    /// 距離下一個狀態變化（上班 / 午休結束 / 下班）的秒數
    public var secondsUntilNextChange: TimeInterval?
    public var workdaysInMonth: Int
}

public struct SalaryCalculator: Sendable {
    public var schedule: WorkSchedule
    public var calendar: Calendar

    public init(schedule: WorkSchedule, calendar: Calendar = .current) {
        self.schedule = schedule
        self.calendar = calendar
    }

    // MARK: - 區間

    func addMinutes(_ m: Int, to day: Date) -> Date {
        calendar.date(byAdding: .minute, value: m, to: day)!
    }

    func addDays(_ d: Int, to day: Date) -> Date {
        calendar.date(byAdding: .day, value: d, to: day)!
    }

    /// 某天（午夜）開始的班；下班時間早於上班時間視為跨夜。
    func shift(forDay day: Date) -> DateInterval {
        let start = addMinutes(schedule.startMinutes, to: day)
        var end = addMinutes(schedule.endMinutes, to: day)
        if end <= start { end = addDays(1, to: end) }
        return DateInterval(start: start, end: end)
    }

    /// 午休與班的重疊區間（午休不計薪）。
    func lunch(for shift: DateInterval, day: Date) -> DateInterval? {
        guard schedule.lunchEnabled, schedule.lunchEndMinutes > schedule.lunchStartMinutes else { return nil }
        var s = addMinutes(schedule.lunchStartMinutes, to: day)
        var e = addMinutes(schedule.lunchEndMinutes, to: day)
        if s < shift.start { s = addDays(1, to: s); e = addDays(1, to: e) }
        let start = max(s, shift.start), end = min(e, shift.end)
        return end > start ? DateInterval(start: start, end: end) : nil
    }

    func paidSeconds(shift: DateInterval, lunch: DateInterval?) -> Double {
        shift.duration - (lunch?.duration ?? 0)
    }

    func workedSeconds(at now: Date, shift: DateInterval, lunch: DateInterval?) -> Double {
        let clamped = min(max(now, shift.start), shift.end)
        var worked = clamped.timeIntervalSince(shift.start)
        if let l = lunch {
            worked -= max(0, min(clamped, l.end).timeIntervalSince(l.start))
        }
        return max(0, worked)
    }

    // MARK: - 工作日

    public func isWorkday(_ day: Date) -> Bool {
        schedule.workdays.contains(calendar.component(.weekday, from: day))
    }

    /// 該月所有工作日（午夜）。
    public func workdays(inMonthOf date: Date) -> [Date] {
        guard let month = calendar.dateInterval(of: .month, for: date) else { return [] }
        var days: [Date] = []
        var d = month.start
        while d < month.end {
            if isWorkday(d) { days.append(d) }
            d = addDays(1, to: d)
        }
        return days
    }

    public func dailySalary(forMonthOf date: Date) -> Double {
        let n = workdays(inMonthOf: date).count
        return n > 0 ? schedule.monthlySalary / Double(n) : 0
    }

    // MARK: - 快照

    public func snapshot(at now: Date) -> EarningsSnapshot {
        let today = calendar.startOfDay(for: now)
        let yesterday = addDays(-1, to: today)

        // 跨夜班：昨天的班還沒結束，就算昨天那一天
        var day = today
        let ys = shift(forDay: yesterday)
        if isWorkday(yesterday), now >= ys.start, now < ys.end { day = yesterday }

        let monthDays = workdays(inMonthOf: day)
        let daily = monthDays.isEmpty ? 0 : schedule.monthlySalary / Double(monthDays.count)
        let previousDays = monthDays.filter { $0 < day }.count
        let monthBase = Double(previousDays) * daily

        let s = shift(forDay: day)
        let l = lunch(for: s, day: day)
        let paid = paidSeconds(shift: s, lunch: l)
        let perSecond = paid > 0 ? daily / paid : 0

        guard isWorkday(day) else {
            return EarningsSnapshot(status: .dayOff, earnedToday: 0, dailySalary: daily,
                                    earnedThisMonth: monthBase, progress: 0, perSecond: perSecond,
                                    hourly: perSecond * 3600, secondsUntilNextChange: nil,
                                    workdaysInMonth: monthDays.count)
        }

        let worked = workedSeconds(at: now, shift: s, lunch: l)
        let progress = paid > 0 ? min(1, worked / paid) : 0
        let earned = daily * progress

        let status: WorkStatus
        let until: TimeInterval?
        if now < s.start {
            status = .beforeWork; until = s.start.timeIntervalSince(now)
        } else if now >= s.end {
            status = .afterWork; until = nil
        } else if let l, now >= l.start, now < l.end {
            status = .onBreak; until = l.end.timeIntervalSince(now)
        } else {
            status = .working; until = s.end.timeIntervalSince(now)
        }

        return EarningsSnapshot(status: status, earnedToday: earned, dailySalary: daily,
                                earnedThisMonth: monthBase + earned, progress: progress,
                                perSecond: perSecond, hourly: perSecond * 3600,
                                secondsUntilNextChange: until, workdaysInMonth: monthDays.count)
    }
}
