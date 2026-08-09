import SwiftUI
import UIKit

struct MainView: View {
    @StateObject private var manager = TicketingManager()
    @StateObject private var pipEngine = PiPEngine()

    @AppStorage("targetEnabled")     private var targetEnabled: Bool = true
    @AppStorage("targetTimestamp")   private var targetTimestamp: Double = Date().timeIntervalSince1970
    @AppStorage("intervalEnabled")   private var intervalEnabled: Bool = false
    @AppStorage("intervalSeconds")   private var intervalSeconds: Double = 5.0
    @AppStorage("hapticEnabled")     private var hapticEnabled: Bool = true
    @AppStorage("prepHapticEnabled") private var prepHapticEnabled: Bool = true
    @AppStorage("beatSoundEnabled")  private var beatSoundEnabled: Bool = true
    @AppStorage("hasSeenIntro")      private var hasSeenIntro: Bool = false
    @AppStorage("appLanguage")       private var appLanguageRaw: String = AppLanguage.zhTW.rawValue

    @State private var pickedDate: Date = Date()
    @AppStorage("launchCount")        private var launchCount: Int = 0
    @State private var showSettings: Bool = false
    @State private var showHapticTip: Bool = false
    @State private var isFirstLaunch: Bool = false
    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }
    private var canStart: Bool { targetEnabled || intervalEnabled }
    private var appLanguage: AppLanguage { AppLanguage(rawValue: appLanguageRaw) ?? .zhTW }
    private var strings: AppStrings { AppStrings(appLanguage) }
    private let intervalChoices = RhythmPreset.presets
    private let primaryPurple = Color(red: 0.63, green: 0.35, blue: 1.0)
    private let cosmicPurple = Color(red: 0.26, green: 0.13, blue: 0.58)
    private let softLilac = Color(red: 0.76, green: 0.66, blue: 1.0)
    private let moonWhite = Color(red: 0.91, green: 0.89, blue: 0.95)
    private let moonGray = Color(red: 0.58, green: 0.56, blue: 0.66)
    private let deepInk = Color(red: 0.015, green: 0.014, blue: 0.028)
    private let panelFill = Color(red: 0.15, green: 0.12, blue: 0.22).opacity(0.72)
    private let panelStroke = Color(red: 0.91, green: 0.89, blue: 0.95).opacity(0.16)
    private let cardCornerRadius: CGFloat = 24
    private let controlCornerRadius: CGFloat = 18

    var body: some View {
        settingsPresentation {
            NavigationStack {
                GeometryReader { proxy in
                    ZStack(alignment: .bottom) {
                        backgroundLayer
                            .ignoresSafeArea()

                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 18) {
                                headerView
                                previewPanel
                                targetModuleCard
                                    .zIndex(1)
                                intervalModuleCard

                                if !manager.isRunning && !isFirstLaunch {
                                    AdBannerView()
                                        .frame(height: 50)
                                        .padding(.horizontal, 16)
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .top)
                            .padding(.horizontal, 18)
                            .padding(.top, topContentPadding(for: proxy.size.height))
                            .padding(.bottom, bottomContentPadding(for: proxy.size.height))
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

                        actionBar
                    }
                }
                .toolbar(.hidden, for: .navigationBar)
                .onAppear {
                    isFirstLaunch = launchCount == 0
                    launchCount += 1
                    pipEngine.configure(manager: manager)
                    pipEngine.appLanguage = appLanguage
                    normalizeIntervalSelection()
                    pickedDate = Date(timeIntervalSince1970: targetTimestamp)
                    normalizeTargetDate()
                    if !hasSeenIntro { showSettings = true }
                }
                .onChange(of: appLanguageRaw) { _ in
                    pipEngine.appLanguage = appLanguage
                }
                .onReceive(NotificationCenter.default.publisher(for: .siriStartMetronome)) { _ in
                    if !manager.isRunning { startSession() }
                }
                .preferredColorScheme(.dark)
            }
        }
    }

    private func topContentPadding(for height: CGFloat) -> CGFloat {
        height < 720 ? 28 : 18
    }

    private func bottomContentPadding(for height: CGFloat) -> CGFloat {
        height < 720 ? 106 : 122
    }

    @ViewBuilder
    private func settingsPresentation<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        if isPad {
            content()
                .fullScreenCover(isPresented: $showSettings) {
                SettingsSheetView(
                    appLanguageRaw: $appLanguageRaw,
                    beatSoundEnabled: $beatSoundEnabled,
                    prepHapticEnabled: $prepHapticEnabled
                ) {
                    hasSeenIntro = true
                }
                }
        } else {
            content()
                .sheet(isPresented: $showSettings) {
                SettingsSheetView(
                    appLanguageRaw: $appLanguageRaw,
                    beatSoundEnabled: $beatSoundEnabled,
                    prepHapticEnabled: $prepHapticEnabled
                ) {
                    hasSeenIntro = true
                }
                }
        }
    }

    private var backgroundLayer: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.06, green: 0.04, blue: 0.11),
                    deepInk,
                    Color(red: 0.01, green: 0.01, blue: 0.018)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(spacing: 0) {
                LinearGradient(
                    colors: [
                        primaryPurple.opacity(0.42),
                        cosmicPurple.opacity(0.34),
                        .clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 300)

                Spacer()

                LinearGradient(
                    colors: [
                        .clear,
                        softLilac.opacity(0.14),
                        Color.black.opacity(0.36)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 360)
            }

            LinearGradient(
                colors: [.clear, deepInk.opacity(0.78)],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var headerView: some View {
        HStack(spacing: 14) {
            Text(strings.appTitle)
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(moonWhite)

            Spacer()

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(moonWhite.opacity(0.86))
                    .frame(width: 48, height: 48)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(moonWhite.opacity(0.10))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke(moonWhite.opacity(0.18), lineWidth: 1)
                            )
                    )
                    .shadow(color: softLilac.opacity(0.24), radius: 18, x: 0, y: 8)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(strings.settingsTitle)
        }
        .padding(.top, 2)
    }

    private var previewPanel: some View {
        heroPanel {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(strings.previewTitle, systemImage: "pip")
                        .font(.headline)
                        .foregroundStyle(moonWhite)

                    Spacer()

                    statusPill
                }

                PiPHostView(view: pipEngine.containerView)
                    .frame(height: 112)
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color.black.opacity(0.78))
                            .shadow(color: softLilac.opacity(0.30), radius: 24, x: 0, y: 12)
                            .shadow(color: primaryPurple.opacity(0.34), radius: 28, x: 0, y: 20)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [moonWhite.opacity(0.24), softLilac.opacity(0.24), moonGray.opacity(0.08)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            }
        }
    }

    private var targetModuleCard: some View {
        dashboardPanel {
            VStack(spacing: 14) {
                moduleHeader(
                    title: strings.targetTitle,
                    subtitle: strings.targetSubtitle,
                    icon: "scope",
                    accent: primaryPurple,
                    isOn: $targetEnabled
                )

                if targetEnabled {
                    dividerLine

                    VStack(alignment: .leading, spacing: 12) {
                        DatePicker(
                            strings.targetTime,
                            selection: $pickedDate,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .datePickerStyle(.compact)
                        .tint(primaryPurple)
                        .foregroundStyle(moonWhite)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: controlCornerRadius, style: .continuous)
                                .fill(Color.black.opacity(0.20))
                                .overlay(
                                    RoundedRectangle(cornerRadius: controlCornerRadius, style: .continuous)
                                        .stroke(moonWhite.opacity(0.10), lineWidth: 1)
                                )
                        )
                        .onChange(of: pickedDate) { newValue in
                            targetTimestamp = newValue.timeIntervalSince1970
                        }

                        HStack(alignment: .center, spacing: 12) {
                            Text(strings.hapticTitle)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(moonWhite.opacity(0.86))

                            Button {
                                withAnimation(.spring(response: 0.22, dampingFraction: 0.85)) {
                                    showHapticTip.toggle()
                                }
                            } label: {
                                Image(systemName: showHapticTip ? "info.circle.fill" : "info.circle")
                                    .font(.system(size: 15, weight: .regular))
                                    .foregroundStyle(moonWhite.opacity(showHapticTip ? 0.72 : 0.45))
                            }
                            .buttonStyle(.plain)

                            Spacer()

                            Toggle("", isOn: $hapticEnabled)
                                .labelsHidden()
                                .tint(primaryPurple)
                        }
                        .padding(12)
                        .background(controlBackground)
                        .overlay(alignment: .topLeading) {
                            if showHapticTip {
                                Text(strings.hapticSubtitle)
                                    .font(.caption)
                                    .foregroundStyle(moonWhite.opacity(0.88))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .frame(maxWidth: 260, alignment: .leading)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(Color(red: 0.20, green: 0.16, blue: 0.30).opacity(0.97))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                    .stroke(moonWhite.opacity(0.22), lineWidth: 1)
                                            )
                                            .shadow(color: .black.opacity(0.50), radius: 14, x: 0, y: 6)
                                    )
                                    .offset(x: 12, y: 54)
                                    .zIndex(10)
                                    .transition(.opacity.combined(with: .scale(scale: 0.95, anchor: .topLeading)))
                            }
                        }
                    }
                }
            }
            .disabled(manager.isRunning)
            .opacity(manager.isRunning ? 0.50 : 1.0)
        }
    }

    private var intervalModuleCard: some View {
        dashboardPanel {
            VStack(spacing: 14) {
                moduleHeader(
                    title: strings.intervalTitle,
                    subtitle: strings.intervalSubtitle,
                    icon: "metronome",
                    accent: primaryPurple,
                    isOn: $intervalEnabled
                )

                if intervalEnabled && !manager.isRunning {
                    dividerLine

                    LazyVGrid(
                        columns: [
                            GridItem(.flexible(), spacing: 10),
                            GridItem(.flexible(), spacing: 10)
                        ],
                        spacing: 10
                    ) {
                        ForEach(intervalChoices) { value in
                            intervalChoiceButton(value)
                        }
                    }
                }
            }
            .disabled(manager.isRunning)
            .opacity(manager.isRunning ? 0.50 : 1.0)
        }
    }

    private var actionBar: some View {
        VStack(spacing: 10) {
            if manager.isRunning {
                HStack(spacing: 10) {
                    actionButton(title: strings.stop, icon: "stop.fill", color: Color(red: 0.74, green: 0.42, blue: 0.62)) {
                        stopSession()
                    }

                    actionButton(
                        title: pipEngine.isPiPActive ? strings.pipOpen : strings.enterPip,
                        icon: "pip.enter",
                        color: primaryPurple
                    ) {
                        pipEngine.start()
                    }
                    .disabled(pipEngine.isPiPActive || !pipEngine.isPiPSupported)
                    .opacity(pipEngine.isPiPActive || !pipEngine.isPiPSupported ? 0.45 : 1)
                }
            } else {
                actionButton(
                    title: canStart ? strings.startFloating : strings.chooseOne,
                    icon: "play.fill",
                    color: canStart ? primaryPurple : moonGray
                ) {
                    startSession()
                }
                .disabled(!canStart)
                .opacity(canStart ? 1 : 0.55)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color(red: 0.06, green: 0.045, blue: 0.10).opacity(0.88))
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(moonWhite.opacity(0.16), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.38), radius: 24, x: 0, y: 14)
                .shadow(color: primaryPurple.opacity(0.22), radius: 20, x: 0, y: 10)
        )
        .padding(.horizontal, 18)
        .padding(.bottom, 8)
    }

    private var statusPill: some View {
        Text(manager.isRunning ? strings.running : strings.standby)
            .font(.caption.weight(.bold))
            .foregroundStyle(manager.isRunning ? .black.opacity(0.82) : moonWhite.opacity(0.78))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                Capsule()
                    .fill(manager.isRunning ? moonWhite : moonWhite.opacity(0.12))
                    .overlay(
                        Capsule()
                            .stroke(moonWhite.opacity(manager.isRunning ? 0.30 : 0.12), lineWidth: 1)
                    )
            )
    }

    private var dividerLine: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [.clear, moonWhite.opacity(0.14), .clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .frame(height: 1)
    }

    private func heroPanel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                moonWhite.opacity(0.17),
                                softLilac.opacity(0.10),
                                Color.black.opacity(0.22)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        moonWhite.opacity(0.26),
                                        softLilac.opacity(0.24),
                                        primaryPurple.opacity(0.16)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
            .shadow(color: softLilac.opacity(0.18), radius: 28, x: 0, y: 18)
            .shadow(color: Color.black.opacity(0.34), radius: 26, x: 0, y: 22)
    }

    private func dashboardPanel<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                panelFill,
                                Color(red: 0.10, green: 0.07, blue: 0.16).opacity(0.72),
                                Color.black.opacity(0.16)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [moonWhite.opacity(0.22), panelStroke, moonWhite.opacity(0.05)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
            .shadow(color: Color.black.opacity(0.32), radius: 18, x: 0, y: 14)
    }

    private var controlBackground: some View {
        RoundedRectangle(cornerRadius: controlCornerRadius, style: .continuous)
            .fill(Color.black.opacity(0.18))
            .overlay(
                RoundedRectangle(cornerRadius: controlCornerRadius, style: .continuous)
                    .stroke(moonWhite.opacity(0.09), lineWidth: 1)
            )
    }


    private func moduleHeader(title: String,
                              subtitle: String,
                              icon: String,
                              accent: Color,
                              isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(accent)
                .frame(width: 44, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(accent.opacity(0.15))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(accent.opacity(0.22), lineWidth: 1)
                        )
                )

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(moonWhite)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(moonWhite.opacity(0.54))
                    .lineLimit(1)
                .minimumScaleFactor(0.75)
            }

            Spacer()

            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(accent)
        }
    }

    private func settingToggleRow(title: String,
                                  subtitle: String?,
                                  isOn: Binding<Bool>,
                                  accent: Color) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: subtitle == nil ? 0 : 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(moonWhite.opacity(0.86))

                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(moonWhite.opacity(0.52))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer()

            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(accent)
        }
        .padding(12)
        .background(controlBackground)
    }

    private func intervalChoiceButton(_ value: RhythmPreset) -> some View {
        let selected = abs(intervalSeconds - value.seconds) < 0.001
        return Button {
            intervalSeconds = value.seconds
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 8) {
                    Text("\(strings.intervalChoice(value.seconds)) ・ \(strings.bpmLabel(value.bpm))")
                        .font(.headline.weight(.bold))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(moonWhite)
                    }
                }

                Text(value.scenario(for: appLanguage))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(selected ? moonWhite.opacity(0.84) : moonWhite.opacity(0.68))
                    .lineLimit(2)

                VStack(alignment: .leading, spacing: 4) {
                    Text(value.note(for: appLanguage))
                        .font(.caption2)
                        .foregroundStyle(selected ? moonWhite.opacity(0.62) : moonWhite.opacity(0.44))
                        .lineLimit(2)
                }
            }
            .foregroundStyle(selected ? moonWhite : moonWhite.opacity(0.82))
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 124, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: controlCornerRadius, style: .continuous)
                    .fill(
                        selected
                        ? LinearGradient(colors: [primaryPurple, softLilac.opacity(0.82)],
                                         startPoint: .topLeading,
                                         endPoint: .bottomTrailing)
                        : LinearGradient(colors: [moonWhite.opacity(0.10), moonWhite.opacity(0.05)],
                                         startPoint: .topLeading,
                                         endPoint: .bottomTrailing)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: controlCornerRadius, style: .continuous)
                            .stroke(selected ? moonWhite.opacity(0.24) : moonWhite.opacity(0.08), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private func normalizeTargetDate() {
        let cal = Calendar.current
        guard cal.startOfDay(for: pickedDate) < cal.startOfDay(for: Date()) else { return }
        let comps = cal.dateComponents([.hour, .minute], from: pickedDate)
        if let todayAtSameTime = cal.date(
            bySettingHour: comps.hour ?? 0,
            minute: comps.minute ?? 0,
            second: 0,
            of: Date()
        ) {
            pickedDate = todayAtSameTime
            targetTimestamp = todayAtSameTime.timeIntervalSince1970
        }
    }

    private func normalizeIntervalSelection() {
        let hasSelection = RhythmPreset.presets.contains { abs($0.seconds - intervalSeconds) < 0.001 }
        if !hasSelection {
            intervalSeconds = 5.0
        }
    }

    private func actionButton(title: String,
                              icon: String,
                              color: Color,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.headline.weight(.bold))
                .foregroundStyle(moonWhite)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(
                            LinearGradient(colors: [color, color.opacity(0.70), primaryPurple.opacity(0.42)],
                                           startPoint: .topLeading,
                                           endPoint: .bottomTrailing)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(moonWhite.opacity(0.18), lineWidth: 1)
                        )
                        .shadow(color: color.opacity(0.34), radius: 18, x: 0, y: 8)
                )
        }
        .buttonStyle(.plain)
    }

    private var visibleModulesDescription: String {
        strings.visibleModulesDescription(target: targetEnabled, interval: intervalEnabled)
    }

    private var visibleModulesShortDescription: String {
        strings.visibleModulesShortDescription(target: targetEnabled, interval: intervalEnabled)
    }

    private func startSession() {
        guard canStart else { return }
        targetTimestamp = pickedDate.timeIntervalSince1970

        let target: Date? = targetEnabled
            ? Date(timeIntervalSince1970: targetTimestamp)
            : nil
        manager.start(
            showTarget: targetEnabled,
            targetDate: target,
            showInterval: intervalEnabled,
            intervalSeconds: intervalSeconds,
            hapticEnabled: hapticEnabled,
            prepHapticEnabled: prepHapticEnabled,
            beatSoundEnabled: beatSoundEnabled
        )
        pipEngine.appLanguage = appLanguage
        pipEngine.start()
    }

    private func stopSession() {
        pipEngine.stop()
        manager.stop()
    }
}

// MARK: - 設定頁
struct SettingsSheetView: View {
    @Binding var appLanguageRaw: String
    @Binding var beatSoundEnabled: Bool
    @Binding var prepHapticEnabled: Bool
    var onDismiss: () -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var guideExpanded: Bool = false
    @State private var controlsExpanded: Bool = false
    @State private var aboutExpanded: Bool = false

    private let introPurple = Color(red: 0.63, green: 0.35, blue: 1.0)
    private let introLilac  = Color(red: 0.76, green: 0.66, blue: 1.0)
    private let introMoon   = Color(red: 0.91, green: 0.89, blue: 0.95)
    private let introInk    = Color(red: 0.015, green: 0.014, blue: 0.028)
    private var language: AppLanguage { AppLanguage(rawValue: appLanguageRaw) ?? .zhTW }
    private var strings: AppStrings { AppStrings(language) }

    var body: some View {
        NavigationStack {
            ZStack {
                introBackground.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(strings.settingsSubtitle)
                            .font(.subheadline)
                            .foregroundStyle(introMoon.opacity(0.62))
                            .padding(.horizontal, 4)

                        // 1. 語言
                        introSection {
                            sectionTag(strings.languageTitle)
                            Label(strings.languageTitle, systemImage: "globe.asia.australia.fill")
                                .font(.headline)
                            Text(strings.languageSubtitle)
                                .font(.subheadline)
                                .foregroundStyle(introMoon.opacity(0.66))
                            Picker(strings.languageTitle, selection: $appLanguageRaw) {
                                ForEach(AppLanguage.allCases) { lang in
                                    Text(lang.displayName).tag(lang.rawValue)
                                }
                            }
                            .pickerStyle(.segmented)
                            .tint(introPurple)
                        }

                        // 2. 回饋設定
                        introSection {
                            sectionTag(strings.settingsGeneralGroup)
                            settingsToggleRow(title: strings.beatSoundTitle,
                                             subtitle: strings.beatSoundSubtitle,
                                             isOn: $beatSoundEnabled)
                            settingsToggleRow(title: strings.prepHaptic,
                                             subtitle: strings.prepHapticSettingsSubtitle,
                                             isOn: $prepHapticEnabled)
                        }

                        // 3. 操作說明（可收合）
                        collapsibleSection(tag: strings.settingsGuideGroup,
                                           isExpanded: $guideExpanded) {
                            Label(strings.helpTitle, systemImage: "questionmark.circle")
                                .font(.headline)
                            Text(strings.guideSummary)
                                .font(.subheadline)
                                .foregroundStyle(introMoon.opacity(0.66))
                                .fixedSize(horizontal: false, vertical: true)
                            VStack(alignment: .leading, spacing: 12) {
                                step("1", strings.guideStep(1))
                                step("2", strings.guideStep(2))
                                step("3", strings.guideStep(3))
                                step("4", strings.guideStep(4))
                            }
                            introDivider
                            infoBlock(title: strings.targetTitle, body: strings.targetGuideDescription)
                            infoBlock(title: strings.intervalTitle, body: strings.intervalGuideDescription)
                        }

                        // 4. 控制方式（可收合）
                        collapsibleSection(tag: strings.settingsControlsGroup,
                                           isExpanded: $controlsExpanded) {
                            infoBlock(title: strings.pauseTitle, body: strings.pauseDescription, icon: "pause.circle")
                            introDivider
                            infoBlock(title: strings.siriTitle, body: strings.siriDescription, icon: "mic.fill")
                        }

                        // 5. 關於（可收合）
                        collapsibleSection(tag: strings.aboutTitle,
                                           isExpanded: $aboutExpanded) {
                            HStack(spacing: 12) {
                                Label(strings.versionTitle, systemImage: "info.circle")
                                    .font(.headline)
                                Spacer()
                                Text(appVersionText)
                                    .font(.subheadline.monospacedDigit().weight(.semibold))
                                    .foregroundStyle(introMoon.opacity(0.72))
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle(strings.settingsTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(strings.done) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .preferredColorScheme(.dark)
        .onDisappear { onDismiss() }
    }

    private var appVersionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build   = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return "v\(version) (\(build))"
    }

    private var introBackground: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.07, green: 0.045, blue: 0.12),
                    Color(red: 0.06, green: 0.04, blue: 0.11),
                    introInk,
                    Color.black
                ],
                startPoint: .top, endPoint: .bottom
            )
            VStack(spacing: 0) {
                LinearGradient(colors: [introPurple.opacity(0.42), .clear],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 260)
                Spacer()
                LinearGradient(colors: [.clear, introLilac.opacity(0.14)],
                               startPoint: .top, endPoint: .bottom)
                    .frame(height: 280)
            }
        }
    }

    private var introDivider: some View {
        Rectangle()
            .fill(introMoon.opacity(0.10))
            .frame(height: 1)
    }

    private func introSection<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            content()
        }
        .padding(18)
        .foregroundStyle(introMoon)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(
                    colors: [introMoon.opacity(0.12), Color.black.opacity(0.18)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(introMoon.opacity(0.16), lineWidth: 1)
                )
        )
    }

    private func collapsibleSection<Content: View>(
        tag: String,
        isExpanded: Binding<Bool>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.30, dampingFraction: 0.80)) {
                    isExpanded.wrappedValue.toggle()
                }
            } label: {
                HStack {
                    sectionTag(tag)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(introMoon.opacity(0.50))
                        .rotationEffect(.degrees(isExpanded.wrappedValue ? 180 : 0))
                }
                .padding(18)
            }
            .buttonStyle(.plain)

            if isExpanded.wrappedValue {
                VStack(alignment: .leading, spacing: 14) {
                    content()
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
                .foregroundStyle(introMoon)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(
                    colors: [introMoon.opacity(0.12), Color.black.opacity(0.18)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(introMoon.opacity(0.16), lineWidth: 1)
                )
        )
        .clipped()
    }

    private func sectionTag(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(introLilac.opacity(0.92))
    }

    private func infoBlock(title: String, body: String, icon: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let icon {
                Label(title, systemImage: icon).font(.headline)
            } else {
                Text(title).font(.headline)
            }
            Text(body)
                .font(.subheadline)
                .foregroundStyle(introMoon.opacity(0.66))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func settingsToggleRow(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(introMoon)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(introMoon.opacity(0.62))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(introPurple)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.black.opacity(0.16))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(introMoon.opacity(0.10), lineWidth: 1)
                )
        )
    }

    private func step(_ number: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.callout.bold())
                .foregroundStyle(introMoon)
                .frame(width: 24, height: 24)
                .background(Circle().fill(LinearGradient(
                    colors: [introPurple, introLilac],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )))
            Text(text)
                .font(.subheadline)
                .foregroundStyle(introMoon.opacity(0.76))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
