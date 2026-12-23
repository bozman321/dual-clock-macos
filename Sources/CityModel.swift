import Foundation

struct CityOption: Identifiable, Hashable, Codable {
    let id: String          // IANA timezone identifier, e.g. "America/Los_Angeles"
    let nameCN: String      // e.g. "洛杉矶"
    let nameEN: String      // e.g. "Los Angeles"
    let shortCode: String   // e.g. "LA"
    let region: String      // e.g. "美国西岸"

    var timeZone: TimeZone {
        TimeZone(identifier: id) ?? .current
    }

    static let presets: [CityOption] = [
        CityOption(id: "America/Los_Angeles", nameCN: "洛杉矶", nameEN: "Los Angeles", shortCode: "LA", region: "美国西岸"),
        CityOption(id: "Asia/Shanghai", nameCN: "上海", nameEN: "Shanghai", shortCode: "SH", region: "中国"),
        CityOption(id: "Asia/Beijing", nameCN: "北京", nameEN: "Beijing", shortCode: "BJ", region: "中国"),
        CityOption(id: "Asia/Hong_Kong", nameCN: "香港", nameEN: "Hong Kong", shortCode: "HK", region: "中国"),
        CityOption(id: "Asia/Taipei", nameCN: "台北", nameEN: "Taipei", shortCode: "TPE", region: "中国"),
        CityOption(id: "America/New_York", nameCN: "纽约", nameEN: "New York", shortCode: "NYC", region: "美国东岸"),
        CityOption(id: "America/Chicago", nameCN: "芝加哥", nameEN: "Chicago", shortCode: "CHI", region: "美国中部"),
        CityOption(id: "America/Denver", nameCN: "丹佛", nameEN: "Denver", shortCode: "DEN", region: "美国山地"),
        CityOption(id: "America/Vancouver", nameCN: "温哥华", nameEN: "Vancouver", shortCode: "YVR", region: "加拿大"),
        CityOption(id: "America/Toronto", nameCN: "多伦多", nameEN: "Toronto", shortCode: "YYZ", region: "加拿大"),
        CityOption(id: "Europe/London", nameCN: "伦敦", nameEN: "London", shortCode: "LDN", region: "英国"),
        CityOption(id: "Europe/Paris", nameCN: "巴黎", nameEN: "Paris", shortCode: "PAR", region: "法国"),
        CityOption(id: "Europe/Berlin", nameCN: "柏林", nameEN: "Berlin", shortCode: "BER", region: "德国"),
        CityOption(id: "Europe/Zurich", nameCN: "苏黎世", nameEN: "Zurich", shortCode: "ZRH", region: "瑞士"),
        CityOption(id: "Asia/Tokyo", nameCN: "东京", nameEN: "Tokyo", shortCode: "TYO", region: "日本"),
        CityOption(id: "Asia/Seoul", nameCN: "首尔", nameEN: "Seoul", shortCode: "SEL", region: "韩国"),
        CityOption(id: "Asia/Singapore", nameCN: "新加坡", nameEN: "Singapore", shortCode: "SIN", region: "新加坡"),
        CityOption(id: "Asia/Bangkok", nameCN: "曼谷", nameEN: "Bangkok", shortCode: "BKK", region: "泰国"),
        CityOption(id: "Asia/Dubai", nameCN: "迪拜", nameEN: "Dubai", shortCode: "DXB", region: "阿联酋"),
        CityOption(id: "Australia/Sydney", nameCN: "悉尼", nameEN: "Sydney", shortCode: "SYD", region: "澳大利亚"),
        CityOption(id: "Australia/Melbourne", nameCN: "墨尔本", nameEN: "Melbourne", shortCode: "MEL", region: "澳大利亚"),
        CityOption(id: "Pacific/Auckland", nameCN: "奥克兰", nameEN: "Auckland", shortCode: "AKL", region: "新西兰"),
        CityOption(id: "Pacific/Honolulu", nameCN: "夏威夷", nameEN: "Honolulu", shortCode: "HNL", region: "美国"),
    ]

    static func find(by id: String) -> CityOption {
        // Note: "Asia/Beijing" is normalized to Asia/Shanghai for IANA compatibility
        if let found = presets.first(where: { $0.id == id }) {
            return found
        }
        return presets[0]
    }

    var effectiveTimeZone: TimeZone {
        if id == "Asia/Beijing" {
            return TimeZone(identifier: "Asia/Shanghai") ?? .current
        }
        return TimeZone(identifier: id) ?? .current
    }

    func calendar() -> Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = effectiveTimeZone
        cal.locale = Locale(identifier: "zh_CN")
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

    func formattedDateAndWeekday(for date: Date) -> String {
        let f = DateFormatter()
        f.timeZone = effectiveTimeZone
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 EEE"
        return f.string(from: date)
    }

    func tzAbbreviation(for date: Date) -> String {
        effectiveTimeZone.abbreviation(for: date) ?? ""
    }

    func timeOfDayInfo(for date: Date) -> (label: String, symbol: String, isNight: Bool) {
        let hour = calendar().component(.hour, from: date)
        switch hour {
        case 5..<8:
            return ("清晨", "sunrise.fill", false)
        case 8..<12:
            return ("上午", "sun.max.fill", false)
        case 12..<14:
            return ("中午", "sun.max.fill", false)
        case 14..<18:
            return ("下午", "sun.haze.fill", false)
        case 18..<20:
            return ("傍晚", "sunset.fill", false)
        case 20..<23:
            return ("晚上", "moon.fill", true)
        default:
            return ("深夜", "moon.stars.fill", true)
        }
    }

    func relativeDayInfo(for date: Date, comparedTo baseCity: CityOption) -> (text: String, delta: Int) {
        let targetCal = calendar()
        let baseCal = baseCity.calendar()

        let tComp = targetCal.dateComponents([.year, .month, .day], from: date)
        let bComp = baseCal.dateComponents([.year, .month, .day], from: date)

        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = TimeZone(secondsFromGMT: 0)!

        guard let tDay = utcCal.date(from: tComp),
              let bDay = utcCal.date(from: bComp),
              let diff = utcCal.dateComponents([.day], from: bDay, to: tDay).day else {
            return ("今天", 0)
        }

        switch diff {
        case 0: return ("同一天", 0)
        case 1: return ("明天 +1天", 1)
        case -1: return ("昨天 -1天", -1)
        case let d where d > 1: return ("+\(d)天", d)
        default: return ("\(diff)天", diff)
        }
    }

    func offsetDifferenceText(comparedTo baseCity: CityOption, at date: Date) -> String {
        let diffSeconds = effectiveTimeZone.secondsFromGMT(for: date) - baseCity.effectiveTimeZone.secondsFromGMT(for: date)
        if diffSeconds == 0 {
            return "\(nameCN)与\(baseCity.nameCN)无时差"
        }
        let hours = Double(abs(diffSeconds)) / 3600.0
        let hourStr: String
        if hours.truncatingRemainder(dividingBy: 1) == 0 {
            hourStr = "\(Int(hours)) 小时"
        } else {
            hourStr = String(format: "%.1f 小时", hours)
        }
        if diffSeconds > 0 {
            return "\(nameCN)比\(baseCity.nameCN)快 \(hourStr)"
        } else {
            return "\(nameCN)比\(baseCity.nameCN)慢 \(hourStr)"
        }
    }
}
