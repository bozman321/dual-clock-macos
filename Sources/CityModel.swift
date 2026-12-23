import Foundation

enum AppLanguage: String, CaseIterable {
    case zh = "zh"
    case en = "en"

    var isEnglish: Bool { self == .en }

    var toggleLabel: String {
        switch self {
        case .zh: return "中"
        case .en: return "EN"
        }
    }

    var toggled: AppLanguage {
        self == .zh ? .en : .zh
    }
}

struct CityOption: Identifiable, Hashable, Codable {
    let id: String          // IANA timezone identifier, e.g. "America/Los_Angeles"
    let nameCN: String      // e.g. "洛杉矶"
    let nameEN: String      // e.g. "Los Angeles"
    let shortCode: String   // e.g. "LA"
    let regionCN: String    // e.g. "美国西岸"
    let regionEN: String    // e.g. "US West"

    static let presets: [CityOption] = [
        CityOption(id: "America/Los_Angeles", nameCN: "洛杉矶", nameEN: "Los Angeles", shortCode: "LA", regionCN: "美国西岸", regionEN: "US West"),
        CityOption(id: "Asia/Shanghai", nameCN: "上海", nameEN: "Shanghai", shortCode: "SH", regionCN: "中国", regionEN: "China"),
        CityOption(id: "Asia/Beijing", nameCN: "北京", nameEN: "Beijing", shortCode: "BJ", regionCN: "中国", regionEN: "China"),
        CityOption(id: "Asia/Hong_Kong", nameCN: "香港", nameEN: "Hong Kong", shortCode: "HK", regionCN: "中国", regionEN: "China"),
        CityOption(id: "Asia/Taipei", nameCN: "台北", nameEN: "Taipei", shortCode: "TPE", regionCN: "中国", regionEN: "Taiwan"),
        CityOption(id: "America/New_York", nameCN: "纽约", nameEN: "New York", shortCode: "NYC", regionCN: "美国东岸", regionEN: "US East"),
        CityOption(id: "America/Chicago", nameCN: "芝加哥", nameEN: "Chicago", shortCode: "CHI", regionCN: "美国中部", regionEN: "US Central"),
        CityOption(id: "America/Denver", nameCN: "丹佛", nameEN: "Denver", shortCode: "DEN", regionCN: "美国山地", regionEN: "US Mountain"),
        CityOption(id: "America/Vancouver", nameCN: "温哥华", nameEN: "Vancouver", shortCode: "YVR", regionCN: "加拿大", regionEN: "Canada"),
        CityOption(id: "America/Toronto", nameCN: "多伦多", nameEN: "Toronto", shortCode: "YYZ", regionCN: "加拿大", regionEN: "Canada"),
        CityOption(id: "Europe/London", nameCN: "伦敦", nameEN: "London", shortCode: "LDN", regionCN: "英国", regionEN: "UK"),
        CityOption(id: "Europe/Paris", nameCN: "巴黎", nameEN: "Paris", shortCode: "PAR", regionCN: "法国", regionEN: "France"),
        CityOption(id: "Europe/Berlin", nameCN: "柏林", nameEN: "Berlin", shortCode: "BER", regionCN: "德国", regionEN: "Germany"),
        CityOption(id: "Europe/Zurich", nameCN: "苏黎世", nameEN: "Zurich", shortCode: "ZRH", regionCN: "瑞士", regionEN: "Switzerland"),
        CityOption(id: "Asia/Tokyo", nameCN: "东京", nameEN: "Tokyo", shortCode: "TYO", regionCN: "日本", regionEN: "Japan"),
        CityOption(id: "Asia/Seoul", nameCN: "首尔", nameEN: "Seoul", shortCode: "SEL", regionCN: "韩国", regionEN: "South Korea"),
        CityOption(id: "Asia/Singapore", nameCN: "新加坡", nameEN: "Singapore", shortCode: "SIN", regionCN: "新加坡", regionEN: "Singapore"),
        CityOption(id: "Asia/Bangkok", nameCN: "曼谷", nameEN: "Bangkok", shortCode: "BKK", regionCN: "泰国", regionEN: "Thailand"),
        CityOption(id: "Asia/Dubai", nameCN: "迪拜", nameEN: "Dubai", shortCode: "DXB", regionCN: "阿联酋", regionEN: "UAE"),
        CityOption(id: "Australia/Sydney", nameCN: "悉尼", nameEN: "Sydney", shortCode: "SYD", regionCN: "澳大利亚", regionEN: "Australia"),
        CityOption(id: "Australia/Melbourne", nameCN: "墨尔本", nameEN: "Melbourne", shortCode: "MEL", regionCN: "澳大利亚", regionEN: "Australia"),
        CityOption(id: "Pacific/Auckland", nameCN: "奥克兰", nameEN: "Auckland", shortCode: "AKL", regionCN: "新西兰", regionEN: "New Zealand"),
        CityOption(id: "Pacific/Honolulu", nameCN: "夏威夷", nameEN: "Honolulu", shortCode: "HNL", regionCN: "美国", regionEN: "US Hawaii"),
    ]

    static func find(by id: String) -> CityOption {
        if let found = presets.first(where: { $0.id == id }) {
            return found
        }
        return presets[0]
    }

    func displayName(lang: AppLanguage) -> String {
        lang.isEnglish ? nameEN : nameCN
    }

    func secondaryName(lang: AppLanguage) -> String {
        lang.isEnglish ? nameCN : nameEN
    }

    func regionName(lang: AppLanguage) -> String {
        lang.isEnglish ? regionEN : regionCN
    }

    var effectiveTimeZone: TimeZone {
        if id == "Asia/Beijing" {
            return TimeZone(identifier: "Asia/Shanghai") ?? .current
        }
        return TimeZone(identifier: id) ?? .current
    }

    func calendar(lang: AppLanguage = .zh) -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = effectiveTimeZone
        cal.locale = Locale(identifier: lang.isEnglish ? "en_US" : "zh_CN")
        return cal
    }

    func formattedHourMinute(for date: Date, use24Hour: Bool) -> String {
        let f = DateFormatter()
        f.timeZone = effectiveTimeZone
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = use24Hour ? "HH:mm" : "hh:mm"
        return f.string(from: date)
    }

    func formattedSeconds(for date: Date) -> String {
        let f = DateFormatter()
        f.timeZone = effectiveTimeZone
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "ss"
        return f.string(from: date)
    }

    func amPmLabel(for date: Date) -> String {
        let hour = calendar().component(.hour, from: date)
        return hour < 12 ? "AM" : "PM"
    }

    func formattedDateAndWeekday(for date: Date, lang: AppLanguage) -> String {
        let f = DateFormatter()
        f.timeZone = effectiveTimeZone
        if lang.isEnglish {
            f.locale = Locale(identifier: "en_US")
            f.dateFormat = "EEE, MMM d"
        } else {
            f.locale = Locale(identifier: "zh_CN")
            f.dateFormat = "M月d日 EEE"
        }
        return f.string(from: date)
    }

    func tzAbbreviation(for date: Date) -> String {
        effectiveTimeZone.abbreviation(for: date) ?? ""
    }

    func timeOfDayInfo(for date: Date, lang: AppLanguage) -> (label: String, symbol: String, isNight: Bool) {
        let hour = calendar().component(.hour, from: date)
        switch hour {
        case 5..<8:
            return (lang.isEnglish ? "Dawn" : "清晨", "sunrise.fill", false)
        case 8..<12:
            return (lang.isEnglish ? "Morning" : "上午", "sun.max.fill", false)
        case 12..<14:
            return (lang.isEnglish ? "Noon" : "中午", "sun.max.fill", false)
        case 14..<18:
            return (lang.isEnglish ? "Afternoon" : "下午", "sun.haze.fill", false)
        case 18..<20:
            return (lang.isEnglish ? "Evening" : "傍晚", "sunset.fill", false)
        case 20..<23:
            return (lang.isEnglish ? "Night" : "晚上", "moon.fill", true)
        default:
            return (lang.isEnglish ? "Late Night" : "深夜", "moon.stars.fill", true)
        }
    }

    func relativeDayInfo(for date: Date, comparedTo baseCity: CityOption, lang: AppLanguage) -> (text: String, delta: Int) {
        let targetCal = calendar()
        let baseCal = baseCity.calendar()

        let tComp = targetCal.dateComponents([.year, .month, .day], from: date)
        let bComp = baseCal.dateComponents([.year, .month, .day], from: date)

        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = TimeZone(secondsFromGMT: 0)!

        guard let tDay = utcCal.date(from: tComp),
              let bDay = utcCal.date(from: bComp),
              let diff = utcCal.dateComponents([.day], from: bDay, to: tDay).day else {
            return (lang.isEnglish ? "Today" : "今天", 0)
        }

        if lang.isEnglish {
            switch diff {
            case 0: return ("Same Day", 0)
            case 1: return ("+1d", 1)
            case -1: return ("-1d", -1)
            case let d where d > 1: return ("+\(d)d", d)
            default: return ("\(diff)d", diff)
            }
        } else {
            switch diff {
            case 0: return ("同一天", 0)
            case 1: return ("明天 +1天", 1)
            case -1: return ("昨天 -1天", -1)
            case let d where d > 1: return ("+\(d)天", d)
            default: return ("\(diff)天", diff)
            }
        }
    }

    func offsetDifferenceText(comparedTo baseCity: CityOption, at date: Date, lang: AppLanguage) -> String {
        let diffSeconds = effectiveTimeZone.secondsFromGMT(for: date) - baseCity.effectiveTimeZone.secondsFromGMT(for: date)
        let selfName = displayName(lang: lang)
        let baseName = baseCity.displayName(lang: lang)

        if diffSeconds == 0 {
            return lang.isEnglish ? "Same time zone" : "\(selfName)与\(baseName)无时差"
        }

        let hours = Double(abs(diffSeconds)) / 3600.0
        let hourVal = hours.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(hours))" : String(format: "%.1f", hours)

        if lang.isEnglish {
            return diffSeconds > 0
                ? "\(shortCode) +\(hourVal)h ahead of \(baseCity.shortCode)"
                : "\(shortCode) -\(hourVal)h behind \(baseCity.shortCode)"
        } else {
            return diffSeconds > 0
                ? "\(selfName)比\(baseName)快 \(hourVal) 小时"
                : "\(selfName)比\(baseName)慢 \(hourVal) 小时"
        }
    }
}
