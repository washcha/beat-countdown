import SwiftUI
import UIKit
import Combine

@MainActor
final class TicketingManager: ObservableObject {

    @Published var targetRemaining: Double = 0      // 負數表示已到目標時間後的正向計時
    @Published var intervalRemaining: Double = 0
    @Published var intervalCycleSeconds: Double = 5.0
    @Published var intervalBeatIndex: Int = 0

    @Published var showTarget: Bool = true
    @Published var showInterval: Bool = true

    @Published var isRunning: Bool = false
    @Published var isPaused: Bool = false

    var hapticEnabled: Bool = true
    var prepHapticEnabled: Bool = true
    var beatSoundEnabled: Bool = true

    private var displayTimer: Timer?
    private var targetDate: Date?
    private var intervalStart: Date?
    private var pauseStart: Date?

    private var lastIntervalRemaining: Double = .infinity
    private var lastIntervalCycleIndex: Int = 0
    private var targetReached: Bool = false

    private let lightHaptic = UIImpactFeedbackGenerator(style: .light)
    private let heavyHaptic = UIImpactFeedbackGenerator(style: .heavy)
    private let targetHaptic = UINotificationFeedbackGenerator()
    private let beatSoundPlayer = BeatSoundPlayer()

    func start(showTarget: Bool, targetDate: Date?,
               showInterval: Bool, intervalSeconds: Double,
               hapticEnabled: Bool, prepHapticEnabled: Bool,
               beatSoundEnabled: Bool) {
        stop()
        self.showTarget = showTarget
        self.showInterval = showInterval
        self.targetDate = showTarget ? targetDate : nil
        self.intervalCycleSeconds = max(0.1, intervalSeconds)
        self.hapticEnabled = hapticEnabled
        self.prepHapticEnabled = prepHapticEnabled
        self.beatSoundEnabled = beatSoundEnabled

        intervalStart = Date()
        lastIntervalRemaining = intervalCycleSeconds
        lastIntervalCycleIndex = 0
        intervalBeatIndex = 0
        intervalRemaining = intervalCycleSeconds

        if let target = targetDate {
            targetRemaining = target.timeIntervalSinceNow
            targetReached = targetRemaining <= 0
        } else {
            targetRemaining = 0
            targetReached = false
        }

        if hapticEnabled {
            lightHaptic.prepare()
            heavyHaptic.prepare()
            targetHaptic.prepare()
        }

        isRunning = true
        isPaused = false
        startDisplayTimer()

        if showInterval {
            playBeatSound()
        }
    }

    func stop() {
        displayTimer?.invalidate(); displayTimer = nil
        intervalStart = nil
        pauseStart = nil
        isRunning = false
        isPaused = false
    }

    func pause() {
        guard isRunning, !isPaused else { return }
        isPaused = true
        pauseStart = Date()
    }

    func resume() {
        guard isRunning, isPaused else { return }
        isPaused = false
        if let start = pauseStart, let intStart = intervalStart {
            let pauseDuration = Date().timeIntervalSince(start)
            intervalStart = intStart.addingTimeInterval(pauseDuration)
        }
        pauseStart = nil
    }

    private func startDisplayTimer() {
        displayTimer = Timer.scheduledTimer(withTimeInterval: 0.02, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in self?.tick() }
        }
    }

    private func tick() {
        guard isRunning else { return }

        // 目標倒數（即使暫停也持續走，因為是真實時間）
        if showTarget, let target = targetDate {
            let remaining = target.timeIntervalSinceNow
            if targetRemaining > 0, remaining <= 0, !targetReached {
                targetReached = true
                if hapticEnabled {
                    targetHaptic.notificationOccurred(.success)
                }
            }
            targetRemaining = remaining
        }

        // 節拍間隔循環（暫停時不動）
        if showInterval, !isPaused, let start = intervalStart {
            let elapsed = Date().timeIntervalSince(start)
            let cycleSeconds = intervalCycleSeconds
            let cycleIndex = Int(floor(elapsed / cycleSeconds))
            let cyclePos = elapsed - (Double(cycleIndex) * cycleSeconds)
            let newRemaining = max(0, cycleSeconds - cyclePos)

            if cycleIndex > lastIntervalCycleIndex {
                triggerIntervalBeat(cyclesAdvanced: cycleIndex - lastIntervalCycleIndex)
            }
            // 跨越 1.0 往下 → 預備輕震
            else if cycleSeconds > 1.0,
                    hapticEnabled, prepHapticEnabled,
                    lastIntervalRemaining > 1.0, newRemaining <= 1.0 {
                lightHaptic.impactOccurred()
            }

            lastIntervalCycleIndex = cycleIndex
            lastIntervalRemaining = newRemaining
            intervalRemaining = newRemaining
        }
    }

    private func triggerIntervalBeat(cyclesAdvanced: Int) {
        intervalBeatIndex += max(1, cyclesAdvanced)
        playBeatSound()

        if hapticEnabled, intervalCycleSeconds >= 1.0 {
            heavyHaptic.impactOccurred()
        }
    }

    private func playBeatSound() {
        if beatSoundEnabled {
            beatSoundPlayer.play()
        }
    }
}
