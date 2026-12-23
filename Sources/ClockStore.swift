import Foundation
import Combine

enum WindowPinMode: String, CaseIterable {
    case floating = "floating"
    case desktop = "desktop"
    case normal = "normal"

    func label(lang: AppLanguage) -> String {
        if lang.isEnglish {
            switch self {
            case .floating: return "Always on Top"
            case .desktop: return "Stick to Desktop"
            case .normal: return "Normal Window"
            }
        }
        switch self {
        case .floating: return "悬浮置顶"
        case .desktop: return "贴在桌面"
        case .normal: return "普通窗口"
        }
    }

    var icon: String {
        switch self {
        case .floating: return "pin.fill"
        case .desktop: return "macwindow.on.rectangle"
        case .normal: return "macwindow"
        }
    }

    var next: WindowPinMode {
        switch self {
        case .floating: return .desktop
        case .desktop: return .floating
        case .normal: return .floating
        }
    }
}

@MainActor
final class ClockStore: ObservableObject {
    @Published var now: Date = Date()
    @Published var isCustomTime: Bool = false
    @Published var customDate: Date = Date()
    @Published var showLocalPicker: Bool = false
    @Published var showTargetPicker: Bool = false
    @Published var showDatePicker: Bool = false
    @Published var showMoreMenu: Bool = false {
        didSet { onCompactChanged?() }
    }
    @Published var citySearchQuery: String = ""

    @Published var localCityId: String {
        didSet { UserDefaults.standard.set(localCityId, forKey: "DualClock.localCityId") }
    }
    @Published var targetCityId: String {
        didSet { UserDefaults.standard.set(targetCityId, forKey: "DualClock.targetCityId") }
    }
    @Published var use24Hour: Bool {
        didSet { UserDefaults.standard.set(use24Hour, forKey: "DualClock.use24Hour") }
    }
    @Published var isCompact: Bool {
        didSet {
            UserDefaults.standard.set(isCompact, forKey: "DualClock.isCompact")
            onCompactChanged?()
        }
    }
    @Published var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: "DualClock.language")
            onLanguageChanged?()
        }
    }
    @Published var pinMode: WindowPinMode {
        didSet {
            UserDefaults.standard.set(pinMode.rawValue, forKey: "DualClock.pinMode")
            onPinModeChanged?(pinMode)
        }
    }
    @Published var windowOpacity: Double {
        didSet {
            let clamped = max(0.35, min(1.0, windowOpacity))
            UserDefaults.standard.set(clamped, forKey: "DualClock.windowOpacity")
            onOpacityChanged?(clamped)
        }
    }

    var onPinModeChanged: ((WindowPinMode) -> Void)?
    var onOpacityChanged: ((Double) -> Void)?
    var onCompactChanged: (() -> Void)?
    var onLanguageChanged: (() -> Void)?
    var onTick: (() -> Void)?

    private var timer: Timer?

    var localCity: CityOption {
        CityOption.find(by: localCityId)
    }

    var targetCity: CityOption {
        CityOption.find(by: targetCityId)
    }

    var activeDate: Date {
        isCustomTime ? customDate : now
    }

    /// Minutes from midnight (0...1435) in localCity's timezone
    var localMinutesOfDay: Double {
        let cal = localCity.calendar()
        let hour = cal.component(.hour, from: activeDate)
        let minute = cal.component(.minute, from: activeDate)
        return Double(hour * 60 + minute)
    }

    init() {
        let defaults = UserDefaults.standard
        self.localCityId = defaults.string(forKey: "DualClock.localCityId") ?? "America/Los_Angeles"
        self.targetCityId = defaults.string(forKey: "DualClock.targetCityId") ?? "Asia/Shanghai"
        self.use24Hour = defaults.object(forKey: "DualClock.use24Hour") as? Bool ?? true
        self.isCompact = defaults.object(forKey: "DualClock.isCompact") as? Bool ?? false
        if let rawLang = defaults.string(forKey: "DualClock.language"),
           let lang = AppLanguage(rawValue: rawLang) {
            self.language = lang
        } else {
            self.language = .zh
        }
        if let raw = defaults.string(forKey: "DualClock.pinMode"),
           let mode = WindowPinMode(rawValue: raw) {
            self.pinMode = mode
        } else {
            self.pinMode = .floating
        }
        let savedOpacity = defaults.object(forKey: "DualClock.windowOpacity") as? Double ?? 0.95
        self.windowOpacity = max(0.35, min(1.0, savedOpacity))

        startTimer()
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.now = Date()
                self.onTick?()
            }
        }
        if let timer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    func setLocalMinutesOfDay(_ minutes: Double) {
        let snapped = Int((minutes / 5.0).rounded()) * 5
        let clamped = max(0, min(1435, snapped))
        let hour = clamped / 60
        let minute = clamped % 60

        let cal = localCity.calendar()
        let base = activeDate
        var comp = cal.dateComponents([.year, .month, .day], from: base)
        comp.hour = hour
        comp.minute = minute
        comp.second = 0

        if let newDate = cal.date(from: comp) {
            customDate = newDate
            isCustomTime = true
        }
    }

    func setCustomDate(_ date: Date) {
        customDate = date
        isCustomTime = true
    }

    func shiftMinutes(_ deltaMinutes: Int) {
        let base = activeDate
        customDate = base.addingTimeInterval(TimeInterval(deltaMinutes * 60))
        isCustomTime = true
    }

    func shiftDays(_ deltaDays: Int) {
        let cal = localCity.calendar()
        if let shifted = cal.date(byAdding: .day, value: deltaDays, to: activeDate) {
            customDate = shifted
            isCustomTime = true
        }
    }

    func resetToNow() {
        isCustomTime = false
        now = Date()
        customDate = now
    }

    func swapCities() {
        let temp = localCityId
        localCityId = targetCityId
        targetCityId = temp
        onTick?()
    }

    func menuBarTitle() -> String {
        let localTime = localCity.formattedHourMinute(for: now, use24Hour: use24Hour)
        let targetTime = targetCity.formattedHourMinute(for: now, use24Hour: use24Hour)
        return "\(localCity.shortCode) \(localTime) · \(targetCity.shortCode) \(targetTime)"
    }
}
