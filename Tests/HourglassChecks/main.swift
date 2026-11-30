import Foundation
import HourglassCore

var failures = 0
var passed = 0
func expect(_ ok: Bool, _ msg: String = "", line: Int = #line) {
    if ok { passed += 1 } else { failures += 1; print("❌ FAIL line \(line) \(msg)") }
}


struct SalaryCalculatorTests {
    var cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Taipei")!
        return c
    }()

    func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int, _ min: Int = 0) -> Date {
        cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    // 2026-12 有 23 個週一到週五
    func testWorkdaysInDecember2026() {
        let c = SalaryCalculator(schedule: .default, calendar: cal)
        expect(c.workdays(inMonthOf: date(2026, 12, 1, 10)).count == 23)
    }

    func testBeforeWork() {
        let c = SalaryCalculator(schedule: .default, calendar: cal)
        let s = c.snapshot(at: date(2026, 12, 1, 8))   // 週二
        expect(s.status == .beforeWork)
        expect(s.earnedToday == 0)
        expect(s.secondsUntilNextChange == 3600)
    }

    func testWorkingHalfDay() {
        // 9-18，午休 12-13 → 8 小時有薪；13:00 時已做 3h
        var sch = WorkSchedule.default
        sch.monthlySalary = 23_000   // 每天 1000
        let c = SalaryCalculator(schedule: sch, calendar: cal)
        let s = c.snapshot(at: date(2026, 12, 1, 13))
        expect(s.status == .working)
        expect(abs((s.dailySalary) - (1000)) < 0.0001)
        expect(abs((s.earnedToday) - (375)) < 0.0001)
        expect(abs((s.hourly) - (125)) < 0.0001)
    }

    func testLunchIsPaused() {
        var sch = WorkSchedule.default
        sch.monthlySalary = 23_000
        let c = SalaryCalculator(schedule: sch, calendar: cal)
        let a = c.snapshot(at: date(2026, 12, 1, 12, 10))
        let b = c.snapshot(at: date(2026, 12, 1, 12, 50))
        expect(a.status == .onBreak)
        expect(abs((a.earnedToday) - (b.earnedToday)) < 0.0001)
        expect(abs((a.earnedToday) - (375)) < 0.0001)
    }

    func testAfterWorkAndMonthToDate() {
        var sch = WorkSchedule.default
        sch.monthlySalary = 23_000
        let c = SalaryCalculator(schedule: sch, calendar: cal)
        // 12/3 週四 下班後：12/1、12/2 已過 + 今天全額 = 3000
        let s = c.snapshot(at: date(2026, 12, 3, 20))
        expect(s.status == .afterWork)
        expect(abs((s.earnedToday) - (1000)) < 0.0001)
        expect(abs((s.earnedThisMonth) - (3000)) < 0.0001)
    }

    func testWeekendIsDayOff() {
        let c = SalaryCalculator(schedule: .default, calendar: cal)
        let s = c.snapshot(at: date(2026, 12, 5, 11))   // 週六
        expect(s.status == .dayOff)
        expect(s.earnedToday == 0)
    }

    func testOvernightShift() {
        var sch = WorkSchedule.default
        sch.startMinutes = 22 * 60
        sch.endMinutes = 6 * 60
        sch.lunchEnabled = false
        let c = SalaryCalculator(schedule: sch, calendar: cal)
        // 週二 22:00 上班，週三 02:00 → 一半
        let s = c.snapshot(at: date(2026, 12, 2, 2))
        expect(s.status == .working)
        expect(abs((s.progress) - (0.5)) < 0.0001)
    }
}

let t = SalaryCalculatorTests()
t.testWorkdaysInDecember2026()
t.testBeforeWork()
t.testWorkingHalfDay()
t.testLunchIsPaused()
t.testAfterWorkAndMonthToDate()
t.testWeekendIsDayOff()
t.testOvernightShift()

// MARK: - 自訂金句與物品
func funChecks() {
    let item = FunItem(emoji: "🧋", name: "杯珍奶", price: 100)
    let fc = FunContent(items: [item], quotes: ["每分鐘 {每分鐘}，今天 {今天}"])
    // slot 0、1 顯示物品，slot 2 顯示金句
    expect(fc.workingLine(earnedToday: 250, earnedThisMonth: 0, perSecond: 0.1, symbol: "NT$", slot: 0) == "已經賺到 2.5 杯珍奶 🧋")
    expect(fc.workingLine(earnedToday: 250, earnedThisMonth: 0, perSecond: 0.1, symbol: "NT$", slot: 2) == "每分鐘 NT$6.0，今天 NT$250")
    // 還買不起：顯示還差多少
    expect(fc.workingLine(earnedToday: 20, earnedThisMonth: 0, perSecond: 0.1, symbol: "NT$", slot: 0) == "再賺 NT$80 就有 1 杯珍奶 🧋")
    // 沒有金句：一律顯示物品
    let onlyItems = FunContent(items: [item], quotes: [])
    expect(onlyItems.workingLine(earnedToday: 250, earnedThisMonth: 0, perSecond: 0.1, symbol: "NT$", slot: 2) == "已經賺到 2.5 杯珍奶 🧋")
    // 沒有物品：一律顯示金句；兩者都沒有：預設一句
    let onlyQuotes = FunContent(items: [], quotes: ["加油"])
    expect(onlyQuotes.workingLine(earnedToday: 250, earnedThisMonth: 0, perSecond: 0.1, symbol: "NT$", slot: 0) == "加油")
    expect(FunContent(items: [], quotes: []).workingLine(earnedToday: 1, earnedThisMonth: 0, perSecond: 0.1, symbol: "$", slot: 0) == "賺錢中 💰")
    // 清理：去掉空白金句、沒名字或價格 <= 0 的物品
    let messy = FunContent(items: [item, FunItem(emoji: "", name: " ", price: 10), FunItem(emoji: "x", name: "y", price: 0)],
                           quotes: ["  ", " 好 "])
    let c = messy.cleaned()
    expect(c.items.count == 1 && c.quotes == ["好"])
    // 存取 JSON 不會掉資料
    let data = try! JSONEncoder().encode(FunContent.default)
    expect(try! JSONDecoder().decode(FunContent.self, from: data) == FunContent.default)
}
funChecks()

// MARK: - 點擊關閉判斷
do {
    let frame = CGRect(x: 100, y: 100, width: 380, height: 560)
    expect(!DismissPolicy.shouldDismiss(clickAt: CGPoint(x: 290, y: 380), panelFrame: frame), "點彈窗中間不該關")
    expect(!DismissPolicy.shouldDismiss(clickAt: CGPoint(x: 100, y: 100), panelFrame: frame), "點彈窗邊緣不該關")
    expect(!DismissPolicy.shouldDismiss(clickAt: CGPoint(x: 479, y: 659), panelFrame: frame), "點彈窗右上角不該關")
    expect(DismissPolicy.shouldDismiss(clickAt: CGPoint(x: 50, y: 380), panelFrame: frame), "點左邊外面要關")
    expect(DismissPolicy.shouldDismiss(clickAt: CGPoint(x: 290, y: 700), panelFrame: frame), "點上面外面要關")
}

// MARK: - 預設金句
expect(!FunContent.defaultQuotes.contains { $0.contains("摸魚") }, "摸魚金句應已移除")
expect(FunContent.defaultQuotes.count == 8)
let filled = FunContent(items: [], quotes: ["這個月已經累積 {本月}，繼續衝 🚀"])
    .workingLine(earnedToday: 100, earnedThisMonth: 12345, perSecond: 0.1, symbol: "NT$", slot: 0)
expect(filled == "這個月已經累積 NT$12,345，繼續衝 🚀", filled)
print(failures == 0 ? "✅ 全部 \(passed) 項檢查通過" : "❌ \(failures) 項失敗")
exit(failures == 0 ? 0 : 1)
