import SwiftUI
import HourglassCore

struct SettingsView: View {
    @EnvironmentObject var store: ScheduleStore
    @EnvironmentObject var presentation: PresentationState
    @State private var draft: WorkSchedule = .default
    @State private var loaded = false
    @State private var funDraft: FunContent = .default
    @State private var tab: SettingsTab = SettingsView.initialTab
    /// 開發用：HOURGLASS_SNAPSHOT_TAB=quotes / items 直接開在該分頁
    static var initialTab: SettingsTab {
        switch ProcessInfo.processInfo.environment["HOURGLASS_SNAPSHOT_TAB"] {
        case "quotes": return .quotes
        case "items": return .items
        default: return .salary
        }
    }

    enum SettingsTab: String, CaseIterable {
        case salary = "薪資", quotes = "金句", items = "物品"
    }

    private let currencies = ["NT$", "$", "HK$", "¥", "€", "£", "₩"]
    private let weekdayOrder: [(Int, String)] = [(2, "一"), (3, "二"), (4, "三"), (5, "四"), (6, "五"), (7, "六"), (1, "日")]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(store.hasConfigured ? "設定" : "歡迎使用 Hourglass ⏳")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                if store.hasConfigured {
                    GlassIconButton(systemName: "xmark", help: "不儲存返回") { presentation.showSettings = false }
                }
            }
            .padding(.top, 20)

            if !store.hasConfigured {
                Text("輸入月薪和上下班時間，就能即時看到今天賺了多少。資料只存在這台 Mac。")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 6)
            }

            if store.hasConfigured {
                Picker("", selection: $tab) {
                    ForEach(SettingsTab.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(.top, 12)
            }

            ScrollView {
                switch tab {
                case .quotes: quotesEditor.padding(.vertical, 14)
                case .items: itemsEditor.padding(.vertical, 14)
                case .salary:
                VStack(spacing: 12) {
                    section("月薪", icon: "banknote.fill") {
                        HStack(spacing: 8) {
                            Picker("", selection: $draft.currencySymbol) {
                                ForEach(currencies, id: \.self) { Text($0).tag($0) }
                            }
                            .labelsHidden()
                            .frame(width: 76)
                            TextField("50000", value: $draft.monthlySalary, format: .number.precision(.fractionLength(0...2)))
                                .textFieldStyle(.plain)
                                .font(.system(size: 22, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 10))
                        }
                    }

                    section("上下班時間", icon: "clock.fill") {
                        HStack {
                            timeField("上班", minutes: $draft.startMinutes)
                            Image(systemName: "arrow.right").foregroundStyle(.white.opacity(0.4))
                            timeField("下班", minutes: $draft.endMinutes)
                        }
                    }

                    section("午休（不計薪）", icon: "fork.knife") {
                        VStack(alignment: .leading, spacing: 8) {
                            Toggle("扣掉午休時間", isOn: $draft.lunchEnabled)
                                .toggleStyle(.switch)
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                            if draft.lunchEnabled {
                                HStack {
                                    timeField("開始", minutes: $draft.lunchStartMinutes)
                                    Image(systemName: "arrow.right").foregroundStyle(.white.opacity(0.4))
                                    timeField("結束", minutes: $draft.lunchEndMinutes)
                                }
                            }
                        }
                    }

                    section("工作日", icon: "calendar") {
                        HStack(spacing: 6) {
                            ForEach(weekdayOrder, id: \.0) { day, label in
                                let on = draft.workdays.contains(day)
                                Button {
                                    if on { draft.workdays.remove(day) } else { draft.workdays.insert(day) }
                                } label: {
                                    Text(label)
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .frame(width: 34, height: 34)
                                        .foregroundStyle(on ? Color.black : .white.opacity(0.7))
                                        .background {
                                            if on { Circle().fill(Gold.gradient) } else { Circle().fill(.white.opacity(0.08)) }
                                        }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        Text(previewText)
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(.white.opacity(0.5))
                            .padding(.top, 4)
                    }
                }
                .padding(.vertical, 14)
                }
            }
            .scrollIndicators(.never)

            HStack(spacing: 10) {
                Button {
                    NSApp.terminate(nil)
                } label: {
                    Label("結束", systemImage: "power")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .padding(.horizontal, 14).frame(height: 40)
                        .background(.white.opacity(0.08), in: Capsule())
                        .foregroundStyle(.white.opacity(0.7))
                }
                .buttonStyle(.plain)

                Button(action: save) {
                    Text(store.hasConfigured ? "儲存" : "開始賺錢 💰")
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .frame(maxWidth: .infinity).frame(height: 40)
                        .background(Gold.gradient, in: Capsule())
                        .foregroundStyle(.black.opacity(0.85))
                        .shadow(color: Gold.glow.opacity(0.5), radius: 10)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
                .disabled(!isValid)
                .opacity(isValid ? 1 : 0.5)
            }
            .padding(.bottom, 18)
        }
        .padding(.horizontal, 20)
        .onAppear {
            if !loaded { draft = store.schedule; funDraft = store.fun; loaded = true }
        }
    }

    private var isValid: Bool {
        draft.monthlySalary > 0 && !draft.workdays.isEmpty && draft.startMinutes != draft.endMinutes
    }

    private var previewText: String {
        let calc = SalaryCalculator(schedule: draft)
        let n = calc.workdays(inMonthOf: Date()).count
        let daily = calc.dailySalary(forMonthOf: Date())
        let fmt = MoneyFormatter(symbol: draft.currencySymbol)
        return "本月 \(n) 個工作天，日薪約 \(fmt.string(daily, digits: 0))"
    }

    private func save() {
        guard isValid else { return }
        store.schedule = draft
        store.fun = funDraft.cleaned()
        store.hasConfigured = true
        presentation.showSettings = false
    }

    // MARK: - 金句與物品

    private var quotesEditor: some View {
        VStack(spacing: 12) {
            section("上班中輪播的金句", icon: "quote.bubble.fill") {
                VStack(spacing: 8) {
                    ForEach(Array(funDraft.quotes.indices), id: \.self) { i in
                        HStack(spacing: 6) {
                            darkField("輸入一句讓你開心的話", text: quoteBinding(i))
                            deleteButton { if funDraft.quotes.indices.contains(i) { funDraft.quotes.remove(at: i) } }
                        }
                    }
                    addButton("新增金句") { funDraft.quotes.append("") }
                }
            }
            section("可以放進金句的數字", icon: "curlybraces") {
                VStack(alignment: .leading, spacing: 4) {
                    hint("{今天}", "今天已賺")
                    hint("{每分鐘}", "每分鐘賺多少")
                    hint("{半分鐘}", "喝口水的時間賺多少")
                    hint("{時薪}", "時薪")
                    hint("{本月}", "本月累計")
                    Text("例：每分鐘入帳 {每分鐘} 🤑")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(.white.opacity(0.5))
                        .padding(.top, 4)
                }
            }
            resetButton("恢復預設金句") { funDraft.quotes = FunContent.defaultQuotes }
        }
    }

    private var itemsEditor: some View {
        VStack(spacing: 12) {
            section("換算物品（價格用 \(draft.currencySymbol)）", icon: "cart.fill") {
                VStack(spacing: 8) {
                    HStack(spacing: 6) {
                        Text("圖示").frame(width: 40)
                        Text("量詞＋名稱").frame(maxWidth: .infinity, alignment: .leading)
                        Text("價格").frame(width: 76, alignment: .leading)
                        Spacer().frame(width: 24)
                    }
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))

                    ForEach($funDraft.items) { $item in
                        HStack(spacing: 6) {
                            darkField("🎁", text: $item.emoji)
                                .multilineTextAlignment(.center)
                                .frame(width: 40)
                            darkField("杯珍奶", text: $item.name)
                            TextField("65", value: $item.price, format: .number.precision(.fractionLength(0...2)))
                                .textFieldStyle(.plain)
                                .monospacedDigit()
                                .padding(.horizontal, 8).padding(.vertical, 6)
                                .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
                                .frame(width: 76)
                            deleteButton { funDraft.items.removeAll { $0.id == item.id } }
                        }
                    }
                    addButton("新增物品") { funDraft.items.append(FunItem(emoji: "🎁", name: "", price: 100)) }
                }
            }
            Text("上班時會顯示「已經賺到 3.2 杯珍奶 🧋」。名稱空白或價格不大於 0 的物品，儲存時會自動略過。")
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(.white.opacity(0.5))
                .frame(maxWidth: .infinity, alignment: .leading)
            resetButton("恢復預設物品") { funDraft.items = FunContent.defaultItems }
        }
    }

    /// 刪除時不會越界的金句綁定
    private func quoteBinding(_ i: Int) -> Binding<String> {
        Binding(get: { funDraft.quotes.indices.contains(i) ? funDraft.quotes[i] : "" },
                set: { if funDraft.quotes.indices.contains(i) { funDraft.quotes[i] = $0 } })
    }

    private func darkField(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .textFieldStyle(.plain)
            .font(.system(size: 13, design: .rounded))
            .padding(.horizontal, 8).padding(.vertical, 6)
            .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 8))
    }

    private func deleteButton(_ action: @escaping () -> Void) -> some View {
        Button(action: { withAnimation(.snappy) { action() } }) {
            Image(systemName: "minus.circle.fill")
                .font(.system(size: 16))
                .foregroundStyle(.white.opacity(0.4))
        }
        .buttonStyle(.plain)
        .frame(width: 24)
        .help("刪除")
    }

    private func addButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: { withAnimation(.snappy) { action() } }) {
            Label(title, systemImage: "plus.circle.fill")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(Gold.gradient)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 2)
        }
        .buttonStyle(.plain)
    }

    private func resetButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: { withAnimation(.snappy) { action() } }) {
            Label(title, systemImage: "arrow.counterclockwise")
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))
        }
        .buttonStyle(.plain)
    }

    private func hint(_ token: String, _ meaning: String) -> some View {
        HStack(spacing: 8) {
            Text(token)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(Gold.gradient)
                .frame(width: 64, alignment: .leading)
            Text(meaning)
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(.white.opacity(0.6))
        }
    }

    // MARK: - 元件

    private func section<C: View>(_ title: String, icon: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.65))
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white.opacity(0.1)))
    }

    private func timeField(_ label: String, minutes: Binding<Int>) -> some View {
        let date = Binding<Date>(
            get: { Calendar.current.date(byAdding: .minute, value: minutes.wrappedValue, to: Calendar.current.startOfDay(for: Date()))! },
            set: { d in
                let c = Calendar.current.dateComponents([.hour, .minute], from: d)
                minutes.wrappedValue = (c.hour ?? 0) * 60 + (c.minute ?? 0)
            })
        return VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.system(size: 11, weight: .medium, design: .rounded)).foregroundStyle(.white.opacity(0.5))
            DatePicker("", selection: date, displayedComponents: .hourAndMinute)
                .labelsHidden()
                .datePickerStyle(.stepperField)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
