import SwiftUI
import HourglassCore

struct RootView: View {
    @EnvironmentObject var store: ScheduleStore
    @EnvironmentObject var presentation: PresentationState
    var onClose: () -> Void

    var body: some View {
        ZStack {
            // 彈窗關閉時整個畫面移除，所有動畫與計時器都停下，背景幾乎不耗 CPU
            if presentation.isPresented {
                card.transition(.scale(scale: 0.9, anchor: .bottom).combined(with: .opacity))
            }
        }
        .frame(width: 380, height: 560)
        .animation(.spring(response: 0.38, dampingFraction: 0.78), value: presentation.isPresented)
    }

    private var card: some View {
        ZStack {
            AuroraBackground()
            if presentation.showSettings || !store.hasConfigured {
                SettingsView()
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .move(edge: .trailing).combined(with: .opacity)))
            } else {
                DashboardView()
                    .transition(.asymmetric(insertion: .move(edge: .leading).combined(with: .opacity),
                                            removal: .move(edge: .leading).combined(with: .opacity)))
            }
        }
        .frame(width: 380, height: 560)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(LinearGradient(colors: [.white.opacity(0.35), .white.opacity(0.05)],
                                             startPoint: .top, endPoint: .bottom), lineWidth: 1)
        )
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: presentation.showSettings)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: store.hasConfigured)
        .preferredColorScheme(.dark)
    }
}

/// 流動的極光漸層背景。
struct AuroraBackground: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let f = { (v: Double) in Float(v) }
            MeshGradient(
                width: 3, height: 3,
                points: [
                    [0, 0], [f(0.5 + 0.2 * sin(t * 0.31)), 0], [1, 0],
                    [0, f(0.5 + 0.15 * sin(t * 0.43))],
                    [f(0.5 + 0.18 * sin(t * 0.52)), f(0.5 + 0.18 * cos(t * 0.37))],
                    [1, f(0.5 + 0.15 * cos(t * 0.29))],
                    [0, 1], [f(0.5 + 0.2 * cos(t * 0.35)), 1], [1, 1],
                ],
                colors: [
                    Color(red: 0.10, green: 0.05, blue: 0.25), Color(red: 0.32, green: 0.10, blue: 0.45), Color(red: 0.05, green: 0.10, blue: 0.30),
                    Color(red: 0.45, green: 0.12, blue: 0.40), Color(red: 0.12, green: 0.08, blue: 0.30), Color(red: 0.05, green: 0.30, blue: 0.40),
                    Color(red: 0.06, green: 0.04, blue: 0.16), Color(red: 0.20, green: 0.06, blue: 0.30), Color(red: 0.04, green: 0.12, blue: 0.22),
                ]
            )
        }
        .overlay(LinearGradient(colors: [.black.opacity(0.05), .black.opacity(0.35)], startPoint: .top, endPoint: .bottom))
    }
}

enum Gold {
    static let gradient = LinearGradient(
        colors: [Color(red: 1.0, green: 0.93, blue: 0.62), Color(red: 1.0, green: 0.76, blue: 0.28), Color(red: 0.93, green: 0.55, blue: 0.16)],
        startPoint: .top, endPoint: .bottom)
    static let glow = Color(red: 1.0, green: 0.78, blue: 0.3)
}
