import Foundation

struct RhythmPreset: Identifiable, Equatable {
    let seconds: Double
    let bpm: Int
    let zhScenario: String
    let enScenario: String
    let jaScenario: String
    let zhNote: String
    let enNote: String
    let jaNote: String

    var id: Double { seconds }
    var isHighFrequency: Bool { seconds < 1.0 }

    func scenario(for language: AppLanguage) -> String {
        switch language {
        case .zhTW:
            return zhScenario
        case .en:
            return enScenario
        case .ja:
            return jaScenario
        }
    }

    func note(for language: AppLanguage) -> String {
        switch language {
        case .zhTW:
            return zhNote
        case .en:
            return enNote
        case .ja:
            return jaNote
        }
    }
}

extension RhythmPreset {
    static let presets: [RhythmPreset] = [
        RhythmPreset(
            seconds: 0.33,
            bpm: 182,
            zhScenario: "超慢跑",
            enScenario: "Slow jogging",
            jaScenario: "スロージョギング",
            zhNote: "每秒約 3 步，降低膝蓋衝擊。",
            enNote: "About 3 steps per second with lower knee impact."
            ,
            jaNote: "1秒に約3歩。膝への負担を抑えやすいテンポ。"
        ),
        RhythmPreset(
            seconds: 0.5,
            bpm: 120,
            zhScenario: "健走 / 穩定步頻",
            enScenario: "Brisk walk / steady pace",
            jaScenario: "早歩き / 安定歩幅",
            zhNote: "適合一般快走、暖身或需要穩定節奏的活動。",
            enNote: "Useful for brisk walking, warmups, or steady pacing.",
            jaNote: "早歩き、ウォームアップ、安定したテンポ作りに便利です。"
        ),
        RhythmPreset(
            seconds: 1.0,
            bpm: 60,
            zhScenario: "重訓節奏 / 秒針校對",
            enScenario: "Strength rhythm / second hand",
            jaScenario: "筋トレ / 秒針",
            zhNote: "適合伏地挺身、深蹲的一秒節律。",
            enNote: "Useful for one-second push-up or squat pacing.",
            jaNote: "腕立てやスクワットを1秒テンポで行うときに向いています。"
        ),
        RhythmPreset(
            seconds: 5.0,
            bpm: 12,
            zhScenario: "網頁重新整理 / 眼睛休息",
            enScenario: "Page refresh / eye break",
            jaScenario: "ページ更新 / 目休め",
            zhNote: "原本的穩定操作節奏，也適合提醒眨眼。",
            enNote: "The classic steady operation rhythm; also a blink reminder.",
            jaNote: "一定間隔の操作や、まばたきの合図にも使いやすいです。"
        ),
        RhythmPreset(
            seconds: 15.0,
            bpm: 4,
            zhScenario: "平板支撐提醒",
            enScenario: "Plank reminder",
            jaScenario: "プランク補助",
            zhNote: "每 15 秒提醒一次，降低等待壓力。",
            enNote: "A cue every 15 seconds to make holds feel lighter.",
            jaNote: "15秒ごとの合図で、ホールド時間の負担感を減らします。"
        )
    ]
}
