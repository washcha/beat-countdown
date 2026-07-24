import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case zhTW
    case en
    case ja

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .zhTW: return "繁體中文"
        case .en: return "English"
        case .ja: return "日本語"
        }
    }
}

struct AppStrings {
    let language: AppLanguage

    init(_ language: AppLanguage) {
        self.language = language
    }

    private func localized(_ zhTW: String, _ en: String, _ ja: String) -> String {
        switch language {
        case .zhTW:
            return zhTW
        case .en:
            return en
        case .ja:
            return ja
        }
    }

    var appTitle: String { localized("節拍倒數", "Beat Countdown", "ビートカウントダウン") }
    var previewTitle: String { localized("懸浮視窗預覽", "Floating Preview", "フローティングプレビュー") }
    var targetTitle: String { localized("目標倒數", "Target Countdown", "目標カウントダウン") }
    var targetSubtitle: String { localized("可設定指定年月日時間，過點後正向計時", "Pick any date and time. Counts up after target.", "日時を指定でき、過ぎると経過計測に切り替えます") }
    var targetTime: String { localized("目標時間", "Target Time", "目標時刻") }
    var intervalTitle: String { localized("節拍間隔", "Beat Interval", "ビート間隔") }
    var intervalSubtitle: String { localized("步頻、運動與固定節奏輔助", "Optional helper for pace and workouts", "歩幅や運動のテンポ補助") }
    var intervalSeconds: String { localized("節律預設", "Rhythm Preset", "リズムプリセット") }
    var rhythmSettingsTitle: String { localized("節拍選項", "Rhythm Options", "ビート設定") }
    var intervalHelperHint: String { localized("適合健走、超慢跑、重訓與平板支撐等固定節奏活動。", "Useful for walking cadence, jogging, strength sets, and plank holds.", "ウォーキング、スロージョギング、筋トレ、プランクのテンポ補助に向いています。") }
    var currentPresetTitle: String { localized("目前節律", "Current Preset", "現在のプリセット") }
    var showMoreOptions: String { localized("展開選項", "Show Options", "オプション表示") }
    var hideMoreOptions: String { localized("收合選項", "Hide Options", "オプションを隠す") }
    var beatSoundTitle: String { localized("節拍音效", "Beat Sound", "ビート音") }
    var beatSoundSubtitle: String { localized("高頻節奏只播放音效，不提供震動。", "High-speed rhythms use sound only, no vibration.", "高速リズムは音のみで、振動は使いません。") }
    var prepHaptic: String { localized("預備震 (剩 1 秒輕震)", "Prep vibration (1 sec left)", "予備振動（残り1秒）") }
    var prepHapticSettingsSubtitle: String { localized("只影響節拍間隔，倒數剩 1 秒時提供輕震提示。", "Only affects beat interval. Adds a light cue when 1 second remains.", "ビート間隔のみ対象で、残り1秒のときに軽い振動を追加します。") }
    var hapticTitle: String { localized("震動回饋", "Haptic Feedback", "触覚フィードバック") }
    var hapticSubtitle: String { localized("節拍與目標時間提醒", "Alerts for beat and target time", "ビートと目標時刻の通知") }
    var languageTitle: String { localized("語言", "Language", "言語") }
    var languageSubtitle: String { localized("選擇 App 內顯示語言", "Choose the language used inside the app", "アプリ内で使う言語を選択します") }
    var settingsTitle: String { localized("設定", "Settings", "設定") }
    var settingsSubtitle: String { localized("快速設定、操作說明與 App 資訊", "Quick settings, guide, and app info", "クイック設定、使い方、アプリ情報") }
    var settingsGeneralGroup: String { localized("一般設定", "General", "一般設定") }
    var settingsGuideGroup: String { localized("操作說明", "Guide", "使い方") }
    var settingsControlsGroup: String { localized("控制方式", "Controls", "操作方法") }
    var aboutTitle: String { localized("關於 App", "About", "アプリ情報") }
    var versionTitle: String { localized("版本", "Version", "バージョン") }
    var stop: String { localized("停止", "Stop", "停止") }
    var pipOpen: String { localized("已開啟", "Opened", "開始済み") }
    var enterPip: String { localized("進入 PiP", "Enter PiP", "PiPを開始") }
    var startFloating: String { localized("啟動懸浮視窗", "Start Floating Window", "フローティング開始") }
    var chooseOne: String { localized("請先勾選顯示項目", "Select at least one item", "表示項目を1つ以上選択してください") }
    var running: String { localized("執行中", "Running", "実行中") }
    var standby: String { localized("待機", "Standby", "待機中") }
    var helpTitle: String { localized("使用說明", "Guide", "使い方") }
    var done: String { localized("完成", "Done", "完了") }
    var stepsTitle: String { localized("操作步驟", "Steps", "手順") }
    var pauseTitle: String { localized("暫停與繼續", "Pause & Resume", "一時停止と再開") }
    var siriTitle: String { localized("Siri 啟動", "Siri Start", "Siriで開始") }
    var timeUp: String { localized("時間到", "Time's up", "時間です") }
    var paused: String { localized("暫停", "Paused", "一時停止") }
    var tapStart: String { localized("按下啟動以開始", "Tap start to begin", "開始をタップすると起動します") }
    var guideSummary: String { localized("首頁只保留快速操作，完整說明集中在這裡。", "The dashboard keeps only the essentials. Full instructions live here.", "ホームは最小限の操作だけにして、詳しい説明はここにまとめています。") }
    var targetGuideDescription: String { localized("目標倒數可指定年月日與時間；若時間已過，會直接切成正向計時。", "Target countdown supports a full date and time. If the chosen time has passed, it switches into count-up mode right away.", "目標カウントダウンでは年月日と時刻を指定でき、すでに過ぎている場合はすぐ経過計測に切り替わります。") }
    var intervalGuideDescription: String { localized("節拍輔助是選配功能，適合步頻、運動訓練、網頁刷新與平板撐提醒。", "Beat helper is optional and works well for walking cadence, workouts, page refreshes, and plank holds.", "ビート補助は任意機能で、歩幅管理、運動、ページ更新、プランクの合図に向いています。") }

    func intervalChoice(_ value: Double) -> String {
        let text = value < 1
            ? String(format: "%.2f", value)
            : String(format: value.truncatingRemainder(dividingBy: 1) == 0 ? "%.0f" : "%.1f", value)
        switch language {
        case .en:
            return "\(text)s"
        case .zhTW, .ja:
            return "\(text) 秒"
        }
    }

    func intervalLabel(_ value: Double) -> String {
        if value < 1 {
            return String(format: "%.2f", value)
        }
        if value < 10 {
            return String(format: "%.1f", value)
        }
        return String(format: "%.0f", value)
    }

    func bpmLabel(_ value: Int) -> String {
        "\(value) BPM"
    }

    func visibleModulesDescription(target: Bool, interval: Bool) -> String {
        switch (target, interval) {
        case (true, true):
            return localized("懸浮視窗會顯示：目標倒數 + 節拍間隔", "Floating window shows: target countdown + beat interval", "フローティング表示：目標カウントダウン + ビート間隔")
        case (true, false):
            return localized("懸浮視窗只顯示：目標倒數", "Floating window shows: target countdown only", "フローティング表示：目標カウントダウンのみ")
        case (false, true):
            return localized("懸浮視窗只顯示：節拍間隔", "Floating window shows: beat interval only", "フローティング表示：ビート間隔のみ")
        case (false, false):
            return localized("請至少勾選一個顯示項目。", "Select at least one display item.", "表示項目を1つ以上選択してください。")
        }
    }

    func visibleModulesShortDescription(target: Bool, interval: Bool) -> String {
        switch (target, interval) {
        case (true, true):
            return localized("目標倒數 + 節拍間隔", "Target + Beat interval", "目標 + ビート間隔")
        case (true, false):
            return localized("只顯示目標倒數", "Target countdown only", "目標カウントダウンのみ")
        case (false, true):
            return localized("只顯示節拍間隔", "Beat interval only", "ビート間隔のみ")
        case (false, false):
            return localized("尚未選擇顯示項目", "No display item selected", "表示項目が未選択です")
        }
    }

    func guideStep(_ number: Int) -> String {
        switch number {
        case 1:
            return localized("設定目標年月日時間，或開啟節拍輔助", "Set the target date and time or turn on beat helper", "目標の日時を設定するか、ビート補助を有効にします")
        case 2:
            return localized("按下「啟動懸浮視窗」", "Tap \"Start Floating Window\"", "「フローティング開始」をタップします")
        case 3:
            return localized("上滑離開 App，切到需要搭配計時或搶票的畫面", "Leave the app and switch to your task or ticket page", "アプリを離れて、作業画面やチケットページへ切り替えます")
        default:
            return localized("懸浮視窗會持續顯示在最上層", "The floating window stays on top", "フローティング表示は前面に残ります")
        }
    }

    var pauseDescription: String {
        localized("點懸浮視窗會叫出播放控制，按暫停可凍結節拍間隔，按播放繼續。", "Tap the floating window to show playback controls. Pause freezes the beat interval; play resumes it.", "フローティング表示をタップすると再生コントロールが出ます。一時停止でビート間隔が止まり、再生で再開します。")
    }

    var siriDescription: String {
        localized("對 Siri 說「啟動 節拍倒數」可語音直接進入懸浮視窗。", "Say \"Start Beat Countdown\" to Siri to open the floating window.", "Siriに「ビートカウントダウンを開始」と話しかけるとフローティング表示を開けます。")
    }
}
