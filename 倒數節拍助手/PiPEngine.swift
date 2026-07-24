import AVKit
import SwiftUI
import Combine

// UIView whose backing layer IS the AVSampleBufferDisplayLayer (PiP 相容性需要)
final class SampleBufferDisplayView: UIView {
    override class var layerClass: AnyClass { AVSampleBufferDisplayLayer.self }
    var displayLayer: AVSampleBufferDisplayLayer { layer as! AVSampleBufferDisplayLayer }
}

@MainActor
final class PiPEngine: NSObject, ObservableObject {

    @Published var isPiPActive: Bool = false
    let isPiPSupported: Bool = AVPictureInPictureController.isPictureInPictureSupported()
    var appLanguage: AppLanguage = .zhTW

    let containerView: SampleBufferDisplayView
    var displayLayer: AVSampleBufferDisplayLayer { containerView.displayLayer }

    private var pipController: AVPictureInPictureController?
    private var renderTimer: Timer?
    private weak var manager: TicketingManager?

    // 無聲音訊迴圈 — iOS PiP for sample buffer 模式需要 audio session 真的在跑
    private var audioEngine: AVAudioEngine?
    private var audioPlayer: AVAudioPlayerNode?

    private let renderSize = CGSize(width: 480, height: 270)

    // 給 nonisolated PiP delegate 讀寫的暫停狀態鏡射
    private nonisolated let stateLock = NSLock()
    private nonisolated(unsafe) var pausedMirror: Bool = false

    override init() {
        self.containerView = SampleBufferDisplayView()
        super.init()
        containerView.backgroundColor = .black
        containerView.displayLayer.videoGravity = .resizeAspect
    }

    func configure(manager: TicketingManager) {
        self.manager = manager
        configureAudioSession()
        startSilentAudio()

        guard #available(iOS 15.0, *) else { return }
        let source = AVPictureInPictureController.ContentSource(
            sampleBufferDisplayLayer: displayLayer,
            playbackDelegate: self
        )
        pipController = AVPictureInPictureController(contentSource: source)
        pipController?.delegate = self
        pipController?.canStartPictureInPictureAutomaticallyFromInline = false
        pipController?.requiresLinearPlayback = false

        startRenderLoop()
    }

    func start() {
        guard let pip = pipController else { return }
        pip.canStartPictureInPictureAutomaticallyFromInline = true
        recoverDisplayLayerIfNeeded()
        renderFrame()
        pip.invalidatePlaybackState()
        logPiPState("before start")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            pip.startPictureInPicture()
            print("PiP: called startPictureInPicture, possible =", pip.isPictureInPicturePossible)
        }
    }

    func stop() {
        pipController?.canStartPictureInPictureAutomaticallyFromInline = false
        pipController?.stopPictureInPicture()
    }

    private func configureAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .playback, mode: .moviePlayback, options: [.mixWithOthers]
            )
            try AVAudioSession.sharedInstance().setActive(true)
        } catch { print("AudioSession error:", error) }
    }

    private func startSilentAudio() {
        let engine = AVAudioEngine()
        let player = AVAudioPlayerNode()
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)

        let frameCount: AVAudioFrameCount = 44100
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount
        // 全 0 = 靜音

        do {
            try engine.start()
            player.scheduleBuffer(buffer, at: nil, options: .loops)
            player.play()
            self.audioEngine = engine
            self.audioPlayer = player
        } catch { print("Silent audio failed:", error) }
    }

    private func startRenderLoop() {
        renderTimer?.invalidate()
        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.renderFrame()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        renderTimer = timer
    }

    private func renderFrame() {
        recoverDisplayLayerIfNeeded()
        guard displayLayer.isReadyForMoreMediaData else { return }

        let view: AnyView
        if let m = manager {
            view = AnyView(PiPContentView(
                language: appLanguage,
                showTarget: m.showTarget,
                targetRemaining: m.targetRemaining,
                showInterval: m.showInterval,
                intervalRemaining: m.intervalRemaining,
                intervalSeconds: m.intervalCycleSeconds,
                intervalBeatIndex: m.intervalBeatIndex,
                isPaused: m.isPaused,
                isRunning: m.isRunning
            ))
        } else {
            view = AnyView(PiPPlaceholderView(language: appLanguage))
        }

        let sized = view.frame(width: renderSize.width, height: renderSize.height)
        let renderer = ImageRenderer(content: sized)
        renderer.scale = 2.0
        renderer.proposedSize = .init(renderSize)
        if let img = renderer.uiImage, let buffer = img.toSampleBuffer() {
            displayLayer.enqueue(buffer)
            if displayLayer.status == .failed {
                print("PiP display layer failed after enqueue:", String(describing: displayLayer.error))
                displayLayer.flush()
            }
        }
    }

    private func recoverDisplayLayerIfNeeded() {
        if displayLayer.status == .failed {
            print("PiP display layer recovering:", String(describing: displayLayer.error))
            displayLayer.flush()
        }
    }

    private func logPiPState(_ label: String) {
        guard let pip = pipController else {
            print("PiP:", label, "controller=nil")
            return
        }

        let session = AVAudioSession.sharedInstance()
        let modes = Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String] ?? []
        print(
            "PiP:", label,
            "supported=", isPiPSupported,
            "possible=", pip.isPictureInPicturePossible,
            "active=", pip.isPictureInPictureActive,
            "suspended=", pip.isPictureInPictureSuspended,
            "autoInline=", pip.canStartPictureInPictureAutomaticallyFromInline,
            "backgroundModes=", modes,
            "session=", session.category.rawValue,
            "mode=", session.mode.rawValue,
            "engineRunning=", audioEngine?.isRunning ?? false,
            "playerPlaying=", audioPlayer?.isPlaying ?? false,
            "viewWindow=", containerView.window != nil,
            "viewBounds=", containerView.bounds,
            "layerBounds=", displayLayer.bounds,
            "layerStatus=", displayLayer.status.rawValue,
            "layerReady=", displayLayer.isReadyForMoreMediaData,
            "layerError=", String(describing: displayLayer.error)
        )
    }
}

extension PiPEngine: AVPictureInPictureControllerDelegate {
    nonisolated func pictureInPictureControllerDidStartPictureInPicture(_ c: AVPictureInPictureController) {
        Task { @MainActor [weak self] in
            self?.isPiPActive = true
            self?.renderFrame()
        }
    }
    nonisolated func pictureInPictureControllerDidStopPictureInPicture(_ c: AVPictureInPictureController) {
        Task { @MainActor [weak self] in self?.isPiPActive = false }
    }
    nonisolated func pictureInPictureController(_ c: AVPictureInPictureController,
                                                failedToStartPictureInPictureWithError error: any Error) {
        print("PiP failed:", error)
    }
}

@available(iOS 15.0, *)
extension PiPEngine: AVPictureInPictureSampleBufferPlaybackDelegate {

    nonisolated func pictureInPictureController(_ c: AVPictureInPictureController, setPlaying playing: Bool) {
        let paused = !playing
        stateLock.lock(); pausedMirror = paused; stateLock.unlock()
        Task { @MainActor [weak self] in
            if paused { self?.manager?.pause() } else { self?.manager?.resume() }
        }
    }

    nonisolated func pictureInPictureControllerTimeRangeForPlayback(_ c: AVPictureInPictureController) -> CMTimeRange {
        CMTimeRange(start: .negativeInfinity, duration: .positiveInfinity)
    }

    nonisolated func pictureInPictureControllerIsPlaybackPaused(_ c: AVPictureInPictureController) -> Bool {
        stateLock.lock(); defer { stateLock.unlock() }
        return pausedMirror
    }

    nonisolated func pictureInPictureController(_ c: AVPictureInPictureController,
                                                didTransitionToRenderSize newRenderSize: CMVideoDimensions) {}

    func pictureInPictureController(_ c: AVPictureInPictureController, skipByInterval skipInterval: CMTime) async {}
}

// MARK: - PiP 視覺內容
struct PiPContentView: View {
    let language: AppLanguage
    let showTarget: Bool
    let targetRemaining: Double
    let showInterval: Bool
    let intervalRemaining: Double
    let intervalSeconds: Double
    let intervalBeatIndex: Int
    let isPaused: Bool
    let isRunning: Bool
    private var strings: AppStrings { AppStrings(language) }

    var body: some View {
        ZStack {
            Color.black

            if !isRunning {
                Text(strings.standby)
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(.white.opacity(0.6))
            } else {
                GeometryReader { geo in
                    let hasBoth = showTarget && showInterval
                    let rowHeight = hasBoth ? (geo.size.height - 1) / 2 : geo.size.height
                    VStack(spacing: 0) {
                        if showTarget {
                            targetCompactRow
                                .frame(width: geo.size.width, height: rowHeight)
                        }
                        if showTarget && showInterval {
                            Rectangle().fill(.white.opacity(0.15))
                                .frame(width: geo.size.width, height: 1)
                        }
                        if showInterval {
                            intervalCompactRow
                                .frame(width: geo.size.width, height: rowHeight)
                        }
                    }
                }
            }
        }
    }

    private var targetCompactRow: some View {
        let elapsed = targetRemaining < 0
        let display = abs(targetRemaining)
        let titleSize: CGFloat = showInterval ? 20 : 30
        let timeSize: CGFloat = showInterval ? 50 : 84
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            if elapsed {
                Text(strings.timeUp)
                    .font(.system(size: titleSize, weight: .bold))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .fixedSize(horizontal: true, vertical: false)

                Text("-")
                    .font(.system(size: titleSize, weight: .bold))
                    .foregroundStyle(.white.opacity(0.35))
            }

            Text(formatTimeWithSubseconds(display))
                .font(.system(size: timeSize, weight: .black, design: .monospaced))
                .foregroundStyle(elapsed ? .green : .white)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .layoutPriority(1)
        }
        .padding(.horizontal, showInterval ? 16 : 24)
        .frame(maxWidth: .infinity, alignment: .center)
    }

    private var intervalCompactRow: some View {
        if usesMetronomePulse {
            return AnyView(metronomePulseRow)
        }

        return AnyView(countdownIntervalRow)
    }

    private var countdownIntervalRow: some View {
        let isGo = !isPaused && intervalRemaining < goThreshold
        let dotSize: CGFloat = showTarget ? 14 : 18
        let dotSpacing: CGFloat = showTarget ? 7 : 6
        let labelSize: CGFloat = showTarget ? 58 : 86
        let dotCount = countdownDotCount
        return HStack(alignment: .center, spacing: 14) {
            Text(intervalCompactLabel)
                .font(.system(size: labelSize, weight: .black, design: .monospaced))
                .foregroundStyle(isPaused ? .gray : (isGo ? .green : .white))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .frame(minWidth: showTarget ? 110 : 150, alignment: .trailing)

            Text("-")
                .font(.system(size: showTarget ? 28 : 40, weight: .bold))
                .foregroundStyle(.white.opacity(0.35))

            HStack(spacing: dotSpacing) {
                ForEach(0..<dotCount, id: \.self) { i in
                    Circle()
                        .fill(dotColor(index: i))
                        .frame(width: dotSize, height: dotSize)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 24)
    }

    private var metronomePulseRow: some View {
        let dotSize: CGFloat = showTarget ? 34 : 48
        let labelSize: CGFloat = showTarget ? 42 : 66
        let subLabelSize: CGFloat = showTarget ? 15 : 20
        let activeIndex = intervalBeatIndex.isMultiple(of: 2) ? 0 : 1

        return HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .trailing, spacing: 3) {
                Text(isPaused ? strings.paused : strings.bpmLabel(bpmValue))
                    .font(.system(size: labelSize, weight: .black, design: .rounded))
                    .foregroundStyle(isPaused ? .gray : .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.58)
                    .monospacedDigit()

                if !isPaused {
                    Text(strings.intervalChoice(intervalSeconds))
                        .font(.system(size: subLabelSize, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.52))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(minWidth: showTarget ? 150 : 210, alignment: .trailing)

            Text("-")
                .font(.system(size: showTarget ? 28 : 40, weight: .bold))
                .foregroundStyle(.white.opacity(0.35))

            HStack(spacing: showTarget ? 18 : 26) {
                ForEach(0..<2, id: \.self) { i in
                    Circle()
                        .fill(metronomeDotColor(index: i, activeIndex: activeIndex))
                        .overlay(
                            Circle()
                                .stroke(.white.opacity(i == activeIndex && !isPaused ? 0.35 : 0.08), lineWidth: 2)
                        )
                        .frame(width: dotSize, height: dotSize)
                        .shadow(
                            color: i == activeIndex && !isPaused
                                ? Color(red: 0.76, green: 0.66, blue: 1.0).opacity(0.7)
                                : .clear,
                            radius: 10,
                            x: 0,
                            y: 0
                        )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 24)
    }

    private var intervalCompactLabel: String {
        if isPaused { return strings.paused }
        if intervalRemaining < goThreshold { return "GO!" }
        return "\(remainingWholeSeconds)"
    }

    private var goThreshold: Double {
        min(0.22, max(0.08, intervalSeconds * 0.16))
    }

    private var usesMetronomePulse: Bool {
        intervalSeconds < 1.0
    }

    private var bpmValue: Int {
        Int((60 / max(0.1, intervalSeconds)).rounded())
    }

    private var remainingWholeSeconds: Int {
        max(1, Int(ceil(intervalRemaining)))
    }

    private var countdownDotCount: Int {
        isFifteenSecondCycle ? 5 : max(1, Int(intervalSeconds.rounded()))
    }

    private var countdownActiveDotCount: Int {
        if isFifteenSecondCycle {
            return ((remainingWholeSeconds - 1) % 5) + 1
        }

        return min(countdownDotCount, remainingWholeSeconds)
    }

    private var isFifteenSecondCycle: Bool {
        abs(intervalSeconds - 15.0) < 0.01
    }

    private func dotColor(index: Int) -> Color {
        if isPaused { return .gray.opacity(0.3) }
        return index < countdownActiveDotCount
            ? Color(red: 0.76, green: 0.66, blue: 1.0)
            : .gray.opacity(0.3)
    }

    private func metronomeDotColor(index: Int, activeIndex: Int) -> Color {
        if isPaused { return .gray.opacity(0.28) }
        if index == activeIndex {
            return Color(red: 0.76, green: 0.66, blue: 1.0)
        }
        return Color(red: 0.86, green: 0.86, blue: 0.92).opacity(0.22)
    }

    private func formatTimeWithSubseconds(_ seconds: Double) -> String {
        let totalTenths = max(0, Int((seconds * 10).rounded(.down)))
        let totalSeconds = totalTenths / 10
        let h = totalSeconds / 3600
        let m = (totalSeconds % 3600) / 60
        let s = totalSeconds % 60
        let tenth = totalTenths % 10
        return h > 0
            ? String(format: "%02d:%02d:%02d:%01d", h, m, s, tenth)
            : String(format: "%02d:%02d:%01d", m, s, tenth)
    }
}

// MARK: - 待機/啟動前的佔位畫面
struct PiPPlaceholderView: View {
    let language: AppLanguage
    private var strings: AppStrings { AppStrings(language) }

    var body: some View {
        ZStack {
            Color.black
            VStack(spacing: 6) {
                Text(strings.appTitle)
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(.white.opacity(0.7))
                Text(strings.tapStart)
                    .font(.system(size: 16))
                    .foregroundStyle(.white.opacity(0.4))
            }
        }
    }
}

// MARK: - SwiftUI 容器,顯示 PiPEngine 的 containerView (其 backing layer 即 displayLayer)
struct PiPHostView: UIViewRepresentable {
    let view: SampleBufferDisplayView
    func makeUIView(context: Context) -> SampleBufferDisplayView { view }
    func updateUIView(_ uiView: SampleBufferDisplayView, context: Context) {}
}

// MARK: - UIImage → CMSampleBuffer
extension UIImage {
    func toSampleBuffer() -> CMSampleBuffer? {
        guard let cg = self.cgImage else { return nil }
        let w = cg.width, h = cg.height

        var pb: CVPixelBuffer?
        let attrs: [CFString: Any] = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true,
            kCVPixelBufferIOSurfacePropertiesKey: [:] as CFDictionary  // PiP 跨 process 必須
        ]
        CVPixelBufferCreate(kCFAllocatorDefault, w, h, kCVPixelFormatType_32BGRA,
                            attrs as CFDictionary, &pb)
        guard let buffer = pb else { return nil }

        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }

        guard let ctx = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: w, height: h, bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue
                      | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))

        var fmt: CMFormatDescription?
        CMVideoFormatDescriptionCreateForImageBuffer(allocator: kCFAllocatorDefault,
                                                     imageBuffer: buffer,
                                                     formatDescriptionOut: &fmt)
        guard let format = fmt else { return nil }

        var timing = CMSampleTimingInfo(
            duration: CMTime(value: 1, timescale: 30),
            presentationTimeStamp: CMClockGetTime(CMClockGetHostTimeClock()),
            decodeTimeStamp: .invalid
        )
        var sb: CMSampleBuffer?
        CMSampleBufferCreateReadyWithImageBuffer(allocator: kCFAllocatorDefault,
                                                 imageBuffer: buffer,
                                                 formatDescription: format,
                                                 sampleTiming: &timing,
                                                 sampleBufferOut: &sb)
        // 標記為立即顯示
        if let sb,
           let attArr = CMSampleBufferGetSampleAttachmentsArray(sb, createIfNecessary: true),
           CFArrayGetCount(attArr) > 0 {
            let dict = unsafeBitCast(CFArrayGetValueAtIndex(attArr, 0), to: CFMutableDictionary.self)
            CFDictionarySetValue(
                dict,
                Unmanaged.passUnretained(kCMSampleAttachmentKey_DisplayImmediately).toOpaque(),
                Unmanaged.passUnretained(kCFBooleanTrue).toOpaque()
            )
        }
        return sb
    }
}
