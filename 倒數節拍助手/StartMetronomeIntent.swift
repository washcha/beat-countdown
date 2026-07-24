import AppIntents
import Foundation

@available(iOS 16.0, *)
struct StartMetronomeIntent: AppIntent {
    static var title: LocalizedStringResource = "啟動節拍倒數"
    static var description = IntentDescription("立即啟動節拍倒數")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(name: .siriStartMetronome, object: nil)
        return .result()
    }
}

@available(iOS 16.0, *)
struct BeatCountdownShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartMetronomeIntent(),
            phrases: [
                "啟動 \(.applicationName)",
                "打開 \(.applicationName)",
                "Start \(.applicationName)",
                "\(.applicationName) を開始",
                "\(.applicationName) を開く"
            ],
            shortTitle: "啟動節拍倒數",
            systemImageName: "metronome.fill"
        )
    }
}
