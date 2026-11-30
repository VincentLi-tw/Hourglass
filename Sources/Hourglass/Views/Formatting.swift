import Foundation
import HourglassCore

struct MoneyFormatter {
    var symbol: String

    func number(_ v: Double, digits: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.minimumFractionDigits = digits
        f.maximumFractionDigits = digits
        return f.string(from: NSNumber(value: v)) ?? String(format: "%.\(digits)f", v)
    }

    func string(_ v: Double, digits: Int) -> String { "\(symbol)\(number(v, digits: digits))" }
}

/// 讓人上班看了會開心的小語。上班中的那句來自使用者自訂的金句與物品。
enum FunCopy {
    static func line(snap: EarningsSnapshot, symbol: String, fun: FunContent, now: Date) -> String {
        switch snap.status {
        case .beforeWork: return "今天的錢錢正在路上 🚀"
        case .afterWork: return "辛苦了！今天的薪水全部到手 💰"
        case .dayOff: return "休假日，錢包在充電 🔋"
        case .onBreak: return "好好吃飯，吃飽才有力氣賺 🍜"
        case .working: break
        }
        guard snap.earnedToday > 0 else { return "開工！第一塊錢馬上來 ✨" }
        let slot = Int(now.timeIntervalSince1970 / 7)   // 每 7 秒換一句
        return fun.workingLine(earnedToday: snap.earnedToday, earnedThisMonth: snap.earnedThisMonth,
                               perSecond: snap.perSecond, symbol: symbol, slot: slot)
    }
}
