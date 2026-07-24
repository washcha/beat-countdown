import Foundation
import AVFoundation

@MainActor
final class BeatSoundPlayer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var clickBuffer: AVAudioPCMBuffer?
    private var isPrepared = false

    func play() {
        prepareIfNeeded()

        guard let clickBuffer else { return }
        if !engine.isRunning {
            do {
                try engine.start()
            } catch {
                print("Beat sound engine restart failed:", error)
                return
            }
        }

        if !player.isPlaying {
            player.play()
        }

        player.scheduleBuffer(clickBuffer, at: nil, options: [], completionHandler: nil)
    }

    private func prepareIfNeeded() {
        guard !isPrepared else { return }

        do {
            try AVAudioSession.sharedInstance().setCategory(
                .playback,
                mode: .moviePlayback,
                options: [.mixWithOthers]
            )
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Beat sound audio session failed:", error)
        }

        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        player.volume = 0.9
        clickBuffer = makeClickBuffer(format: format)
        isPrepared = true

        do {
            try engine.start()
            player.play()
        } catch {
            print("Beat sound engine failed:", error)
        }
    }

    private func makeClickBuffer(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let sampleRate = format.sampleRate
        let duration = 0.035
        let frames = AVAudioFrameCount(sampleRate * duration)

        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let samples = buffer.floatChannelData?[0] else {
            return nil
        }

        buffer.frameLength = frames

        for frame in 0..<Int(frames) {
            let time = Double(frame) / sampleRate
            let envelope = exp(-time * 95)
            let tone = sin(2 * Double.pi * 1800 * time)
            samples[frame] = Float(tone * envelope * 0.75)
        }

        return buffer
    }
}
