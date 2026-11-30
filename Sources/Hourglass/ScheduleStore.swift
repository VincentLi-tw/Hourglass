import Foundation
import HourglassCore

/// 設定只存在這台 Mac 的 UserDefaults，不會上傳。
@MainActor
final class ScheduleStore: ObservableObject {
    private let key = "workSchedule.v1"
    private let configuredKey = "hasConfigured.v1"
    private let privacyKey = "privacyBlur.v1"
    private let funKey = "funContent.v1"

    @Published var schedule: WorkSchedule { didSet { save() } }
    @Published var hasConfigured: Bool { didSet { UserDefaults.standard.set(hasConfigured, forKey: configuredKey) } }
    @Published var privacyBlur: Bool { didSet { UserDefaults.standard.set(privacyBlur, forKey: privacyKey) } }
    /// 自訂金句與物品價格
    @Published var fun: FunContent {
        didSet {
            if let data = try? JSONEncoder().encode(fun) { UserDefaults.standard.set(data, forKey: funKey) }
        }
    }

    init() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: key), let s = try? JSONDecoder().decode(WorkSchedule.self, from: data) {
            schedule = s
        } else {
            schedule = .default
        }
        hasConfigured = d.bool(forKey: configuredKey)
        privacyBlur = d.bool(forKey: privacyKey)
        if let data = d.data(forKey: funKey), let f = try? JSONDecoder().decode(FunContent.self, from: data) {
            fun = f
        } else {
            fun = .default
        }
    }

    var calculator: SalaryCalculator { SalaryCalculator(schedule: schedule) }

    private func save() {
        if let data = try? JSONEncoder().encode(schedule) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
