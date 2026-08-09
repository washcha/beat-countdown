# DEVLOG.md

# 倒數節拍助手 — 開發日誌

最新工作日誌在最上方。

---

## 2026-08-09 — 設定頁重構 + ASC v1.2.4 三語系 ASO 更新 + 送審

### 實作項目

#### 1. SettingsSheetView 重構（UI 改善）
- **問題**：設定頁所有內容全部展開、語言與回饋設定擠在同一個 card，視覺凌亂
- **修法**：拆成 5 個獨立 section

| Section | 展開行為 | 內容 |
|---------|----------|------|
| 語言 | 永遠展開 | 語言 Picker |
| 一般設定 | 永遠展開 | 節拍音效 + 預備震動 toggle |
| 操作說明 | 預設收合，可展開 | 步驟 + 目標/節拍說明 |
| 控制方式 | 預設收合，可展開 | 暫停 + Siri 說明 |
| 關於 | 預設收合，可展開 | 版本號 |

- 新增 `collapsibleSection` helper：header row 點擊展開/收合，chevron 旋轉動畫
- 新增 `@State` 三個展開狀態：`guideExpanded`、`controlsExpanded`、`aboutExpanded`

#### 2. Haptic tip z-index 修正（Bug fix）
- **問題**：`targetModuleCard` 的 haptic tooltip overlay 被下方的 `intervalModuleCard` 遮住
- **修法**：`targetModuleCard` 加 `.zIndex(1)` 強制渲染在 interval card 上方

#### 3. sectionTag 視覺調整
- 移除 Capsule 背景框線
- 字級從 caption2（11pt）調整為 13pt（約 1.2x）

#### 4. ASC v1.2.4 三語系 ASO 更新（CLI）
- 透過 `asc_tools.py` PATCH 三個 locale 的 description / promotionalText / keywords / whatsNew
- 全部回傳 200 OK

| Locale | 主要變更 |
|--------|---------|
| zh-Hant | 重寫描述為結構化段落；keywords 換成短精準詞（倒數/節拍/懸浮/搶票/運動等，20 詞） |
| en-US | 重寫為大寫區塊標題英文；keywords 優化（移除 title/subtitle 重複詞，加 hiit/tabata/cadence/workout 等） |
| ja | 重寫描述保留先着/整理券語境；keywords 補抽選/発売/限定/筋トレ/プランク/ウォーキング，移除低效詞 |

- 使用者確認後自行更新最終 keywords 版本並送審

### 修改檔案

- **MainView.swift**
  - `SettingsSheetView`：完整重構
  - 新增 `collapsibleSection` helper function
  - 新增三個 `@State` 展開狀態變數
  - `sectionTag`：移除背景框，字級改 13pt
  - 主畫面 VStack：`targetModuleCard` 加 `.zIndex(1)`

### 重要決策

- `collapsibleSection` 使用 `.spring(response: 0.30, dampingFraction: 0.80)` 動畫，比 easeInOut 更有彈性感
- 操作說明/控制方式預設收合：設定頁第一眼看起來更簡潔，進階資訊需要時再展開
- ASO keywords 策略：移除 title/subtitle 已有的詞（Apple 自動索引不需重複），改放能與現有詞組合成搜尋短語的新詞

### App Store 狀態

- v1.2.4 `PREPARE_FOR_SUBMISSION` → 使用者送審（2026-08-09）
- APP_INFO_ID: `28a2340a-21c2-47da-854f-30b8de76e09a`
- VERSION_ID: `a39f26b7-d80d-4cb7-8b46-ef93f5eac2c1`

---

## 2026-07-07 — 倒數日期預設當天修正 + 廣告寬度調整（送審待完成）

### 實作項目

#### 1. 倒數日期預設為「當天」（Bug fix / UX 改善）
- **問題**：`targetTimestamp` 用 `@AppStorage` 持久化，打開 App 時會讀上次存的日期（可能是幾天前），使用者只調時間忘記改日期，導致倒數到錯誤日期
- **修法**：新增 `normalizeTargetDate()`，在 `onAppear` 讀完 `pickedDate` 後立即呼叫
- **邏輯**：若儲存日期的「日」 < 今天，保留時（時分），把日期部分補正為今天；未來日期不動
- **觸發位置**：`onAppear` → `pickedDate = Date(timeIntervalSince1970: targetTimestamp)` 之後

#### 2. 廣告寬度縮小對齊卡片內容（UI 調整）
- **問題**：`AdBannerView` 與 card 同寬，視覺上過寬
- **修法**：加 `.padding(.horizontal, 16)`，與 `dashboardPanel` 的 `.padding(16)` 對齊，視覺上跟 card 內容同寬
- `clipShape(RoundedRectangle)` 在 padding 後套，圓角不受影響

#### 3. ASC 送審準備（進行中）
- 確認 v1.2.3 目前狀態：`DEVELOPER_REJECTED`（可重新編輯送審）
- 目前掛的是舊 build（build 2），需上傳新 build（≥ 7）
- 起草三語系 whatsNew（zh-Hant / en-US / ja），包含日期修正說明
- **待辦**：使用者上傳新 archive 到 ASC 後，用 API 更新 whatsNew + 送審

### 修改檔案

- **MainView.swift**
  - `onAppear`：加 `normalizeTargetDate()` 呼叫
  - 新增 `private func normalizeTargetDate()`（L635–648）
  - `AdBannerView`：加 `.padding(.horizontal, 16)`

### 重要決策

- `normalizeTargetDate()` 比對邏輯用 `calendar.startOfDay`，只比日期部分，不比時間，避免「今天已過的時間」被誤判補正
- 廣告 padding 使用 16pt 與 `dashboardPanel` 內距對齊，統一視覺層級
- 三語 whatsNew 調整為四點一致，zh-Hant 補齊原本缺少的「修復滾動影響節拍速率」一點

### 送審三語 whatsNew 草稿（待推送）

**zh-Hant：**
```
• 感謝用戶回饋！倒數日期現在預設為「當天」，不再因忘記調日期而錯過時機
• 修復懸浮視窗（PiP）在未啟動倒數時自動觸發的問題
• 修復滾動頁面時影響節拍速率的問題
• 節拍間隔卡片介面簡化，操作更直覺
```

**en-US：**
```
• Thanks for the feedback! Countdown now defaults to today's date — no more missing events because you forgot to update the date
• Fixed PiP window auto-triggering without an active session
• Fixed scroll gesture interfering with beat rate
• Simplified interval card layout for faster setup
```

**ja：**
```
• ご意見ありがとうございます！カウントダウンの日付が当日に自動設定されるよう改善、日付の変更忘れを防止
• セッション未開始時にPiPが自動起動する不具合を修正
• スクロール操作がビートレートに影響する不具合を修正
• ビート間隔カードのレイアウトを整理、より使いやすく
```

---

## 2026-07-03 — v1.2.3 AdMob 整合 + UI 優化 + Bug fixes

### 實作項目

#### 1. PiP 自動觸發修復（Bug fix）
- 症狀：開 App 未啟動 session，切到其他 App 時 PiP 自動浮起
- 根因：`configure()` 在 `.onAppear` 就將 `canStartPictureInPictureAutomaticallyFromInline = true`，iOS 看到 audio 在跑就自動觸發
- 修法：`configure()` 預設設為 `false`，`start()` 時設 `true`，`stop()` 時設回 `false`

#### 2. UI 優化：震動回饋 tooltip
- 移除 `settingToggleRow` 的 subtitle 小字
- 改為 `i` icon 按鈕，點開用 `.overlay` 浮出 tooltip 氣泡（非 sheet）
- 使用 `spring` 動畫 + `scale + opacity` transition
- `i` icon 有 fill / 空心兩個狀態反映開關

#### 3. UI 優化：節拍間隔卡片簡化
- 移除「目前節律摘要」文字區塊
- 移除「展開選項 / 收合選項」按鈕與 `isIntervalDetailsExpanded` 整套邏輯
- 改為 toggle ON 直接顯示選擇 grid，toggle OFF 只顯示 header
- 執行中 grid 完全不渲染（修復捲動時影響節拍速率的 bug）
- 節拍 toggle accent 顏色統一為 `primaryPurple`
- 節拍間隔預設改為 **關閉**（`intervalEnabled = false`）

#### 4. Google AdMob 靜態 Banner 廣告整合
- 新增 `AdBannerView.swift`（`UIViewRepresentable` 包 `BannerView`，Google Mobile Ads SDK v11）
- `BeatCountdownApp.swift` 加 `MobileAds.shared.start()`（`DispatchQueue.main.async` 避免 SIGTERM）
- 廣告插入位置：`intervalModuleCard` 下方，ScrollView 內
- 顯示條件：`!manager.isRunning && !isFirstLaunch`（執行中不顯示，首次進入不顯示）
- `Info.plist` 加 `GADApplicationIdentifier`（正式 App ID）
- `Info.plist` 加 `NSUserTrackingUsageDescription`（避免 App Store 退件）

#### 5. app-ads.txt
- 確認 `washcha.github.io/app-ads.txt` 已存在且內容正確
- App Store Connect 行銷 URL 填入 `https://washcha.github.io`
- AdMob 驗證待 v1.2.3 上架後自動通過（目前上架版本 1.2.2 行銷 URL 為空）

#### 6. 首次進入不顯示廣告
- 新增 `@AppStorage("launchCount")` 追蹤啟動次數
- `@State isFirstLaunch`：`launchCount == 0` 時為 true，`onAppear` 後遞增
- 第一次進 App 不顯示廣告，第二次起才顯示

### 修改檔案

- **PiPEngine.swift**
  - `configure()`：`canStartPictureInPictureAutomaticallyFromInline = false`
  - `start()`：加 `canStartPictureInPictureAutomaticallyFromInline = true`
  - `stop()`：加 `canStartPictureInPictureAutomaticallyFromInline = false`

- **MainView.swift**
  - 震動回饋列：subtitle → `i` icon overlay tooltip
  - `intervalModuleCard`：移除展開邏輯，toggle ON 直顯 grid，執行中不渲染 grid
  - `intervalEnabled` 預設改 `false`
  - 新增 `launchCount`、`isFirstLaunch` 狀態
  - `onAppear` 加 launchCount 遞增邏輯
  - AdBannerView 插入 `intervalModuleCard` 下方
  - 移除 `isIntervalDetailsExpanded`、`selectedIntervalPreset`、`selectedIntervalPrimaryText` 死碼

- **BeatCountdownApp.swift**
  - 加 `import GoogleMobileAds`
  - `init()` 加 `MobileAds.shared.start()`（async）

- **AdBannerView.swift**（新建）
  - `UIViewRepresentable` 包 `BannerView`
  - 正式 Ad Unit ID：`ca-app-pub-8278861233442495/5637377586`

- **Info.plist**
  - 加 `GADApplicationIdentifier`：`ca-app-pub-8278861233442495~8546611958`
  - 加 `NSUserTrackingUsageDescription`

### 重要決策

- **廣告不影響 PiP 操作**：廣告在 ScrollView 內，action bar 在 ZStack 上層，無 z-index 衝突
- **首次不顯示廣告**：用 `launchCount` 而非 `hasSeenIntro`，語意更準確
- **app-ads.txt 放 washcha.github.io**：washcc.cc 已被 Wari Pay 使用，不適合移轉；github.io 現有檔案內容相同不需重複建立
- **AdMob SIGTERM 修法**：`MobileAds.shared.start()` 包進 `DispatchQueue.main.async` 避免 main thread 在 App init 期間被阻塞

### 已知狀況

- AdMob app-ads.txt 驗證：待 v1.2.3 上架後自動通過
- `SKAdNetworkItems` 尚未加入 Info.plist（不影響送審，但會影響廣告歸因效果）

### App Store 送審流程（2026-07-03）

#### ASC API 自動化（asc_tools.py）
- 填 `promotionalText`（三語）
- 填 `whatsNew`（三語）
- 設 `usesIdfa = true`（AdMob 需要）

#### 遇到的問題與解法
- **Upload Symbols warning**：GoogleMobileAds.framework / UserMessagingPlatform.framework 無 dSYM，屬正常 warning，不影響送審
- **Build number 倒退**：新 build 的 CFBundleVersion 為 2，但先前已上傳過 build 5；Apple 要求嚴格遞增，需改為 6 重新 Archive + 上傳
- **廣告識別碼 IDFA**：Web UI 找不到入口，改用 API PATCH `usesIdfa = true` 解決
- **App Privacy 問卷**：因 `NSUserTrackingUsageDescription` 存在，需手動填寫
  - 裝置識別碼 → 第三方廣告 → 追蹤：是 → 不與使用者身分連結
  - 廣告資料 → 第三方廣告 → 追蹤：是
- **Game Center capability**：Developer Portal 誤勾，移除後送審成功

#### 最終狀態
- v1.2.3 已提交審查（build number 6）

### 下次最建議接續做什麼

1. 審查通過後確認 AdMob app-ads.txt 驗證過
2. 補 `SKAdNetworkItems` 到 Info.plist（從 AdMob 文件下載最新清單，提升廣告歸因效果）

---

## 2026-05-24 — v1.2.2 Bug fix + App Store Connect 本地化

### 實作項目

#### 1. 節拍選項重複 note 移除（Bug fix）
- `intervalModuleCard` 展開區塊格線下方有一個獨立的 `VStack` 顯示 `selectedIntervalPreset.note`
- 每個 `intervalChoiceButton` 格子內已包含 `note`，下方重複顯示為多餘
- 直接刪除該 VStack（約 8 行）

#### 2. App Store Connect 1.2.2 本地化（asc CLI）
- `zh-Hant` What's New 填入
- `en-US` What's New 填入
- `ja` 語系新建（`asc localizations create`），填齊 description / keywords / supportUrl / whatsNew 四個必填欄位
- 日文 App 介紹為 zh-Hant 版的對應翻譯

### 修改檔案

- **MainView.swift**
  - `intervalModuleCard`：刪除展開區塊底部多餘的 `selectedIntervalPreset.note` VStack

### 重要決策

- v1.2.2 App Store Connect 已有 zh-Hant / en-US / ja 三語系齊全，可在 Archive 上傳後提交審核

### 下次最建議接續做什麼

1. Archive 完成後上傳 build 到 App Store Connect
2. 確認 processing 通過（無 ITMS 錯誤）
3. 提交審核

---

## 2026-05-17（第二輪）— 執行中鎖定設定 + UI 精簡

### 實作項目

#### 1. 執行中鎖定設定（防止 session 狀態不同步）
- `targetModuleCard` 與 `intervalModuleCard` 兩張卡片整體加 `.disabled(manager.isRunning).opacity(0.50)`
- 執行中 toggle / DatePicker / 展開按鈕 / 節拍格線全部不可點
- `startSession()` 加 `isIntervalDetailsExpanded = false`，啟動時自動收合展開區塊
- 設計決策：維持「啟動前決定，執行中不允許改」，避免 TicketingManager session 狀態不同步的風險

#### 2. 移除 H1 副標題
- `headerView` 移除 `Text(visibleModulesShortDescription)` 副標
- App 標題列現在只剩大字 App 名稱 + 右側齒輪按鈕，更簡潔

#### 3. 移除 previewPanel 下方描述文字
- 移除 PiP 預覽窗下方的 `visibleModulesShortDescription` / 警告文字
- 預覽卡片現在只有標題列（「懸浮視窗預覽」+ 狀態膠囊）+ PiP 預覽窗

#### 4. PiP targetCompactRow 精簡
- 倒數中：只顯示時間數字（白字），不再顯示靜態「目標倒數」標籤
- 時間到（elapsed）：仍顯示「時間到 - 00:00.x」（綠字），保留語意提示

### 修改檔案

- **MainView.swift**
  - `headerView`：移除副標題 Text
  - `previewPanel`：移除描述文字 Text
  - `targetModuleCard`：加 `.disabled(manager.isRunning).opacity(0.50)`
  - `intervalModuleCard`：加 `.disabled(manager.isRunning).opacity(0.50)`
  - `startSession()`：加 `isIntervalDetailsExpanded = false`

- **PiPEngine.swift**
  - `targetCompactRow`：「目標倒數」label 改為 `if elapsed { ... }` 條件顯示

### 重要決策

- **不做執行中動態套用設定**：若執行中允許修改 toggle，TicketingManager 不會自動同步，會造成 PiP 顯示與 session 邏輯不一致；最穩做法是鎖定設定，改設定需重開 session。
- **elapsed 保留「時間到」**：純時間數字在 elapsed 狀態語意不夠清晰，「時間到」標籤有意義；倒數中不需要，因為時間格式本身已可辨識。

### 下次最建議接續做什麼

1. 實機驗證：執行中兩張卡片確實無法操作，視覺 dim 合理
2. 實機驗證：PiP 倒數中無標籤，elapsed 後「時間到」正確出現
3. 若穩定，準備 Archive v1.3 上傳

---

## 2026-05-17 — v1.3 日本語支援 + Dashboard 介面改動 + 計時邏輯調整

### 實作項目

#### 1. 日本語第三語言支援
- `AppLanguage` 新增 `case ja`，整套文案系統從雙語（zhTW / en）升為三語（zhTW / en / ja）
- `AppStrings` 所有文案的 `localized(_:_:)` 改為三參數 `localized(_:_:_:)`，補齊所有日文翻譯
- `RhythmPreset` 新增 `jaScenario` / `jaNote` 兩個屬性，5 個預設全補日文
- `StartMetronomeIntent` Siri phrases 新增日文觸發詞：`"\(.applicationName) を開始"`、`"\(.applicationName) を開く"`

#### 2. Dashboard 介面改動（節拍間隔模組折疊/展開）
- `intervalModuleCard` 改為預設折疊：預設只顯示「目前節律 + 情境描述 + helper hint」
- 新增「展開選項 / 收合選項」展開按鈕，節拍格線選擇收進可展開區塊
- `intervalEnabled` 關閉時自動收合展開狀態
- 新增 `@State private var isIntervalDetailsExpanded: Bool = false`

#### 3. 計時邏輯調整（TicketingManager cycleIndex 重構）
- 跨週期偵測從「`newRemaining > lastIntervalRemaining + 0.5`」改為用 `cycleIndex = Int(floor(elapsed / cycleSeconds))` 整數比對
- 新增 `lastIntervalCycleIndex` 狀態變數
- 支援 `cyclesAdvanced`：timer 間隔不均時若一次跳多個週期，仍能補全觸發次數
- 暫停補償：`resume()` 把 `intervalStart` 往後偏移暫停時長，確保從凍結點續算
- 整體從「遞減計算」改為「從 `intervalStart` 算 elapsed 推導 cycle 位置」，更穩固

### 修改檔案

- **AppLanguage.swift**
  - `AppLanguage` 新增 `case ja`
  - `AppStrings` 所有文案補齊日文，`localized` 改為三參數

- **RhythmPreset.swift**
  - 新增 `jaScenario`、`jaNote` 屬性
  - 5 個預設補上日文情境與說明

- **StartMetronomeIntent.swift**
  - Siri phrases 新增日文觸發詞

- **MainView.swift**
  - `intervalModuleCard` 新增折疊/展開邏輯
  - 新增 `isIntervalDetailsExpanded` 狀態
  - `intervalEnabled` 關閉時自動收合

- **TicketingManager.swift**
  - 跨週期偵測改用 `cycleIndex` 整數比對
  - 新增 `lastIntervalCycleIndex`
  - `triggerIntervalBeat(cyclesAdvanced:)` 支援補全多個週期
  - `resume()` 以 `intervalStart` 偏移補償暫停時長

### 重要決策

1. **cycleIndex 比對比 delta 比對更穩**：舊的 `newRemaining > lastIntervalRemaining + 0.5` 在 timer 間隔不均時容易漏觸發或重複觸發；cycleIndex 是整數，不受浮點數累積誤差影響。
2. **折疊 UI 不影響功能邏輯**：節拍選擇只是 UI 層的折疊，`intervalSeconds` 值不受影響。
3. **日文走 App 內切換**：與繁中 / 英文一致，不走系統 Localizable.strings。Siri App Shortcuts 靜態文字另行本地化（低優先）。

### Bug fix / 注意事項

- cycleIndex 重構後，`lastIntervalRemaining` 仍保留（用於剩 1 秒預備輕震判斷），不可移除
- 高頻 0.33s / 0.5s 不觸發震動邏輯不變（`intervalCycleSeconds >= 1.0` 守衛）

### 下次最建議接續做什麼

1. 實機驗證：三語切換後 PiP 文案是否即時更新
2. 實機驗證：cycleIndex 重構後 GO 觸發與預備震時機是否正確
3. 若穩定，更新 App Store Connect 版本號至 1.3，準備 Archive

---

## 2026-05-10 — iPad compatibility mode 版面修正

### 實作項目

- 處理 iPad Pro simulator 上 iPhone 兼容模式畫面上下被截斷的問題
- 將首次啟動的設定 / 說明頁在 iPad 上改為全螢幕呈現，避免系統 sheet 卡片式裁切
- 讓主畫面 ScrollView 強制頂部對齊並撐滿可用高度，減少 iPad compatibility mode 的垂直裁切感
- 將底部啟動控制列從 `safeAreaInset` 改成 `ZStack` 底部 overlay，避免 iPad compatibility mode 外層裁掉底部控制列
- 清除 AppIcon.appiconset 中未被 Contents.json 指派的舊 iPad icon PNG，修正 `unassigned children` build error

### 修改檔案

- **MainView.swift**
  - 新增 `UIDevice` 判斷 iPad / iPhone
  - iPad 時改用 `fullScreenCover` 呈現 `SettingsSheetView`
  - iPhone 時維持原本的 `sheet`
  - 主畫面 ScrollView / content stack 改成頂部對齊與撐滿高度
  - 對較矮的相容視窗加大頂部 padding，並在底部預留控制列空間

- **Assets.xcassets/AppIcon.appiconset/**
  - 刪除未指派的 `AppIcon-76@1x.png`
  - 刪除未指派的 `AppIcon-76@2x.png`
  - 刪除未指派的 `AppIcon-83.5@2x.png`

### 重要決策

1. **不做 native iPad 版**：維持 `TARGETED_DEVICE_FAMILY = 1`，讓 iPad 走 iPhone compatibility mode。
2. **只處理裁切感，不改 UI 寬度**：保持手機直式視覺，不拉寬成 iPad layout。

### Bug fix / 注意事項

- iPad 上第一次啟動會先進入設定 / 說明頁，這一頁若用系統 sheet 容易看起來像上下被裁掉，因此改成 full-screen cover。
- iPad compatibility mode 的手機框比例由系統決定，App 不能指定要用哪一代 iPhone 比例；要從 App 內部布局去適應較矮的 16:9 視窗。
- 如果使用者仍看到上下裁切，下一步要先分辨是 `SettingsSheetView` 還是主畫面本身，再決定要不要進一步收斂高度。

### 驗證

- `xcodebuild` generic iOS build 沒有顯示 Swift 語法錯誤
- `xcrun swiftc -parse` 通過 Swift 檔案解析
- 重新 build log 不再出現 AppIcon `unassigned children`
- build 仍受 sandbox/CoreSimulator 環境限制，與本次版面修改無關

### 下次最建議接續做什麼

1. 在 iPad Pro simulator 再測一次首次啟動與齒輪設定頁
2. 確認是否還有上下被截斷
3. 若還有，再針對主畫面做更細的高度縮放

---

## 2026-05-05 — App Store Connect ITMS-91056 隱私清單修正

### 實作項目

- 排查 App Store Connect 上傳後顯示 `1.0 無效的二進位檔` 的原因
- 確認 Apple 回傳錯誤為 `ITMS-91056: Invalid privacy manifest`
- 修正 `PrivacyInfo.xcprivacy` 的 required reason API key 名稱
- 移除不必要的空 `NSPrivacyTrackingDomains`
- 確認修正後的 privacy manifest 可被 plist 工具解析，且 build 過程會 copy 進 app bundle

### 修改檔案

- **PrivacyInfo.xcprivacy**
  - `NSPrivacyAccessedAPIReasons` → `NSPrivacyAccessedAPITypeReasons`
  - 保留 `NSPrivacyAccessedAPICategoryUserDefaults` + `CA92.1`
  - 保留 `NSPrivacyTracking = false`
  - 保留空的 `NSPrivacyCollectedDataTypes`
  - 移除空的 `NSPrivacyTrackingDomains`

### 重要決策

1. **不改 App 功能邏輯**：本次 rejected binary 是 privacy manifest schema 問題，與 PiP、Siri、計時邏輯無關。
2. **下一包必須換 build number**：Build 2 已被 App Store Connect 判 invalid，下一次需上傳 `1.0 (3)` 或更高 build。

### Bug fix / 注意事項

- Apple privacy manifest 的 required reason key 必須是完整的 `NSPrivacyAccessedAPITypeReasons`，少 `Type` 會直接觸發 `ITMS-91056`。
- `NSPrivacyTrackingDomains` 只在有 tracking domains 時需要；不追蹤時保留 `NSPrivacyTracking = false` 即可。

### 驗證

- `plutil -lint 倒數節拍助手/PrivacyInfo.xcprivacy` 通過
- `plutil -p` 回讀確認 key 為 `NSPrivacyAccessedAPITypeReasons`
- build 過程 log 顯示 `PrivacyInfo.xcprivacy` 有 copy 到 app bundle
- Codex sandbox 內嘗試 generic iOS build 未完成，但失敗點是 CoreSimulator / iOS platform runtime 權限與環境問題，不是 privacy manifest

### 下次最建議接續做什麼

1. Xcode 將 build number 從 `2` 改成 `3`
2. Clean Build Folder
3. 重新 Archive 並上傳 `1.0 (3)`
4. 等 App Store Connect processing，確認不再出現 `ITMS-91056`
5. processing 通過後再提交審核

---

## 2026-05-04（第二輪）— App Icon 修正 + 改名 + Archive 上傳

### 實作項目

- 診斷並修正 App Icon 未顯示問題
- 修正 Xcode Target Info 設定
- Project / Target 改名為「節拍倒數」
- Archive 成功，已可上傳 App Store Connect

### 修改檔案

- **Assets.xcassets/AppIcon.appiconset/Contents.json**
  - 原本只有 1024×1024 universal 配置（沒有個別尺寸），Xcode 不會自動縮放導致 icon 不顯示
  - 用 `sips` 從原始 1024×1024 生成所有必要尺寸 PNG 檔案
  - 改為明確指定每個 iPhone 尺寸（20/29/40/60pt，各 2x / 3x）+ ios-marketing 1024
  - 移除 iPad icon（本 app 只支援 iPhone）

- **project.pbxproj**（手動修改）
  - `name = "倒數節拍助手"` → `name = "節拍倒數"`
  - `productName = "倒數節拍助手"` → `productName = "節拍倒數"`
  - 所有相關註釋同步更新
  - xcschememanagement.plist scheme key 同步更新

### Xcode Target Info 設定（UI 操作）

- Display Name：填入 `節拍倒數`
- App Category：`Developer Tools` → `Utilities`
- iPhone Orientation：取消 Landscape Left / Right，只保留 Portrait
- Launch Screen File：設定為 `LaunchScreen`
- Supported Intents：刪除 `Authentication`（多餘宣告有審核被退件風險）

### 重要決策

1. **App Icon 格式**：改為傳統多尺寸格式（明確每個 size），避免 universal 單圖格式因 Xcode 版本差異不自動縮放
2. **不改實體資料夾名稱**：`INFOPLIST_FILE` 路徑仍指向舊資料夾，改資料夾需要重接路徑，不值得冒險

### 結果

- ✅ Archive validation 通過（120×120 missing icon error 修正）
- ✅ Organizer 顯示名稱為「節拍倒數」

---

## 2026-05-04 — App Store 上架前置準備

### 實作項目

- 完成 App Store 上架資格檢視：評估必修、強烈建議、可後處理項目
- 新增 Info.plist 必填 key：`NSSiriUsageDescription`、`ITSAppUsesNonExemptEncryption`
- 建立 `PrivacyInfo.xcprivacy` 隱私清單，宣告 UserDefaults（CA92.1）使用
- 決定首版本策略：**iPhone only**（先上架穩定，下版本再加 iPad）
- 改 Bundle ID：`com.ccstudio.------` → `com.ccstudio.BeatCountdown`
- 改 Deployment Target：iOS 26.0 → iOS 16.0（向下相容，支援更多裝置）
- 刪除 `SettingsView.swift` 空殼（設定頁已併入 MainView.swift 的 SettingsSheetView）
- 準備 App Store Connect checklist（涵蓋 20+ 項必填欄位）
- 撰寫 App 描述文案（繁體中文 + English 雙語版本）

### 修改檔案

- **Info.plist**
  - 加 `NSSiriUsageDescription`：Siri 啟動授權說明（中英對照）
  - 加 `ITSAppUsesNonExemptEncryption = false`：聲明不使用出口受管制加密

- **PrivacyInfo.xcprivacy**（新建）
  - 宣告 `NSPrivacyAccessedAPICategoryUserDefaults` 使用
  - 設定 CA92.1 reason code（app functionality）
  - 宣告不追蹤、不收集資料

- **project.pbxproj**
  - 改 `PRODUCT_BUNDLE_IDENTIFIER` 兩處（Debug + Release）
  - 改 `IPHONEOS_DEPLOYMENT_TARGET` 兩處（26.0 → 16.0）

- **SettingsView.swift**（刪除）
  - 已棄用空殼，設定功能完全在 MainView.swift 內

### 重要決策

1. **上架策略**：先 iPhone only（降低首發風險），v1.1 版本再加 iPad orientation-only 模式
2. **Bundle ID**：用慣例 `com.ccstudio.BeatCountdown`，與前一個 app `com.ccstudio.AppleGame` 同系列格式
3. **最低版本**：iOS 16（2024 年現在 iOS 18 佈局，iOS 16+ 裝置佔比足夠；避免過度向下相容）
4. **隱私政策**：因使用 @AppStorage (UserDefaults)，必須有 PrivacyInfo.xcprivacy 宣告，否則 App Store 退件

### 待驗收

- [ ] Xcode clean build + archive（無錯誤、無警告）
- [ ] App Store Connect 建立新 app record（Bundle ID = `com.ccstudio.BeatCountdown`）
- [ ] 填妥所有必填欄位（隱私政策 URL、支持 URL、描述、截圖等）
- [ ] 上傳 build 並等 Apple processing
- [ ] 提交審核

---

## 2026-05-03 — 節律預設 + 節拍音效 + PiP 黑屏線索

### 實作項目

- 新增「節律瑞士刀」方向的節拍預設，從單純操作節奏擴展到慢跑、健走、重訓、網頁重新整理、平板支撐等情境
- 新增 `RhythmPreset.swift`，集中管理節拍秒數、BPM、情境標題與中英文備註
- 節拍預設收斂為：`0.33s / 0.5s / 1s / 5s / 15s`
- 移除 `3s` 預設
- `0.5s` 移除 CPR / 急救文案，改為「健走 / 穩定步頻」，避免承擔急救責任或造成醫療誤解
- 新增節拍音效：先用 app 內產生的短 click tone，不依賴系統提示音 ID
- `0.33s` / `0.5s` 高頻節拍不觸發震動，只保留音效與視覺提示
- PiP 高頻顯示改為 BPM + 兩顆點左右交替，更接近節拍器
- PiP `1s` 以上顯示改為整數倒數，不再顯示 `0.x`
- PiP `5s` 顯示 5 顆點，依剩餘秒數逐顆遞減
- PiP `15s` 顯示 5 顆點跑三輪，而不是塞 15 顆點
- 發現 PiP 有時會「外殼啟動、聲音正常、畫面黑屏」；使用者回報滑掉 App 重開後可恢復
- 針對黑屏先做保守修補：render loop 從 `CADisplayLink` 改為 `Timer`、每次 start 前檢查 displayLayer failed 並 flush、sample buffer timestamp 改用 host clock

### 修改檔案

- `RhythmPreset.swift`
  - 新增節律預設資料模型
  - 移除 3 秒選項
  - 0.5 秒文案改為健走 / 穩定步頻

- `BeatSoundPlayer.swift`
  - 新增 app 內建 click 音效產生器
  - 使用 `AVAudioEngine` + `AVAudioPlayerNode` 播放短促 click

- `TicketingManager.swift`
  - 支援小數秒 interval
  - 新增 `beatSoundEnabled`
  - 新增 `intervalBeatIndex` 給 PiP 兩點交替使用
  - 高頻節拍不觸發 haptic

- `MainView.swift`
  - interval 設定改用 `RhythmPreset.presets`
  - 新增節拍音效開關
  - 舊的 interval 設定若不在新預設清單中，自動回到 5 秒

- `PiPEngine.swift`
  - 高頻 PiP 改為 BPM + 兩點交替
  - 低頻 PiP 改為整數倒數 + 剩餘點點
  - 15 秒改為 5 顆點三循環
  - 黑屏修補：displayLayer failed 時 flush、start 前先 recover、render loop 改為 `Timer`

- `AppLanguage.swift`
  - 新增節拍音效、BPM、節律預設相關文案
  - interval label 支援小數秒 / 整數秒格式

### 重要決策

- 高頻 `0.33s` / `0.5s` 不使用震動，避免震動太密導致體驗差或系統節流
- CPR 不放進產品文案，避免急救責任與醫療場景誤導
- `15s` 使用 5 顆點三循環，比 15 顆點更容易一眼辨識
- 節拍音效先用程式產生的短 click，後續若要更精緻可改成 app bundle 內的 `.caf` 音效資源
- PiP 黑屏優先朝「AVSampleBufferDisplayLayer / PiP controller 狀態殘留」處理，不先大改 UI 或計時邏輯

### 驗證

- 節律預設、節拍音效、高頻兩點顯示、低頻整數倒數版本曾跑過 generic iOS build，結果成功
- 仍有既有 warning：
  - `onChange(of:perform:)` iOS 17 deprecated
  - `AVSampleBufferDisplayLayer.enqueue/status/error/isReadyForMoreMediaData` iOS 18 deprecated
- 黑屏修補後尚未完成 build 驗證：使用者要求暫停，因此未繼續跑 build
- 使用者實機回報：節拍音效可聽到
- 使用者實機回報：PiP 黑屏可能與 App 狀態殘留有關，滑掉 App 重開後畫面可恢復

### 下次最建議接續做什麼

1. 先 build 驗證今天最後的 PiP 黑屏修補是否可編譯
2. 實機固定流程測黑屏：啟動 → 上滑 → PiP 黑屏與否 → 停止再啟動 → 滑掉重開
3. 若黑屏仍存在，下一步改成每次 start PiP 前重建 `AVPictureInPictureController` / `SampleBufferDisplayView`
4. 若黑屏已解，更新 `metronome_factory.md` 的 PiP 風險狀態

---

## 2026-05-02 (深夜) — UI 風格收斂 + 語言 / 設定頁整併

### 實作項目

- 全域 UI 收斂成「紫色黑宇宙 + 月亮灰白」方向，移除明顯藍色主調
- 設定卡片圓角放大，整體更接近參考圖的柔和玻璃質感
- App icon 與 splash screen 改用使用者提供的新素材
- 新增 App 內語言設定：繁體中文 / English
- 新增 `AppLanguage.swift` 集中管理中英文文案，主畫面、設定頁、PiP 會跟著切換
- 將右上角說明入口整併為「設定」頁，內含語言、使用說明、暫停 / Siri 說明與版本號
- 移除 dashboard 上獨立語言卡片，讓主畫面回到純計時設定
- PiP 文案「已到點」改為台灣更自然的「時間到」，英文顯示 `Time's up`
- PiP 節拍點點從青藍色改為淡紫，配合全域色系

### 修改檔案

- `MainView.swift`
  - 主畫面移除語言卡片
  - 右上角改為設定齒輪
  - `IntroView` 整併為 `SettingsSheetView`
  - 設定頁新增語言切換與版本號

- `AppLanguage.swift`
  - 新增繁中 / 英文文案集中管理
  - 新增設定頁與版本號相關文案

- `PiPEngine.swift`
  - PiP 接入 `AppLanguage`
  - `已到點` 改成 `時間到`
  - 節拍點點改為淡紫色

- `Assets.xcassets`
  - 更新 App Icon
  - 新增 SplashScreen imageset

- `AGENTS.md`
- `CLAUDE.md`
- `metronome_factory.md`

### 重要決策

- 語言設定先做「App 內切換」，不走系統 Localizable.strings，速度快且符合目前單頁工具型 App
- Siri / App Shortcuts 的靜態名稱尚未做完整本地化，後續可另外補 App Intents localization
- 右上角入口統一成設定頁，避免主畫面同時有說明、語言等分散入口
- 版本號直接讀 `Info.plist` 的 `CFBundleShortVersionString` / `CFBundleVersion`，之後改 Xcode 版本號不用同步改 Swift

### 驗證

- `xcodebuild -project 倒數節拍助手.xcodeproj -scheme 倒數節拍助手 -destination generic/platform=iOS -derivedDataPath /tmp/BeatCountdownDerivedData CODE_SIGNING_ALLOWED=NO build` 成功
- 仍有既有 warning：
  - `onChange(of:perform:)` iOS 17 deprecated
  - `AVSampleBufferDisplayLayer.enqueue/status/error/isReadyForMoreMediaData` iOS 18 deprecated
  - CoreSimulatorService sandbox 相關噪音，不影響 generic iOS build

### 下次最建議接續做什麼

1. 實機長時間驗證 PiP 自動懸浮與暫停 / 恢復是否穩定
2. 檢查設定頁在 iPhone 小尺寸上的捲動與文案截斷
3. 若要上架前整理：補 App Intents 本地化、NSSiriUsageDescription、Deployment Target 調回 iOS 16

---

## 2026-05-02 (晚) — 品牌名稱與文案中性化

### 實作項目

- App 顯示名稱改為「節拍倒數」
- 主畫面、PiP、IntroView、Siri shortcut 文案改成通用倒數 / 節拍語境
- 移除使用者介面中的搶票、開賣、點擊間隔等限定場景用詞
- 同步更新專案定位文件，避免後續開工被舊定位帶回搶票語境

### 修改檔案

- `Info.plist`
- `MainView.swift`
- `PiPEngine.swift`
- `StartMetronomeIntent.swift`
- `TicketingManager.swift`
- `AGENTS.md`
- `metronome_factory.md`

---

## 2026-05-02 (晚) — PiP 救火 + IntroView 精簡 + 文件建立

接續同日上午的雙模式重構，下午 / 晚上主要解決 PiP 仍然開不起來的核心問題。

### 實作項目

#### 1. 修 `FigSampleBufferSerialization err=-19642`
**症狀**：console 狂噴 `<<<< FigSampleBufferSerialization >>>> signalled err=-19642 at <>:3171`，每幀都報。
**原因**：CMSampleBuffer 沒辦法跨 process 傳給 PiP（PiP 在獨立 process 渲染）。
**解法**：CVPixelBuffer 建立時加 `kCVPixelBufferIOSurfacePropertiesKey: [:]`，使 buffer 變成 IOSurface-backed 才能跨 process。
**結果**：err=-19642 消失，preview 正常顯示。

#### 2. 加 `kCMSampleAttachmentKey_DisplayImmediately`
給每個 sample buffer 標記「立即顯示」，避免被排隊延後。

#### 3. PiPEngine 大重構（為了真正讓 PiP 啟動）
**問題**：preview 會動，但 `isPictureInPicturePossible = false` 永遠 false，PiP 不肯啟動。

**4 個疊加修法**：

a) **`SampleBufferDisplayView` 子類**（用 `layerClass` override）
讓 `AVSampleBufferDisplayLayer` 直接成為 UIView 的 backing layer，不再用 sublayer 方式掛載。iOS PiP 對「sublayer 模式」相容性極差，這是業界常識但 Apple 文件沒寫清楚。

b) **無聲音訊迴圈（最關鍵）**
新增 `startSilentAudio()`：用 `AVAudioEngine` 跑一個全 0 的 PCM buffer 無限迴圈（44.1kHz 1ch）。
**iOS 26 sample buffer PiP 的潛規則**：audio session 必須真的有音訊在跑，不能只是配置而已。VoIP / 視訊通話 App 都這樣處理。完全靜音對使用者無感。

c) **AudioSession 加 `.mixWithOthers` option**
避免跟使用者其他音樂 / 影片 App 衝突，讓 audio session 能順利啟用。

d) **`isReadyForMoreMediaData` 檢查**
每幀渲染前先檢查 layer 準備好沒，避免狂塞 buffer 造成 layer overflow。

#### 4. `PiPContentView` 改用 `GeometryReader` 強制分割
**問題**：preview 只顯示「開賣倒數」，「點擊間隔提示」section 消失。
**原因**：原本用 `.frame(maxWidth: .infinity, maxHeight: .infinity)` 在 `ImageRenderer` 環境下分配不可靠。
**解法**：改用 `GeometryReader { geo in ... }`，強制 `geo.size.height / 2` 各占一半。
**附加改進**：interval 區的 dots 從 9pt 加大到 14pt（split 模式）/ 22pt（單獨模式），視覺更顯眼。

#### 5. IntroView 精簡（拿掉 Interpark）
從 5 段砍成 3 段：
- 操作步驟（4 步驟）
- 暫停與繼續
- Siri 啟動

移除：「這是什麼?」、「注意事項」段。所有 Interpark 字眼通通拿掉，純講操作。

#### 6. 加 App Icon
- 使用者提供 1254×1254 深底藍紫漸層 metronome PNG
- `sips` 壓成 1024×1024
- Light / Dark / Tinted 三種外觀都用同一張
- 路徑：`Assets.xcassets/AppIcon.appiconset/AppIcon.png`

#### 7. 建立專案文件三件套
參考 AppleGame 結構，建立：
- **CLAUDE.md**：工作規範（仿 AppleGame 但加第 12 章「已知技術 Gotcha」）
- **metronome_factory.md**：專案真相 / 完成清單 / TODO / 爆炸點
- **DEVLOG.md**（即本檔）：開發日誌
位置：`/Users/cc.hsien/Documents/Playgrounds/倒數節拍助手/倒數節拍助手/`（同 .xcodeproj 層）

### 修改檔案

- `PiPEngine.swift`：大重構
  - 新增 `SampleBufferDisplayView` 類
  - 新增 `containerView`（取代直接持有 displayLayer）
  - 新增 `startSilentAudio()` + AVAudioEngine 屬性
  - 修改 `configureAudioSession()` 加 `.mixWithOthers`
  - 修改 `renderFrame()` 加 `isReadyForMoreMediaData` 檢查
  - 修改 `start()` 加多重診斷 print
  - 修改 `UIImage.toSampleBuffer()` 加 IOSurface + DisplayImmediately attachment
  - 修改 `PiPContentView` 改用 GeometryReader + 加大 dots
  - 修改 `PiPHostView` 改吃 SampleBufferDisplayView

- `MainView.swift`：
  - 改 `PiPHostView(view: pipEngine.containerView)`
  - `IntroView` 從 5 段精簡為 3 段，移除所有 Interpark 字眼

- `Assets.xcassets/AppIcon.appiconset/`：新增 1024×1024 AppIcon.png + 更新 Contents.json

- 專案根目錄新增：CLAUDE.md / metronome_factory.md / DEVLOG.md

### 重要決策

- **走無聲音訊迴圈而非其他 PiP 啟動方法**：iOS 26 sample buffer PiP 沒這個就是不肯啟動，是 VoIP 類 App 的標準做法
- **`SampleBufferDisplayView` layerClass 模式**：比 sublayer 模式相容性高很多，是 Apple 官方範例的做法
- **dots 加大到 14/22pt**：使用者明確提到「看不到視覺呈現只有震動」，需要更顯眼
- **IntroView 拿掉 Interpark 字眼**：使用者要求精簡，且這 App 用途其實可泛化（任何需要間隔提示的場景）

### Bug fix / 注意事項

#### Bug fix
1. **err=-19642 sample buffer serialization** → IOSurface backing 解決
2. **PiPContentView 缺 interval section** → GeometryReader 強制分割解決
3. **IntroView 過多** → 精簡為 3 段

#### 還沒驗證 ⚠️
**最關鍵的 4 個 PiP 修法（layerClass + 無聲音訊 + mixWithOthers + ready 檢查）尚未實機驗證**。
原因：使用者要 build 時 Xcode 報 `Previous preparation error: A connection to this device could not be established. Failed to allocate RSD device.` ——這是 Xcode 跟 iPhone 17 的傳輸協定（RSD = Remote Service Discovery）連線失敗，跟 code 無關。已給使用者排查清單（拔插線、重啟 Xcode、檢查 Developer Mode 等）。

下次開工**第一件事**：等使用者連線修好後驗證 PiP 是否真的能浮起。如果還是不行，下一步可能是：
- 改 `displayLayer.frame` 處理（讓 layer 在 layout 變動時跟著走）
- 加 `displayLayer.flush()` 在某些時機點
- 檢查 audio session 是否真的 active（讀 `isOtherAudioPlaying` / `secondaryAudioShouldBeSilencedHint`）
- 試 `pipController.requiresLinearPlayback = true`

#### 注意事項
- Deployment Target 還是 iOS 26（待調回 16）
- NSSiriUsageDescription 還沒加進 Info.plist
- 黃色 warning：`enqueue` deprecated in iOS 18 + 2 個 Swift 6 self capture（暫時忽略）
- SourceKit 一直噴 macOS 環境錯誤（UIView / AVAudioSession unavailable in macOS）——這是裸檔被當 macOS lint，iOS build 時不會發生

### 下次最建議接續做什麼

1. **驗證 PiP 是否真的能懸浮**（這是核心功能，必驗，連線修好馬上跑）
2. 如果 PiP 還是不行 → 看 console print 訊息找下一步
3. 如果 PiP 終於能跑 → 慶祝 → 然後做 Deployment Target 調 16 + Info.plist 加 Siri Usage
4. 多場次切換需求（連續搶不同場時的目標時間切換）

---

## 2026-05-02 (上) — 雙模式重構 + Onboarding + App Icon

### 實作項目

#### 1. 雙模式重構（核心變更）
從「單一倒數 + 雙階段節拍器」改為「兩個獨立計時器可組合」：
- **開賣倒數**（target time）：到 0 切正向計時，顏色變綠
- **點擊間隔提示**（interval cue）：循環 N 秒，到 0 GO!
- 兩個獨立 toggle，可單獨啟用、可組合（PiP 上下分割）

新需求由使用者補充：
> 在 Interpark 搶票，點座位太快會被 anti-bot 偵測（驗證碼 / 白畫面），需要 5 秒間隔。所以需要在手機 / 平板 Safari 操作時懸浮倒數視窗。

舊版的 1.5s 慢拍 + 0.5s 快拍節拍器與此場景不符，整個拋掉重做。

#### 2. 暫停 / 恢復機制
- 暫停透過 PiP 標準播放控制（點 PiP → 出現播放按鈕 → 暫停）
- `setPlaying(false)` → `manager.pause()` → 凍結 interval 循環
- `setPlaying(true)` → `manager.resume()` → 從凍結值續算
- 暫停**只影響 interval**，target 是真實時間繼續走
- nonisolated PiP delegate 與 MainActor manager 之間用 NSLock 保護的 `pausedMirror` 鏡射狀態

#### 3. 修 PiP 開不起來
- 加上 `canStartPictureInPictureAutomaticallyFromInline = true`（缺這個 iOS 26 不會自動懸浮）
- displayLayer host view 從 1×1 改為 110pt 可見（在主畫面當作預覽窗）
- displayLink 改為持續運作（configure 後就跑，不等到 start）
- 加診斷 print：`PiP: isPictureInPicturePossible = ?`

#### 4. 加 Onboarding（IntroView）
- 首次啟動自動跳說明 sheet（用 `@AppStorage("hasSeenIntro")` 記憶）
- 主畫面右上角 `?` 按鈕可隨時再叫出
- 5 個區塊：這是什麼 / 使用流程 / 暫停與繼續 / Siri / 注意事項
- 含步驟編號清單（藍色圓圈 + 數字）

#### 5. 加 App Icon
- 使用者提供深底藍紫漸層 metronome 設計
- `sips` 從 1254×1254 壓成 1024×1024（Apple 規格）
- 放進 `Assets.xcassets/AppIcon.appiconset/AppIcon.png`
- Light / Dark / Tinted 三種外觀都用同一張

### 修改檔案

- `TicketingManager.swift`：完全重寫
  - 移除：1.5s/0.5s 雙階段節拍器、單一 startMode
  - 新增：targetRemaining + intervalRemaining 雙狀態、isPaused、pause()/resume()
  - 新增：跨 cycle 邊界偵測（newRemaining > lastIntervalRemaining + 0.5 → GO 觸發）
  - 新增：剩 1 秒預備震偵測（lastRemaining > 1.0 && newRemaining <= 1.0）

- `PiPEngine.swift`：大幅改寫
  - 新增：canStartPictureInPictureAutomaticallyFromInline = true
  - 新增：暫停 hooks（setPlaying / isPlaybackPaused 與 NSLock pausedMirror）
  - 新增：PiPContentView 完全重寫（上下分割、target / interval 各自區塊）
  - 新增：PiPPlaceholderView（待機畫面）
  - 修改：displayLink 改為持續運作

- `MainView.swift`：完全重寫為純設定頁
  - 移除：倒數大字、節拍點點、立即購買按鈕
  - 新增：兩個 mode toggle（開賣倒數 / 點擊間隔）
  - 新增：預覽窗（110pt PiPHostView）
  - 新增：IntroView + 首次啟動自動跳 + ? 按鈕
  - 新增：執行中切換按鈕為「停止 + 進入 PiP」並排

- `SettingsView.swift`：清空為空殼（內容合進 MainView）

- `StartMetronomeIntent.swift`：保留不動，沿用 .siriStartMetronome 通知模式

- `Assets.xcassets/AppIcon.appiconset/`：新增 1024×1024 AppIcon.png + 更新 Contents.json

### 重要決策

- **App 只做設定 + 啟動**：搶票時使用者注意力在 Safari，App 介面最小化
- **5 秒循環自動提示** vs 「按一下重置」：選自動循環，因為使用者在 Safari 內操作不易切回 App
- **暫停只影響 interval**：target 是真實時間，暫停無意義
- **PiP delegate `skipByInterval` 不加 nonisolated**：避開 Swift 6.2 編譯器 crash
- **不主動移除 SettingsView.swift**：留空殼避免 Xcode 報錯，使用者可手動刪

### Bug fix / 注意事項

#### Bug fix
1. **TicketingManager 缺 `import Combine`**
   症狀：6 個 `@Published` 報錯 + ObservableObject 不 conform
   原因：Xcode 16 + 新範本不再隱式 re-export Combine
   修法：明確 `import Combine`

2. **Swift 6.2 編譯器 crash on `nonisolated async` + `CMTime` + ObjC bridging**
   症狀：`Command EmitSwiftModule failed`，stack trace 指向 `silgen emitNativeToForeignThunk`
   試過的失敗方向：
   - 改 completion handler 簽名 → 「has been renamed to async」
   - 用 `@objc(selector)` 改 Swift 名 → 「Type does not conform to protocol」
   - 多種組合 nonisolated / @MainActor
   最終解法：拿掉 `nonisolated`，讓它走 MainActor 預設 isolation

3. **PiP 開不起來**
   原因：缺少 `canStartPictureInPictureAutomaticallyFromInline = true`
   + displayLayer host view 太小（1×1）iOS 不認可
   修法：加上設定 + host view 110pt 可見

#### 注意事項
- **Deployment Target 仍是 iOS 26**（從 build args 看到 `arm64-apple-ios26.0`），待使用者調回 16
- **NSSiriUsageDescription 還沒加進 Info.plist**，Siri 啟動還無法真正啟用
- 編譯時還有黃色 warning：
  - `enqueue` deprecated in iOS 18（暫時忽略）
  - 2 個 Swift 6 self capture warning（in concurrently-executing code）（不影響執行）

### 下次最建議接續做什麼

1. **實機驗證 PiP 是否真的能懸浮**（這是核心功能，必驗）
2. **Deployment Target 調回 iOS 16**
3. **加 NSSiriUsageDescription 到 Info.plist**
4. 寫 metronome_factory.md 與 CLAUDE.md（已完成）

---

## 2026-05-01 — 初版誕生 + 一連串 build 救火

### 實作項目

#### 1. 從 spec 討論到第一版設計
使用者原始需求：
- 整合式 ViewModel (TicketingManager)
- 倒數計時器（5~15 分鐘）
- 雙階段動態節拍器（>10s 間隔 1.5s「Da Da Da Da Di」、8~9s 間隔 0.5s「Da Da - DaDa- DaDa- DaDa- Di」+ 震動）
- 點擊防護（1 秒內 >2 次點擊 → 鎖按鈕）
- PiP 懸浮
- 設定頁含 Toggle / Picker，@AppStorage 儲存

#### 2. 設計討論結論（第一版）
- App 名「節拍倒數助手」
- 節拍視覺：5 顆脈動點點 + 大數字
- 啟動方式：目標時間 / 立即倒數 / Siri 三選擇
- 點擊防護：使用者要求「不要鎖、用戶自行控制」→ 移除整套防護邏輯
- PiP 走 AVSampleBufferDisplayLayer 自渲染（與「悬浮时钟」App 同款做法）

#### 3. 第一版檔案產出
寫到 `/Users/cc.hsien/Documents/Playgrounds/節拍倒數助手/`：
- BeatCountdownApp.swift
- TicketingManager.swift（含倒數 + 節拍器）
- PiPEngine.swift（PiP 自渲染）
- MainView.swift
- SettingsView.swift
- StartMetronomeIntent.swift

使用者後來重新建立專案在 `/Users/cc.hsien/Documents/Playgrounds/倒數節拍助手/倒數節拍助手/`（注意字序不同）。後續所有修改都在這個位置。

#### 4. iOS 版本支援調整
- 從預設 iOS 17 改為 iOS 16.0（多覆蓋 iPhone 8+）
- 移除 iOS 17-only 語法糖：
  - `.contentTransition(.numericText())`
  - 雙參數 `.onChange(of:_:)` → 單參數
  - `.topBarTrailing` → `.navigationBarTrailing`

### Bug fix 連環

#### Bug 1：Project Navigator 一堆 ?
- 使用者誤以為是 Target Membership 問題
- 實際是 git 未追蹤檔的標記
- Xcode 16 Synchronized Folder 機制下檔案自動加進 target，不需要手動操作

#### Bug 2：Swift 編譯器 crash
詳見 2026-05-02 條目（最終以拿掉 nonisolated 解決）。

#### Bug 3：誤殖 `-------Info.plist`
- 一個檔名前面一堆 dash 的廢檔出現在專案根
- 內容含拼錯的 key（NssiriUsageDesicription）
- 路徑也不對（不在 .xcodeproj 註冊內）
- 直接刪除

### 已驗證
- App 可成功編譯 + 部署到 iPhone 17
- 倒數時鐘畫面正常顯示
- PiP **無法**啟動（這成為下次工作起點）

### 重要決策

- 使用者堅持移除點擊防護邏輯（讓搶票時連點不被擋）
- 啟動方式選擇「目標時間 + 立即倒數 + Siri」三合一
- PiP 走自渲染路線（不用 fake video file）

### 環境注意

- 使用者用 Xcode 26 beta、Swift 6.2、iPhone 17 實機
- 此環境踩到非常多 ObjC bridging 邊界 case
- 任何涉及 AVKit ObjC delegate 的修改都要小心
