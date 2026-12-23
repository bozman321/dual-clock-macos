import SwiftUI
import AppKit

struct VisualEffectBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = .active
    }
}

struct ContentView: View {
    @ObservedObject var store: ClockStore
    var onHideRequested: () -> Void

    private var lang: AppLanguage { store.language }
    private var isEN: Bool { lang.isEnglish }

    var body: some View {
        VStack(spacing: 12) {
            headerBar

            HStack(spacing: 10) {
                CityClockCard(
                    roleLabel: isEN ? "Local" : "当地",
                    city: store.localCity,
                    date: store.activeDate,
                    use24Hour: store.use24Hour,
                    showSeconds: !store.isCustomTime,
                    lang: lang,
                    relativeDay: nil,
                    isAccent: false,
                    onSelectCity: {
                        store.citySearchQuery = ""
                        store.showLocalPicker = true
                    },
                    onTapTime: { store.showDatePicker = true }
                )
                .popover(isPresented: $store.showLocalPicker, arrowEdge: .bottom) {
                    CityPickerPopover(
                        title: isEN ? "Select Local City" : "选择当地城市",
                        selectedCityId: $store.localCityId,
                        query: $store.citySearchQuery,
                        referenceDate: store.activeDate,
                        use24Hour: store.use24Hour,
                        lang: lang,
                        onDismiss: { store.showLocalPicker = false }
                    )
                }

                CityClockCard(
                    roleLabel: isEN ? "Target" : "目标",
                    city: store.targetCity,
                    date: store.activeDate,
                    use24Hour: store.use24Hour,
                    showSeconds: !store.isCustomTime,
                    lang: lang,
                    relativeDay: store.targetCity.relativeDayInfo(for: store.activeDate, comparedTo: store.localCity, lang: lang),
                    isAccent: true,
                    onSelectCity: {
                        store.citySearchQuery = ""
                        store.showTargetPicker = true
                    },
                    onTapTime: nil
                )
                .popover(isPresented: $store.showTargetPicker, arrowEdge: .bottom) {
                    CityPickerPopover(
                        title: isEN ? "Select Target City" : "选择目标城市",
                        selectedCityId: $store.targetCityId,
                        query: $store.citySearchQuery,
                        referenceDate: store.activeDate,
                        use24Hour: store.use24Hour,
                        lang: lang,
                        onDismiss: { store.showTargetPicker = false }
                    )
                }
            }

            if !store.isCompact {
                converterPanel
            }

            if store.showMoreMenu {
                MoreSettingsDrawer(store: store)
            }
        }
        .padding(14)
        .frame(width: 454)
        .fixedSize(horizontal: true, vertical: true)
        .background(
            ZStack {
                VisualEffectBackground(material: .hudWindow, blendingMode: .behindWindow)
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.primary.opacity(0.03))
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.15), lineWidth: 1)
        )
    }

    private var headerBar: some View {
        HStack(spacing: 6) {
            // Live / Custom status indicator
            HStack(spacing: 5) {
                Circle()
                    .fill(store.isCustomTime ? Color.orange : Color.green)
                    .frame(width: 7, height: 7)
                Text(store.isCustomTime ? (isEN ? "Preview" : "换算中") : (isEN ? "Live" : "实时"))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(store.isCustomTime ? .orange : .secondary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                Capsule()
                    .fill(store.isCustomTime ? Color.orange.opacity(0.14) : Color.primary.opacity(0.06))
            )
            .fixedSize()

            // Offset summary
            Text(store.targetCity.offsetDifferenceText(comparedTo: store.localCity, at: store.activeDate, lang: lang))
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.secondary)
                .lineLimit(1)
                .truncationMode(.tail)

            Spacer(minLength: 4)

            // Action buttons (clean 3-button layout; settings expand cleanly below without covering clocks)
            HStack(spacing: 5) {
                HeaderIconButton(
                    systemName: "ellipsis",
                    helpText: isEN ? "Settings (Swap, 12/24H, Language, Pin, Opacity)" : "更多设置（互换城市、12/24H、语言、置顶、透明度）",
                    isHighlighted: store.showMoreMenu
                ) {
                    store.showMoreMenu.toggle()
                }

                HeaderIconButton(
                    systemName: store.isCompact ? "chevron.down" : "chevron.up",
                    helpText: store.isCompact
                        ? (isEN ? "Expand Converter" : "展开时间换算条")
                        : (isEN ? "Collapse to Compact Clock" : "收起为精简双时钟")
                ) {
                    store.isCompact.toggle()
                }

                HeaderIconButton(
                    systemName: "arrow.up.to.line.compact",
                    helpText: isEN
                        ? "Minimize to Menu Bar (Click menu bar clock to restore)"
                        : "最小化到顶部菜单栏（点击顶栏时间可随时恢复）"
                ) {
                    onHideRequested()
                }
            }
        }
    }

    private var converterPanel: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Text(
                    isEN
                        ? "Pick \(store.localCity.nameEN) time to see \(store.targetCity.nameEN)"
                        : "拖动或选择「\(store.localCity.nameCN)」时间，看「\(store.targetCity.nameCN)」对应时间"
                )
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.secondary)
                .lineLimit(1)

                Spacer(minLength: 4)

                if store.isCustomTime {
                    Button {
                        store.resetToNow()
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 9, weight: .bold))
                            Text(isEN ? "Now" : "回到现在")
                                .font(.system(size: 10.5, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.accentColor))
                    }
                    .buttonStyle(.plain)
                    .fixedSize()
                }
            }

            VStack(spacing: 4) {
                LinearGradient(
                    colors: [
                        Color.indigo.opacity(0.55),
                        Color.orange.opacity(0.55),
                        Color.cyan.opacity(0.50),
                        Color.orange.opacity(0.55),
                        Color.indigo.opacity(0.55)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(height: 3.5)
                .clipShape(Capsule())

                Slider(
                    value: Binding(
                        get: { store.localMinutesOfDay },
                        set: { store.setLocalMinutesOfDay($0) }
                    ),
                    in: 0...1435,
                    step: 5
                )
                .controlSize(.small)

                HStack {
                    Text("00:00")
                    Spacer()
                    Text("06:00")
                    Spacer()
                    Text("12:00")
                    Spacer()
                    Text("18:00")
                    Spacer()
                    Text("23:55")
                }
                .font(.system(size: 9.5, weight: .regular, design: .monospaced))
                .foregroundColor(.secondary.opacity(0.85))
            }

            HStack(spacing: 6) {
                QuickStepButton(title: isEN ? "-1d" : "前一天") { store.shiftDays(-1) }
                QuickStepButton(title: "-1h") { store.shiftMinutes(-60) }
                QuickStepButton(title: "+1h") { store.shiftMinutes(60) }
                QuickStepButton(title: isEN ? "+1d" : "后一天") { store.shiftDays(1) }

                Spacer(minLength: 4)

                Button {
                    store.showDatePicker = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.system(size: 11))
                        Text(isEN ? "Pick Date" : "精确选时间")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundColor(.primary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(Color.primary.opacity(0.08))
                    )
                }
                .buttonStyle(.plain)
                .fixedSize()
                .popover(isPresented: $store.showDatePicker, arrowEdge: .bottom) {
                    ExactTimePickerPopover(store: store, onClose: { store.showDatePicker = false })
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(Color.primary.opacity(0.05))
        )
    }
}

struct CityClockCard: View {
    let roleLabel: String
    let city: CityOption
    let date: Date
    let use24Hour: Bool
    let showSeconds: Bool
    let lang: AppLanguage
    let relativeDay: (text: String, delta: Int)?
    let isAccent: Bool
    let onSelectCity: () -> Void
    let onTapTime: (() -> Void)?

    var body: some View {
        let dayInfo = city.timeOfDayInfo(for: date, lang: lang)

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 5) {
                Text(roleLabel)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(isAccent ? .accentColor : .secondary)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(isAccent ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.07))
                    )
                    .fixedSize()

                Button(action: onSelectCity) {
                    HStack(spacing: 3) {
                        Text(city.displayName(lang: lang))
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.primary)
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.secondary)
                    }
                }
                .buttonStyle(.plain)
                .help(lang.isEnglish ? "Click to change city" : "点击切换城市")

                Spacer(minLength: 2)

                HStack(spacing: 3) {
                    Image(systemName: dayInfo.symbol)
                        .font(.system(size: 10.5))
                        .foregroundColor(dayInfo.isNight ? .indigo : .orange)
                    Text(dayInfo.label)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                }
                .fixedSize()
            }

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(city.formattedHourMinute(for: date, use24Hour: use24Hour))
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(isAccent ? .accentColor : .primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                if showSeconds {
                    Text(":\(city.formattedSeconds(for: date))")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }

                if !use24Hour {
                    Text(city.amPmLabel(for: date))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(.secondary)
                        .padding(.leading, 2)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                onTapTime?()
            }

            HStack(spacing: 5) {
                Text(city.formattedDateAndWeekday(for: date, lang: lang))
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(.secondary)
                    .lineLimit(1)

                Spacer(minLength: 2)

                if let rel = relativeDay {
                    Text(rel.text)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(rel.delta == 0 ? .secondary : (rel.delta > 0 ? .orange : .blue))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(
                                    rel.delta == 0
                                        ? Color.primary.opacity(0.07)
                                        : (rel.delta > 0 ? Color.orange.opacity(0.16) : Color.blue.opacity(0.16))
                                )
                        )
                        .fixedSize()
                } else {
                    Text(city.tzAbbreviation(for: date))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary.opacity(0.85))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.primary.opacity(0.06)))
                        .fixedSize()
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isAccent ? Color.accentColor.opacity(0.07) : Color.primary.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    isAccent ? Color.accentColor.opacity(0.22) : Color.primary.opacity(0.08),
                    lineWidth: 1
                )
        )
    }
}

struct HeaderIconButton: View {
    let systemName: String
    let helpText: String
    var isHighlighted: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(isHighlighted ? .accentColor : .secondary)
                .frame(width: 24, height: 22)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isHighlighted ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.07))
                )
        }
        .buttonStyle(.plain)
        .help(helpText)
    }
}

struct QuickStepButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.primary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.primary.opacity(0.07))
                )
        }
        .buttonStyle(.plain)
        .fixedSize()
    }
}

struct CityPickerPopover: View {
    let title: String
    @Binding var selectedCityId: String
    @Binding var query: String
    let referenceDate: Date
    let use24Hour: Bool
    let lang: AppLanguage
    let onDismiss: () -> Void

    private var filteredCities: [CityOption] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return CityOption.presets }
        return CityOption.presets.filter {
            $0.nameCN.localizedCaseInsensitiveContains(trimmed)
                || $0.nameEN.localizedCaseInsensitiveContains(trimmed)
                || $0.shortCode.localizedCaseInsensitiveContains(trimmed)
                || $0.regionCN.localizedCaseInsensitiveContains(trimmed)
                || $0.regionEN.localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                Spacer()
            }

            TextField(
                lang.isEnglish ? "Search city (Name / Code)" : "搜索城市（中文 / 英文 / 简写）",
                text: $query
            )
            .textFieldStyle(.roundedBorder)
            .controlSize(.small)

            ScrollView {
                LazyVStack(spacing: 3) {
                    ForEach(filteredCities) { city in
                        let isSelected = city.id == selectedCityId
                        Button {
                            selectedCityId = city.id
                            onDismiss()
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    HStack(spacing: 5) {
                                        Text(city.displayName(lang: lang))
                                            .font(.system(size: 12.5, weight: isSelected ? .bold : .medium))
                                        Text(city.secondaryName(lang: lang))
                                            .font(.system(size: 10.5))
                                            .foregroundColor(.secondary)
                                    }
                                    Text("\(city.regionName(lang: lang)) · \(city.tzAbbreviation(for: referenceDate))")
                                        .font(.system(size: 10))
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                Text(city.formattedHourMinute(for: referenceDate, use24Hour: use24Hour))
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundColor(isSelected ? .accentColor : .primary)

                                if isSelected {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(.accentColor)
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(isSelected ? Color.accentColor.opacity(0.14) : Color.clear)
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .frame(height: 240)
        }
        .padding(12)
        .frame(width: 265)
    }
}

struct MoreSettingsDrawer: View {
    @ObservedObject var store: ClockStore

    private var isEN: Bool { store.language.isEnglish }
    private let opacityPresets: [(String, Double)] = [
        ("50%", 0.50),
        ("70%", 0.70),
        ("85%", 0.85),
        ("100%", 1.00)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(isEN ? "Quick Settings" : "快捷设置")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
                Spacer()
                Button {
                    store.swapCities()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.system(size: 10, weight: .semibold))
                        Text(isEN ? "Swap Cities" : "互换两地")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundColor(.accentColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        Capsule().fill(Color.accentColor.opacity(0.14))
                    )
                }
                .buttonStyle(.plain)

                Button {
                    store.showMoreMenu = false
                } label: {
                    Text(isEN ? "Done" : "收起")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            Capsule().fill(Color.primary.opacity(0.07))
                        )
                }
                .buttonStyle(.plain)
            }

            // Row 1: Time Format + Language + Window Layer
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isEN ? "Format" : "时间制")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                    HStack(spacing: 4) {
                        SegmentPill(title: "24H", isSelected: store.use24Hour) {
                            store.use24Hour = true
                        }
                        SegmentPill(title: "12H", isSelected: !store.use24Hour) {
                            store.use24Hour = false
                        }
                    }
                }
                .frame(width: 96)

                VStack(alignment: .leading, spacing: 4) {
                    Text(isEN ? "Language" : "语言")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                    HStack(spacing: 4) {
                        SegmentPill(title: "中文", isSelected: store.language == .zh) {
                            store.language = .zh
                        }
                        SegmentPill(title: "EN", isSelected: store.language == .en) {
                            store.language = .en
                        }
                    }
                }
                .frame(width: 96)

                VStack(alignment: .leading, spacing: 4) {
                    Text(isEN ? "Layer" : "窗口层级")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                    HStack(spacing: 4) {
                        SegmentPill(
                            title: isEN ? "Top" : "置顶",
                            isSelected: store.pinMode == .floating
                        ) {
                            store.pinMode = .floating
                        }
                        SegmentPill(
                            title: isEN ? "Desktop" : "贴桌面",
                            isSelected: store.pinMode == .desktop
                        ) {
                            store.pinMode = .desktop
                        }
                    }
                }
            }

            // Row 2: Opacity slider + presets
            HStack(spacing: 8) {
                Text(isEN ? "Opacity" : "透明度")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundColor(.secondary)
                    .fixedSize()

                Slider(value: $store.windowOpacity, in: 0.35...1.0, step: 0.01)
                    .controlSize(.small)

                Text("\(Int((store.windowOpacity * 100).rounded()))%")
                    .font(.system(size: 10.5, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.accentColor)
                    .frame(width: 34, alignment: .trailing)

                HStack(spacing: 3) {
                    ForEach(opacityPresets, id: \.0) { label, value in
                        let isSelected = abs(store.windowOpacity - value) < 0.03
                        Button {
                            store.windowOpacity = value
                        } label: {
                            Text(label)
                                .font(.system(size: 10, weight: isSelected ? .bold : .medium, design: .rounded))
                                .foregroundColor(isSelected ? .white : .secondary)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 3)
                                .background(
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .fill(isSelected ? Color.accentColor : Color.primary.opacity(0.07))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(Color.primary.opacity(0.05))
        )
    }
}

struct SegmentPill: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                .foregroundColor(isSelected ? .white : .primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4.5)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(isSelected ? Color.accentColor : Color.primary.opacity(0.07))
                )
        }
        .buttonStyle(.plain)
    }
}

struct ExactTimePickerPopover: View {
    @ObservedObject var store: ClockStore
    let onClose: () -> Void

    private var lang: AppLanguage { store.language }
    private var isEN: Bool { lang.isEnglish }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(
                isEN
                    ? "Pick date & time in \(store.localCity.nameEN)"
                    : "选择「\(store.localCity.nameCN)」具体日期与时间"
            )
            .font(.system(size: 12, weight: .semibold))

            DatePicker(
                "",
                selection: Binding(
                    get: { store.activeDate },
                    set: { store.setCustomDate($0) }
                ),
                displayedComponents: [.date, .hourAndMinute]
            )
            .labelsHidden()
            .datePickerStyle(.graphical)
            .environment(\.timeZone, store.localCity.effectiveTimeZone)

            Divider()

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        isEN
                            ? "Time in \(store.targetCity.nameEN)"
                            : "对应「\(store.targetCity.nameCN)」时间"
                    )
                    .font(.system(size: 10.5))
                    .foregroundColor(.secondary)

                    Text("\(store.targetCity.formattedDateAndWeekday(for: store.activeDate, lang: lang)) \(store.targetCity.formattedHourMinute(for: store.activeDate, use24Hour: store.use24Hour))")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(.accentColor)
                }
                Spacer()
                Button(isEN ? "Done" : "完成") {
                    onClose()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding(12)
        .frame(width: 280)
    }
}
