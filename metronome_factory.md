# metronome_factory.md

# 節拍倒數 — 專案真相

最後更新：2026-08-09 (設定頁重構 + v1.2.4 ASO 三語系更新 + 送審)

這份文件是專案目前狀態的快照。Claude Code 開工前必讀。

---

## 1. 產品定位

- **內部代號**：BeatCountdown
- **顯示名稱**：節拍倒數
- **核心場景**：使用者需要在其他 App、網頁或現場操作中，同時看目標倒數與固定節奏提示
- **解決方式**：本 App 提供 PiP 懸浮計時器，浮在目前操作畫面上方，使用者邊看邊操作
- **iPad 策略**：維持 iPhone-only，讓 iPad 以 compatibility mode 執行，不做 native iPad 版

---

## 2. 技術環境

- **Xcode**：26.0.1
- **Swift**：6.2 (effective version 5.10)
- **Deployment Target**：iOS 16.0
- **裝置**：iPhone 17（使用者實機）
- **Synchronized Folder**：開啟（檔案自動加進 target）
- **Approachable Concurrency**：開啟（`-default-isolation=MainActor` + 多個 upcoming features）

---

## 3. 檔案總覽

專案根目錄：`/Users/cc.hsien/Documents/Playgrounds/倒數節拍助手/倒數節拍助手/`

```
倒數節拍助手/
├── CLAUDE.md                    ← 工作規範
├── metronome_factory.md         ← 本檔
├── DEVLOG.md                    ← 開發日誌
├── 倒數節拍助手.xcodeproj/
└── 倒數節拍助手/                  ← Synchronized Folder
    ├── BeatCountdownApp.swift   ← @main 進入點
    ├── TicketingManager.swift   ← 計時 + 暫停邏輯
    ├── PiPEngine.swift          ← PiP 自渲染
    ├── MainView.swift           ← 設定 + 預覽 + 啟動 + SettingsSheetView
    ├── AppLanguage.swift        ← App 內繁中 / 英文文案集中管理
    ├── RhythmPreset.swift       ← 節律預設資料
    ├── BeatSoundPlayer.swift    ← app 內建 click 節拍音效
    ├── PrivacyInfo.xcprivacy    ← App Store privacy manifest
    ├── StartMetronomeIntent.swift ← Siri 啟動
    └── Assets.xcassets/
        ├── AppIcon.appiconset/  ← App icon
        └── SplashScreen.imageset/ ← Launch screen image
```

---

## 4. 已完成功能

### 雙模式計時器
- ✅ 目標倒數（target time）：到 0 後切成正向計時，顏色變綠
- ✅ 節拍間隔提示（interval cue）：循環倒數（0.33 / 0.5 / 1 / 5 / 15 秒預設），到節拍點顯示節奏提示
- ✅ 兩個獨立 toggle，可獨立啟用 / 組合顯示
- ✅ 兩個都開時 PiP 上下分割，只開一個時全螢幕
- ✅ 跨週期偵測改用 `cycleIndex = Int(floor(elapsed / cycleSeconds))` 整數比對（v1.3，更穩固）
- ✅ `resume()` 以 `intervalStart` 偏移補償暫停時長，確保從凍結點續算

### 節律預設 / 音效
- ✅ 節律預設集中在 `RhythmPreset.swift`
- ✅ 0.33s / 182 BPM：超慢跑
- ✅ 0.5s / 120 BPM：健走 / 穩定步頻（不寫 CPR）
- ✅ 1.0s / 60 BPM：重訓節奏 / 秒針校對
- ✅ 5.0s / 12 BPM：網頁重新整理 / 眼睛休息
- ✅ 15s / 4 BPM：平板支撐提醒
- ✅ 節拍音效：`BeatSoundPlayer` 用 `AVAudioEngine` 產生短 click
- ✅ 高頻節拍（0.33 / 0.5）不觸發震動，只播放音效與視覺提示

### 暫停 / 繼續
- ✅ 透過 PiP 標準播放控制（點 PiP → 暫停按鈕）
- ✅ 暫停只凍結 interval，target 持續走（真實時間不能暫停）
- ✅ 恢復後從凍結值續算（不重置）
- ✅ 暫停狀態顯示「暫停」+ 灰化點點

### 震動回饋
- ✅ GO / 低頻節拍重震（heavy impact）
- ✅ 剩 1 秒預備輕震（可關閉）
- ✅ Target 到 0 觸發 success notification haptic
- ✅ 0.33s / 0.5s 高頻節拍不震動，避免系統節流與體驗過度刺激

### PiP 自渲染管線
- ✅ `SampleBufferDisplayView`（用 `layerClass` override,displayLayer 為 view backing layer)
- ✅ AVPictureInPictureController（contentSource API）
- ✅ Render loop 30fps 持續渲染（原為 CADisplayLink，5/3 黑屏修補改為 Timer；尚待 build / 實機複驗）
- ✅ ImageRenderer (SwiftUI → UIImage) → CMSampleBuffer → enqueue
- ✅ CVPixelBuffer 用 IOSurface backing（跨 process 給 PiP 必要）
- ✅ `kCMSampleAttachmentKey_DisplayImmediately` 標記
- ✅ `isReadyForMoreMediaData` 檢查避免 overflow
- ✅ canStartPictureInPictureAutomaticallyFromInline 依 session 狀態動態切換（configure 預設 false，start 設 true，stop 設回 false）
- ✅ AudioSession `.playback` + `.moviePlayback` + `.mixWithOthers` 啟用
- ✅ 無聲音訊迴圈（AVAudioEngine + 全 0 PCM buffer）— iOS sample buffer PiP 必要
- ✅ 實機驗證 PiP 可懸浮（使用者回報已成功）
- ⚠️ 曾出現 PiP 外殼啟動、聲音正常、畫面黑屏；使用者回報滑掉 App 重開後可恢復，疑似 PiP / displayLayer 狀態殘留

### 主畫面
- ✅ 紫色黑宇宙 + 月亮灰白的 dark dashboard 視覺
- ✅ 主畫面維持純設定：目標倒數 + 節拍間隔 + 回饋設定
- ✅ 預覽窗（黑底，顯示 PiP 即將出現的內容）
- ✅ 啟動鈕（執行中變停止 + 進入 PiP 兩顆並排）
- ✅ 首次啟動自動跳設定 / 說明頁（@AppStorage 記憶）
- ✅ 右上角設定齒輪可隨時叫出設定頁
- ✅ iPad compatibility mode 仍維持手機直式視覺，不拉成 iPad 寬版
- ✅ 節拍間隔模組：toggle ON 直接顯示格線選擇，OFF 只顯示 header，執行中不渲染格線（防捲動影響節拍速率）
- ✅ 執行中鎖定設定：兩張 module card 整體 disabled + dim，防止 session 狀態不同步
- ✅ H1 副標題移除，畫面更簡潔
- ✅ PiP targetCompactRow：倒數中不顯示標籤，elapsed 顯示「時間到」

### 設定 / 語言
- ✅ 設定頁整合：語言、使用說明、暫停 / Siri 說明、版本號
- ✅ App 內語言切換：繁體中文 / English / 日本語（三語）
- ✅ 主畫面、設定頁、PiP、RhythmPreset 情境文案 會跟著語言切換
- ✅ 版本號讀 `Info.plist` 的 `CFBundleShortVersionString` + `CFBundleVersion`
- ✅ PiP 到達目標時間顯示「時間到」/ `Time's up` / `時間です`
- ✅ Siri 觸發詞支援日文：「\(.applicationName) を開始」「\(.applicationName) を開く」

### Siri 啟動
- ✅ App Intents 框架（StartMetronomeIntent + BeatCountdownShortcuts）
- ✅ 觸發詞：「啟動 \(.applicationName)」、「打開 ...」、「Start ...」
- ✅ Siri 啟動 → 開 App → 自動 startSession

### App Icon / Splash
- ✅ App Icon 所有 iPhone 尺寸齊全（20/29/40/60pt，各 2x / 3x + ios-marketing 1024）
- ✅ 用 sips 從原始 1024×1024 生成，存放於 AppIcon.appiconset/
- ✅ Launch screen 使用 SplashScreen image

### App Store / Privacy Manifest
- ✅ Bundle ID 合法化為 `com.ccstudio.BeatCountdown`
- ✅ Deployment Target 調回 iOS 16.0
- ✅ `NSSiriUsageDescription` 已加入 Info.plist
- ✅ `ITSAppUsesNonExemptEncryption = false` 已加入 Info.plist
- ✅ `PrivacyInfo.xcprivacy` 宣告 UserDefaults required reason API：`NSPrivacyAccessedAPICategoryUserDefaults` + `CA92.1`
- ✅ 修正 App Store Connect `ITMS-91056`：required reason key 必須是 `NSPrivacyAccessedAPITypeReasons`

---

## 5. 待實作 / 已知 TODO

### 高優先（首版本上架前）
- [x] Deployment Target 從 iOS 26 調回 iOS 16（2026-05-04 完成）
- [x] NSSiriUsageDescription 加進 Info.plist（2026-05-04 完成）
- [x] PrivacyInfo.xcprivacy 隱私清單建立（2026-05-04 完成）
- [x] PrivacyInfo.xcprivacy 修正 `ITMS-91056` invalid manifest（2026-05-05 完成）
- [x] Bundle ID 改合法格式 `com.ccstudio.BeatCountdown`（2026-05-04 完成）
- [ ] **先 build 驗證** 2026-05-03 最後的 PiP 黑屏修補（尚未驗證）
- [x] **App Icon 修正 + Archive 成功**（2026-05-04 完成）
- [x] **v1.2.3 Archive + 上傳 + 送審**（2026-07-03 完成，build number 6）
- [x] **App Store Connect 三語系本地化**（zh-Hant / en-US / ja，含 promotionalText + whatsNew）
- [x] **提交審核**（2026-07-03 完成）

### v1.2.3 後待辦
- [ ] 審查通過後確認 AdMob app-ads.txt 驗證過（washcha.github.io）
- [ ] 補 `SKAdNetworkItems` 到 Info.plist（提升廣告歸因效果）

### 送審完成（2026-07-07）
- [x] 上傳新 archive 到 ASC
- [x] 提交審查 → v1.2.3 已上架（READY_FOR_SALE）

### v1.2.4 送審（2026-08-09）
- [x] 設定頁 UI 重構（語言/回饋分卡、操作說明/控制/關於可收合）
- [x] Haptic tip z-index bug fix
- [x] 三語系 ASO 更新（description / promo / keywords / whatsNew）
- [x] 提交審查 → v1.2.4 目前狀態：`WAITING_FOR_REVIEW`

### v1.3 後待驗證
- [ ] 實機驗證：三語切換後 PiP 文案即時更新
- [ ] 實機驗證：cycleIndex 重構後 GO 觸發與預備震時機正確
- [ ] 實機驗證：節拍折疊/展開 UI 操作流暢，intervalSeconds 值不受影響
- [ ] 實機驗證：執行中兩張卡片 dim + 無法操作，停止後恢復正常
- [ ] 實機驗證：PiP 倒數中無標籤，elapsed 後「時間到」正確出現（綠字）

### 連線問題備忘（5/2 晚曾遇到）
Xcode 跑實機時報：
```
Previous preparation error: A connection to this device could not be established.
Failed to allocate RSD device.
```
RSD = iOS 17+ Remote Service Discovery 協定。修法：拔插線、重啟 Xcode、檢查 Developer Mode、刪 DerivedData。跟 code 無關。

### 中優先
- [ ] PiP 長時間穩定性驗證：懸浮、暫停 / 恢復、切回 App 後狀態
- [ ] 節拍音效長時間驗證：高頻 0.33s / 0.5s 是否穩定、不爆音、不被系統節流
- [ ] 暫停按鈕的 UX 驗證：點 PiP 是否真的能叫出標準播放控制
- [ ] 目標倒數到 0 後的「正向計時」上限行為（無上限？1 小時後消失？）
- [ ] 多情境預設（不同活動、場次或流程可快速切換目標時間）

### 低優先 / 可拋
- [ ] iPad compatibility mode 的設定 / 說明頁不被上下裁切
- [ ] 設定頁在小尺寸 iPhone 的捲動與文案截斷檢查
- [ ] App Intents / Siri shortcut 靜態文字完整本地化

---

## 6. 已知爆炸點

### Swift 6.2 編譯器 crash on async + CMTime + ObjC bridging
**狀況**：`AVPictureInPictureSampleBufferPlaybackDelegate.pictureInPictureController(_:skipByInterval:)` 是 async 方法，加上 `nonisolated` 標記後，Swift 6.2 在生成 ObjC thunk 時 crash。

**錯誤訊息**：
```
Command EmitSwiftModule failed with a nonzero exit code
silgen emitNativeToForeignThunk SIL function "..."
```

**目前解法**：拿掉 `nonisolated`，讓它走 MainActor isolation（因為 `-default-isolation=MainActor`）。

**禁區**：不要在這個方法上加 `nonisolated`、`@objc(...)` 顯式 selector、改 async / completion handler 簽名——三個方向都試過，都炸。

### PiP 在前景啟動的限制
iOS 不允許在前景直接呼叫 `startPictureInPicture()` 強制懸浮（會 silently fail）。
正確做法：設定 `canStartPictureInPictureAutomaticallyFromInline = true`，使用者切到別的 App 時 iOS 自動懸浮。

如果這個設定被拿掉，PiP 將永遠開不起來。

### PiP 黑屏但聲音仍正常（5/3 新線索）
**症狀**：PiP 外殼可啟動，節拍音效也正常，但 PiP 內容畫面是黑色。

**使用者觀察**：有時需要把 App 滑掉重開，畫面才會恢復正常。

**目前判斷**：比較像 `AVSampleBufferDisplayLayer` / PiP controller 狀態殘留，或前一次 displayLayer failed 後沒有乾淨恢復；不是計時器或音效死掉。

**已做但尚未驗證的保守修補**：
- render loop 從 `CADisplayLink` 改成 `Timer`
- 每次 start 前呼叫 recover，若 displayLayer failed 則 `flush()`
- enqueue 後若 displayLayer failed，印出錯誤並 `flush()`
- sample buffer timestamp 改用 `CMClockGetHostTimeClock()`

**下次開工第一件事**：先 build + 實機測這個修補。若仍黑屏，下一步優先改成每次 start PiP 前重建 `AVPictureInPictureController` 和 backing layer，而不是繼續調 UI。

### Sample Buffer PiP 的 4 個隱性需求（5/2 晚才搞清楚）
這 4 個一個不少才能讓 `isPictureInPicturePossible` 變 true：

1. **CVPixelBuffer 必須 IOSurface-backed**：建立時加 `kCVPixelBufferIOSurfacePropertiesKey: [:]`,沒這個 buffer 跨不了 process,console 會狂噴 `FigSampleBufferSerialization err=-19642`
2. **layer 必須是 view 的 backing layer**：用 `class layerClass: AnyClass { AVSampleBufferDisplayLayer.self }` 模式,不要 addSublayer
3. **必須有真的音訊在跑**：純粹 setCategory + setActive 不夠,要 AVAudioEngine 跑無聲 PCM buffer 迴圈,VoIP 類 App 都這樣處理
4. **AudioSession 要加 `.mixWithOthers`**：否則跟其他音樂 App 衝突時 audio session 不會 active

少任一個 PiP 都開不起來,且錯誤訊息往往很神秘（沒明確報錯,只是 `isPictureInPicturePossible` 一直 false）。

### Synchronized Folder 行為
- 檔案放進 `倒數節拍助手/` 資料夾自動加進 target
- 不要在 Xcode 中手動 Add Files / Target Membership 操作
- 顯示的 `?` 是 git 未追蹤標記，不是 target 問題

### `enqueue` 在 iOS 18+ 的 deprecation warning
`AVSampleBufferDisplayLayer.enqueue(_:)` 在 iOS 18 已 deprecated，建議改用 `displayLayer.sampleBufferRenderer.enqueue(_:)`。
目前先忽略 warning（不影響功能）。

### PrivacyInfo.xcprivacy key 名稱容易打錯（5/5 App Store invalid binary）
**症狀**：App Store Connect processing 後 Build 2 顯示「無效的二進位檔」，Apple email 回傳：
```
ITMS-91056: Invalid privacy manifest
```

**原因**：`PrivacyInfo.xcprivacy` 內 required reason API 的 reason key 寫成 `NSPrivacyAccessedAPIReasons`，Apple schema 要的是完整 key：`NSPrivacyAccessedAPITypeReasons`。

**目前解法**：
- UserDefaults 類別保留 `NSPrivacyAccessedAPICategoryUserDefaults`
- reason code 保留 `CA92.1`
- key 使用 `NSPrivacyAccessedAPITypeReasons`
- 不追蹤時保留 `NSPrivacyTracking = false`，不需要空的 `NSPrivacyTrackingDomains`

**下次上傳前檢查**：
```
plutil -lint 倒數節拍助手/PrivacyInfo.xcprivacy
plutil -p 倒數節拍助手/PrivacyInfo.xcprivacy
```

### iPad compatibility mode 的比例不能由 App 指定（5/10）
**狀況**：iPhone-only app 在 iPad Pro 上用 compatibility mode 顯示時，系統可能給較矮的 16:9 iPhone 視窗，看起來像主畫面上下被裁切。

**判斷**：這不是 `TARGETED_DEVICE_FAMILY` 或 iPad icon 設定錯誤；iPad compatibility mode 的外層手機框比例由系統決定，App 不能指定使用哪一代 iPhone 比例。

**目前解法**：
- 維持 `TARGETED_DEVICE_FAMILY = 1`
- 不做 native iPad layout
- 主畫面底部控制列改成 `ZStack` bottom overlay，不再依賴 `safeAreaInset`
- 較矮視窗下加大頂部 padding，並保留足夠底部滾動空間

---

## 7. 自檢清單

每次大改後必跑：

### 計時邏輯
- [ ] target 啟用，倒數正常遞減
- [ ] target 到 0 後變綠 + 正向計時（abs 顯示）
- [ ] interval 啟用，0.33 / 0.5 / 1 / 5 / 15 秒皆正常循環
- [ ] 0.33 / 0.5 秒顯示 BPM + 兩顆點交替，且只有音效、不震動
- [ ] 1 / 5 / 15 秒顯示整數倒數，不顯示 0.x
- [ ] 5 秒顯示 5 顆點逐顆遞減
- [ ] 15 秒顯示 5 顆點三循環
- [ ] 低頻 interval 到節拍點顯示 GO! + 重震
- [ ] interval 剩 1 秒輕震（如果開啟，且 cycle > 1 秒）
- [ ] 兩個都開，target + interval 同時跑

### 暫停 / 繼續
- [ ] 點 PiP → 出現播放控制 → 按暫停
- [ ] 暫停後 interval 凍結顯示「暫停」
- [ ] 暫停期間 target 繼續走
- [ ] 按播放後 interval 從凍結值續算

### PiP
- [ ] 主畫面預覽窗顯示「待機」
- [ ] 啟動後預覽窗變動態
- [ ] 上滑離開 App → PiP 自動懸浮
- [ ] PiP 在其他 App / 瀏覽器上方持續顯示
- [ ] PiP 不黑屏：外殼、聲音、畫面三者都正常
- [ ] 若黑屏，測「回 App 停止再啟動」與「滑掉 App 重開」差異
- [ ] 切回 App PiP 自動關閉

### Siri
- [ ] 「啟動 節拍倒數」可被 Siri 識別
- [ ] Siri 啟動後 App 開啟並進入 PiP
- [ ] 首次需在「設定 → Siri 與搜尋」啟用

### Onboarding / Help
- [ ] 首次安裝自動跳設定 / 說明頁
- [ ] 看完按完成不再自動跳
- [ ] 右上角設定齒輪可隨時叫出設定頁
- [ ] 語言切換後主畫面、設定頁、PiP 文案同步更新（含日文）
- [ ] 設定頁版本號顯示 `v版本號 (build)`
- [ ] 節拍折疊/展開：預設折疊，展開後格線選擇正常，收合後選擇保留

### Build
- [ ] Clean Build Folder 後可成功編譯
- [ ] 不出現 EmitSwiftModule failed
- [ ] 部署到實機（iPhone 17）成功
- [ ] 2026-05-03 PiP 黑屏修補後的 build 尚需補跑
- [ ] 上傳前確認 `PrivacyInfo.xcprivacy` 通過 `plutil -lint`
- [ ] 上傳前確認 key 為 `NSPrivacyAccessedAPITypeReasons`
- [ ] App Store Connect processing 不再回傳 `ITMS-91056`

---

## 8. 重要設計決策

### 為什麼 App 主畫面只是設定 + 啟動？
使用者真正操作的地方通常在其他 App、網頁或現場流程，App 介面應該最小化干擾。把計時體驗 100% 移到 PiP，讓 App 變成單純的「設定 + 啟動」工具。

### 為什麼用 5 秒循環提示而不是「操作完按一下重置」？
使用者常在其他畫面操作，無法輕鬆切回 App 按按鈕。**自動循環**讓使用者只要把眼角餘光對準 PiP，看到 GO 或節拍提示就能行動，最少干擾。

### 為什麼暫停只影響 interval、不影響 target？
target 是真實時間倒數（例如「2026-05-15 20:00 開始」），暫停沒有意義。
interval 是循環提示，遇到臨時中斷時暫停才合理。

### 為什麼用 ImageRenderer 渲染 PiP 而不是直接餵影片？
PiP 原生只能播放真實影片。要顯示動態倒數，必須把每一幀 SwiftUI 畫面轉成 `CMSampleBuffer` 餵進 `AVSampleBufferDisplayLayer`。這是業界唯一可行做法（截圖那個「悬浮时钟」中國 App 也是這樣做）。

### 為什麼 Siri 走 App Intents 而不是 SiriKit？
- App Intents 是 iOS 16+ Apple 主推
- SiriKit 過時且需要 Intent Definition File
- App Intents 用 Swift macro 自動生成，超簡潔
