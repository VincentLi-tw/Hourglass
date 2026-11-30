import Foundation

/// 可換算的物品，例如「🧋 杯珍奶 65 元」。
public struct FunItem: Codable, Equatable, Identifiable, Sendable {
    public var id: UUID
    public var emoji: String
    /// 量詞 + 名稱，例如「杯珍奶」
    public var name: String
    public var price: Double

    public init(id: UUID = UUID(), emoji: String, name: String, price: Double) {
        self.id = id
        self.emoji = emoji
        self.name = name
        self.price = price
    }
}

/// 使用者可自訂的金句與物品。
public struct FunContent: Codable, Equatable, Sendable {
    public var items: [FunItem]
    public var quotes: [String]

    public init(items: [FunItem], quotes: [String]) {
        self.items = items
        self.quotes = quotes
    }

    public static let defaultItems: [FunItem] = [
        FunItem(emoji: "🧋", name: "杯珍奶", price: 65),
        FunItem(emoji: "🍱", name: "個便當", price: 110),
        FunItem(emoji: "☕️", name: "杯拿鐵", price: 150),
        FunItem(emoji: "🍰", name: "塊蛋糕", price: 180),
        FunItem(emoji: "🎬", name: "張電影票", price: 350),
        FunItem(emoji: "🍲", name: "頓火鍋", price: 700),
        FunItem(emoji: "👟", name: "雙球鞋", price: 3500),
        FunItem(emoji: "🎧", name: "副 AirPods", price: 7000),
    ]

    public static let defaultQuotes: [String] = [
        "每分鐘入帳 {每分鐘} 🤑",
        "喝口水的時間又賺了 {半分鐘} 💧",
        "今天已經入袋 {今天}，穩穩的 💪",
        "時薪 {時薪}，你的時間很值錢 ⏱️",
        "這個月已經累積 {本月}，繼續衝 🚀",
        "撐住，離下班又近了一點 🏃",
        "打卡那一刻起，你就是印鈔機 🖨️",
        "錢不會說話，但會一直變多 🤫",
    ]

    public static let `default` = FunContent(items: defaultItems, quotes: defaultQuotes)

    /// 可放進金句的變數
    public static let placeholders = ["{今天}", "{每分鐘}", "{半分鐘}", "{時薪}", "{本月}"]

    /// 去掉空白金句和不完整的物品。
    public func cleaned() -> FunContent {
        FunContent(
            items: items
                .map { FunItem(id: $0.id, emoji: $0.emoji.trimmingCharacters(in: .whitespaces),
                               name: $0.name.trimmingCharacters(in: .whitespaces), price: $0.price) }
                .filter { !$0.name.isEmpty && $0.price > 0 && $0.price.isFinite },
            quotes: quotes
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty })
    }

    // MARK: - 產生上班中的那一句

    /// `slot` 每幾秒加 1，用來輪播。
    public func workingLine(earnedToday: Double, earnedThisMonth: Double, perSecond: Double,
                            symbol: String, slot: Int) -> String {
        let money = { (v: Double, digits: Int) -> String in
            let f = NumberFormatter()
            f.numberStyle = .decimal
            f.minimumFractionDigits = digits
            f.maximumFractionDigits = digits
            return symbol + (f.string(from: NSNumber(value: v)) ?? "\(v)")
        }
        let fill = { (q: String) -> String in
            q.replacingOccurrences(of: "{今天}", with: money(earnedToday, 0))
             .replacingOccurrences(of: "{每分鐘}", with: money(perSecond * 60, 1))
             .replacingOccurrences(of: "{半分鐘}", with: money(perSecond * 30, 1))
             .replacingOccurrences(of: "{時薪}", with: money(perSecond * 3600, 0))
             .replacingOccurrences(of: "{本月}", with: money(earnedThisMonth, 0))
        }

        let affordable = items.filter { earnedToday >= $0.price * 0.5 }
        let itemLine: String? = {
            if !affordable.isEmpty {
                let item = affordable[slot % affordable.count]
                let n = earnedToday / item.price
                let count = n >= 10 ? String(format: "%.0f", n) : String(format: "%.1f", n)
                return "已經賺到 \(count) \(item.name) \(item.emoji)".trimmingCharacters(in: .whitespaces)
            }
            // 還買不起任何東西：顯示離最便宜的還差多少
            if let cheapest = items.min(by: { $0.price < $1.price }) {
                return "再賺 \(money(max(0, cheapest.price - earnedToday), 0)) 就有 1 \(cheapest.name) \(cheapest.emoji)"
                    .trimmingCharacters(in: .whitespaces)
            }
            return nil
        }()

        // 物品與金句交替：3 次裡 2 次物品、1 次金句
        let useQuote = itemLine == nil || (!quotes.isEmpty && slot % 3 == 2)
        if useQuote, !quotes.isEmpty {
            return fill(quotes[(slot / 3) % quotes.count])
        }
        return itemLine ?? "賺錢中 💰"
    }
}
