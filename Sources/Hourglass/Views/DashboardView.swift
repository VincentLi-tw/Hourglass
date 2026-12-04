import SwiftUI
import HourglassCore

struct DashboardView: View {
    @EnvironmentObject var store: ScheduleStore
    @EnvironmentObject var presentation: PresentationState

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { ctx in
            let snap = store.calculator.snapshot(at: ctx.date)
            content(snap: snap, now: ctx.date)
        }
    }

    @ViewBuilder
    private func content(snap: EarningsSnapshot, now: Date) -> some View {
        let fmt = MoneyFormatter(symbol: store.schedule.currencySymbol)
        let working = snap.status == .working

        ZStack {
            CoinRain(active: working)

            VStack(spacing: 0) {
                header(snap: snap)
                    .padding(.top, 18)

                HourglassView(progress: snap.status == .dayOff ? 0 : snap.progress, flowing: working)
                    .frame(width: 84, height: 122)
                    .shadow(color: Gold.glow.opacity(working ? 0.45 : 0.2), radius: 18)
                    .padding(.top, 14)

                Text(snap.status == .dayOff ? "這個月已經賺了" : "今天已經賺了")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.6))
                    .padding(.top, 16)

                amount(snap.status == .dayOff ? snap.earnedThisMonth : snap.earnedToday, fmt: fmt)
                    .padding(.top, 2)

                funLine(snap: snap, now: now)
                    .padding(.top, 6)

                progressSection(snap: snap)
                    .padding(.top, 20)

                HStack(spacing: 10) {
                    StatCard(icon: "bolt.fill", title: "每秒", value: fmt.string(snap.perSecond, digits: 3))
                    StatCard(icon: "clock.fill", title: "時薪", value: fmt.string(snap.hourly, digits: 0))
                    StatCard(icon: "calendar", title: "本月累計", value: fmt.string(snap.earnedThisMonth, digits: 0))
                }
                .blur(radius: store.privacyBlur ? 7 : 0)
                .padding(.top, 16)

                Spacer(minLength: 0)

                Text("日薪 \(fmt.string(snap.dailySalary, digits: 0))  ·  本月 \(snap.workdaysInMonth) 個工作天")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.4))
                    .blur(radius: store.privacyBlur ? 5 : 0)
                    .padding(.bottom, 16)
            }
            .padding(.horizontal, 20)
        }
    }

    // MARK: - 區塊

    private func header(snap: EarningsSnapshot) -> some View {
        HStack {
            StatusPill(status: snap.status)
            Spacer()
            GlassIconButton(systemName: store.privacyBlur ? "eye.slash.fill" : "eye.fill",
                            help: store.privacyBlur ? "顯示金額" : "隱藏金額") {
                withAnimation(.easeInOut(duration: 0.25)) { store.privacyBlur.toggle() }
            }
            GlassIconButton(systemName: "slider.horizontal.3", help: "設定") {
                presentation.showSettings = true
            }
        }
    }

    private func amount(_ value: Double, fmt: MoneyFormatter) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(fmt.symbol)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(Gold.gradient.opacity(0.85))
            Text(fmt.number(value, digits: 2))
                .font(.system(size: 46, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Gold.gradient)
                .contentTransition(.numericText(value: value))
                .animation(.snappy(duration: 0.25), value: value)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .shadow(color: Gold.glow.opacity(0.55), radius: 16)
        .blur(radius: store.privacyBlur ? 14 : 0)
        .overlay {
            if store.privacyBlur {
                Image(systemName: "lock.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
    }

    private func funLine(snap: EarningsSnapshot, now: Date) -> some View {
        let text = FunCopy.line(snap: snap, symbol: store.schedule.currencySymbol, fun: store.fun, now: now)
        return Text(store.privacyBlur ? "金額已隱藏 🤫" : text)
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(.white.opacity(0.85))
            .padding(.horizontal, 12).padding(.vertical, 6)
            .background(.white.opacity(0.08), in: Capsule())
            .id(store.privacyBlur ? "hidden" : text)
            .transition(.opacity.combined(with: .scale(scale: 0.95)))
            .animation(.easeInOut(duration: 0.35), value: text)
    }

    private func progressSection(snap: EarningsSnapshot) -> some View {
        VStack(spacing: 8) {
            HStack {
                Text(progressLabel(snap))
                Spacer()
                Text(countdownLabel(snap))
                    .monospacedDigit()
            }
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(.white.opacity(0.7))

            ShimmerBar(progress: snap.status == .dayOff ? 0 : snap.progress, active: snap.status == .working)
                .frame(height: 12)
        }
    }

    private func progressLabel(_ s: EarningsSnapshot) -> String {
        switch s.status {
        case .dayOff: return "今天不用上班"
        default: return "今日進度 \(Int((s.progress * 100).rounded(.down)))%"
        }
    }

    private func countdownLabel(_ s: EarningsSnapshot) -> String {
        let t = s.secondsUntilNextChange.map(Self.hms) ?? ""
        switch s.status {
        case .beforeWork: return "距離上班 \(t)"
        case .working: return "距離下班 \(t)"
        case .onBreak: return "午休剩 \(t)"
        case .afterWork: return "今天全額入袋 ✓"
        case .dayOff: return "好好休息 ✨"
        }
    }

    static func hms(_ s: TimeInterval) -> String {
        let total = Int(s.rounded(.up))
        return String(format: "%02d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }
}

// MARK: - 小元件

struct StatusPill: View {
    var status: WorkStatus

    var body: some View {
        let (emoji, text, color): (String, String, Color) = {
            switch status {
            case .beforeWork: return ("☀️", "還沒上班", .orange)
            case .working: return ("💼", "賺錢中", .green)
            case .onBreak: return ("🍜", "午休中", .cyan)
            case .afterWork: return ("🎉", "下班了", .pink)
            case .dayOff: return ("🏖️", "休假日", .purple)
            }
        }()
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 7, height: 7)
                .shadow(color: color, radius: 4)
                .phaseAnimator([false, true]) { v, on in
                    v.opacity(status == .working ? (on ? 1 : 0.35) : 1)
                } animation: { _ in .easeInOut(duration: 0.9) }
            Text("\(emoji) \(text)")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.9))
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(.ultraThinMaterial.opacity(0.7), in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.15)))
    }
}

struct GlassIconButton: View {
    var systemName: String
    var help: String
    var action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(hover ? 1 : 0.75))
                .frame(width: 30, height: 30)
                .background(.white.opacity(hover ? 0.18 : 0.09), in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.15)))
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
        .help(help)
        .onHover { hover = $0 }
        .animation(.easeOut(duration: 0.15), value: hover)
    }
}

struct StatCard: View {
    var icon: String
    var title: String
    var value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Gold.gradient)
                Text(title).font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.55))
            }
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(.white.opacity(0.1)))
    }
}

struct ShimmerBar: View {
    var progress: Double
    var active: Bool

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width * min(max(progress, 0), 1)
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.08))
                Capsule()
                    .fill(LinearGradient(colors: [Color(red: 1, green: 0.55, blue: 0.4), Color(red: 1, green: 0.8, blue: 0.3), Color(red: 1, green: 0.95, blue: 0.6)],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(w, progress > 0 ? 12 : 0))
                    .overlay {
                        if active {
                            // 用實際畫出的寬度定位，且不受進度條緩動動畫影響，炫光才會貼齊進度條
                            GeometryReader { bar in
                                TimelineView(.animation(minimumInterval: 1 / 30)) { ctx in
                                    let t = ctx.date.timeIntervalSinceReferenceDate
                                    let barW = bar.size.width
                                    let glowW = min(40, max(barW * 0.5, 8))
                                    let phase = (t * 0.6).truncatingRemainder(dividingBy: 1.4) / 1.4
                                    // 從進度條左邊外側掃到右邊外側
                                    let x = -glowW + CGFloat(phase) * (barW + glowW)
                                    LinearGradient(colors: [.clear, .white.opacity(0.6), .clear], startPoint: .leading, endPoint: .trailing)
                                        .frame(width: glowW, height: bar.size.height)
                                        .offset(x: x)
                                        .frame(width: barW, height: bar.size.height, alignment: .leading)
                                }
                            }
                            .clipShape(Capsule())
                            .transaction { $0.animation = nil }
                            .allowsHitTesting(false)
                        }
                    }
                    .shadow(color: Gold.glow.opacity(0.6), radius: 8)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: progress)
    }
}
