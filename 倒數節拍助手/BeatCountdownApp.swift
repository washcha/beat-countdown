import GoogleMobileAds
import SwiftUI

@main
struct BeatCountdownApp: App {
    init() {
        DispatchQueue.main.async {
            MobileAds.shared.start()
        }
    }

    var body: some Scene {
        WindowGroup {
            MainView()
        }
    }
}

extension Notification.Name {
    static let siriStartMetronome = Notification.Name("siriStartMetronome")
}
