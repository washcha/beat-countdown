# CLAUDE.md

# 倒數節拍助手 — Claude Code 工作規範

這份文件是給 Claude Code 使用的專案工作手冊。
每次進入這個專案工作時，請先遵守本文件規則，再開始規劃或修改程式碼。

---

## 1. 專案定位

這是一個 iOS SwiftUI App，產品定位為 **Interpark 搶票輔助工具**。
顯示名稱：搶票輔助 / 內部代號：倒數節拍助手 (BeatCountdown)。

核心功能：
- 開賣倒數（一次性，到目標時間後切成正向計時）
- 點擊間隔提示（循環倒數，預設 5 秒，避免 Safari 內點座位被 anti-bot 偵測）
- 兩個功能可獨立啟用、組合顯示
- PiP（畫中畫）懸浮於 Safari 上方，使用者邊看倒數邊操作 Interpark
- Siri 語音啟動
- 暫停 / 繼續：透過 PiP 標準播放控制（用戶點 PiP → 播放控制 → 暫停）

App 主畫面**只負責設定與啟動**，搶票時的真正體驗在 PiP。

目前狀態：核心架構與雙模式邏輯已完成，PiP 渲染與 Siri 已串接。
持續迭代以「不破壞既有邏輯」為最高原則。

---

## 2. 必讀文件

每次開工前，必須先讀以下兩份文件：

1. `metronome_factory.md`
2. `DEVLOG.md`

用途：
- `metronome_factory.md`：專案目前真相、完成項目、待辦、風險、技術 gotcha
- `DEVLOG.md`：最近實作內容、修改原因、已知決策與技術變更

如果未先閱讀這兩份文件，不可直接開始修改 code。

---

## 3. 開工口令

當使用者說：

- `開工 節拍`
- `開工 搶票`
- `開工`
- 或其他明確表示要開始本專案工作

請依照以下順序進行：

### Step 1
先閱讀：
- `CLAUDE.md`
- `metronome_factory.md`
- `DEVLOG.md`

### Step 2
整理並回報目前專案狀態，至少包含：
- 目前專案階段
- 已完成重點
- 最值得做的下一步
- 這一輪預計修改哪些檔案
- 風險與注意事項（特別是 Xcode 26 / Swift 6.2 相關 gotcha）

### Step 3
在使用者確認前：
- 不要直接修改 code
- 不要直接新增功能
- 不要大規模重構

必須先給出規劃，再開始實作。

---

## 4. 下班口令

當使用者說：

- `下班`
- `收工`
- 或其他明確表示今天要結束工作

請依照以下順序進行：

### Step 1
整理本次工作內容，摘要：
- 今天完成了什麼
- 修改了哪些檔案
- 還有哪些未完成
- 下次最建議接續做什麼

### Step 2
更新以下文件：

#### 更新 `DEVLOG.md`
新增本次工作日誌，至少包含：
- 日期
- 實作項目
- 修改檔案
- 重要決策
- bug fix / 注意事項

#### 更新 `metronome_factory.md`
同步更新：
- 已完成功能
- 待實作清單
- 已知爆炸點（若有新增）
- 必要的自檢項目（若有新增）

### Step 3
回覆使用者收工摘要，格式建議包含：
- 今日完成
- 目前狀態
- 下次開工建議

更新完文件後停止，不要再繼續修改 code。

---

## 5. 專案架構原則（不可亂動）

### 目前的責任分工（預設遵守）

除非本輪任務明確是重構或架構調整，否則預設沿用以下分工：

- `BeatCountdownApp.swift`
  - App 進入點 (`@main`)
  - 定義 `Notification.Name.siriStartMetronome`
  - 預設不放任何業務邏輯

- `TicketingManager.swift`
  - 雙模式計時器邏輯：`targetRemaining` + `intervalRemaining`
  - 暫停 / 恢復狀態管理（`isPaused`）
  - 震動回饋觸發（GO 重震、預備輕震）
  - `@MainActor`-isolated ObservableObject
  - 預設不碰 UI、不碰 PiP 渲染

- `PiPEngine.swift`
  - PiP 自渲染管線：`AVSampleBufferDisplayLayer` + `CADisplayLink` 30fps
  - SwiftUI → CMSampleBuffer 的轉換 (`UIImage.toSampleBuffer()`)
  - 兩個 PiP 委派的 conformance (`AVPictureInPictureControllerDelegate` + `AVPictureInPictureSampleBufferPlaybackDelegate`)
  - 暫停狀態鏡射（NSLock 保護給 nonisolated delegate 用）
  - `PiPContentView`：渲染進 PiP 的 SwiftUI 畫面
  - `PiPHostView`：把 displayLayer 掛到 SwiftUI tree 上
  - 預設不碰倒數邏輯

- `MainView.swift`
  - 純設定頁 + 啟動鈕 + 預覽窗
  - `@AppStorage` 綁所有設定 key
  - 首次啟動自動跳 `SettingsSheetView`
  - 接收 Siri 通知觸發啟動
  - `SettingsSheetView`：語言、使用說明、版本號 sheet
  - 預設不直接控制計時邏輯，透過 manager 操作

- `SettingsView.swift`
  - 已合併進 MainView，目前是空殼（可手動從 Xcode 刪除）

- `StartMetronomeIntent.swift`
  - App Intents 框架 (iOS 16+)
  - Siri 啟動：`StartMetronomeIntent` + `BeatCountdownShortcuts`
  - perform() 只 post notification，啟動邏輯在 MainView

如果本輪任務需要調整架構，請先說明要改哪些責任分工、為什麼要改，再開始修改。

---

## 6. 預設開發原則（可依任務調整）

### 6.1 預設單一功能修改
- 優先單功能、少檔案修改
- 跨多檔案修改前先說明範圍與原因

### 6.2 預設保護核心邏輯
以下邏輯預設不應被意外破壞：

- 雙模式獨立性（target 與 interval 互不干擾）
- 暫停只影響 interval，不影響 target（target 是真實時間，不能暫停）
- PiP displayLink 持續運作（用於預覽 + PiP 接手）
- AudioSession 啟用（PiP 必要條件）
- 震動觸發時機（GO 重震、剩 1 秒輕震）

如果本輪任務涉及這些邏輯調整，可以修改，但需先說明影響範圍。

### 6.3 PiP 自渲染管線保持簡單（重要）
- displayLayer 內容固定 480×270 渲染解析度
- 30fps 即可，不需要更高
- 渲染走 `ImageRenderer` → `UIImage` → `CMSampleBuffer` → `enqueue`
- 變更管線結構前必須說明，因為這是 Apple 工具鏈最容易出 bug 的區域

### 6.4 單一狀態來源
- 計時狀態由 `TicketingManager` 集中管理
- 設定值由 `@AppStorage` 集中存取
- PiP 暫停鏡射狀態（`pausedMirror`）只給 nonisolated delegate 讀，不可作為主要狀態來源

### 6.5 Settings 設計原則
- 使用 `@AppStorage` 存所有使用者設定
- key 命名：camelCase（如 `targetEnabled`、`intervalSeconds`）
- 加入新設定時要同步更新 Intro 說明文案

---

## 7. 修改前的固定輸出格式

在開始寫 code 前，請先輸出：

1. 這一輪目標是什麼
2. 會修改哪些檔案
3. 每個檔案修改目的
4. 可能風險（特別注意 Swift 6.2 / Xcode 26 已知 bug）
5. 驗收方式（含實機測試項目）

使用者確認後，再開始修改。

---

## 8. 修改後的固定輸出格式

完成一輪修改後，請回覆：

1. 已修改哪些檔案
2. 實際做了什麼
3. 哪些地方需要使用者測試
4. 可能還有什麼邊界情況
5. 是否建議更新 `DEVLOG.md` / `metronome_factory.md`

---

## 9. 修改風險分級

### 9.1 可以直接進行的修改（低風險）

- 文案 / 說明文字修改
- 顏色 / spacing / icon 調整
- 設定預設值微調
- SettingsSheetView 內容更新
- 震動強度調整

### 9.2 中風險修改（保持邏輯不破壞）

- PiPContentView 視覺重排版
- MainView 設定區塊重組
- 新增 setting toggle / picker
- 新增 SettingsSheetView 章節

中風險原則：
- 不改 manager 計時演算法
- 不改 PiP 委派方法簽名
- 不改 displayLayer 配置

### 9.3 高風險修改（需先確認）

- TicketingManager 計時邏輯
- PiPEngine 渲染管線
- AVPictureInPictureSampleBufferPlaybackDelegate 任何方法簽名（會踩編譯器 bug）
- AudioSession 配置
- StartMetronomeIntent / AppShortcutsProvider 結構

### 9.4 判斷原則

如果修改會影響：
- 計時或暫停的正確性 → 高風險
- PiP 開不開得起來 → 高風險
- ObjC bridging（async / @objc / nonisolated 標註）→ 高風險，會踩編譯器 bug
- 畫面如何呈現 → 低風險

不確定時請先詢問使用者再進行。

---

## 10. 邏輯修改原則

當任務涉及計時邏輯升級時，必須優先檢查：

- target 倒數到 0 後是否正確切成正向計時（顯示綠色、abs 顯示）
- 暫停期間 interval 是否凍結、target 是否照常走
- 恢復後 interval 是否從凍結點續算（不是重置）
- 震動是否在正確時機觸發（GO 重震、剩 1 秒輕震）
- 跨 cycle 邊界（newRemaining 突然變大）是否正確偵測 GO

---

## 11. 每次 build 後的自檢清單

每輪修改後，至少提醒使用者測試：

- 設定頁兩個 toggle 是否獨立運作
- 預覽窗是否顯示「待機」 / 啟動後顯示倒數
- 啟動後切到 Safari，PiP 是否自動懸浮（最容易壞的地方）
- 點 PiP 暫停按鈕是否真的凍結 interval
- 暫停期間 target 是否繼續走
- 恢復後 interval 是否從凍結值續算
- target 到 0 是否變綠 + 正向計時
- 震動是否在 GO 觸發
- Siri 啟動是否能直接進 PiP
- 首次安裝是否自動跳設定 / 說明頁
- 右上角設定按鈕是否能再叫出設定 / 說明頁

---

## 12. 已知技術 Gotcha（必讀）

### Xcode 26 beta + Swift 6.2 編譯器 bug
- **症狀**：`Command EmitSwiftModule failed`，crash 在 `silgen emitNativeToForeignThunk`
- **觸發條件**：`nonisolated` + `async` + `CMTime` 參數 + ObjC bridging
- **目前 workaround**：`pictureInPictureController(_:skipByInterval:)` 不加 `nonisolated`，讓它走 MainActor isolation
- **不要動**：這個方法的標註，否則 build 會壞

### PiP 啟動限制
- iOS 不允許在前景直接 startPictureInPicture() 強制懸浮
- 必須設定 `canStartPictureInPictureAutomaticallyFromInline = true`
- 使用者「按啟動 → 上滑離開 App」流程才能看到 PiP

### Synchronized Folder
- 此專案用 Xcode 16+ 的 Synchronized Folder 機制
- 檔案放進來資料夾就自動加進 target，**不要**手動操作 Target Membership
- Xcode 顯示的 `?` 是 git 未追蹤標記，不是 target 問題

### Deployment Target
- 目前設定為 iOS 26（待調回 16，未來工作）
- 改 deployment target 在 PROJECT → General → Minimum Deployments

---

## 13. 當使用者只問「接下來做什麼」

請先根據：
- `metronome_factory.md`
- `DEVLOG.md`

判斷目前是以下哪一類：

1. 核心功能（雙模式邏輯 / PiP）
2. 互動優化（暫停 / 切換 / 提示）
3. UI polish（SettingsSheetView / 設定頁 / 預覽）
4. 產品完成度（icon / 文案 / Onboarding）
5. 上架前整理（deployment target / 隱私說明）

然後優先建議：
- 風險最低
- 產品收益最高
- 與目前 phase 最一致

不要亂開新功能坑。

---

## 14. 預設合作風格

這個專案的合作方式偏向：

- 先分析
- 再規劃
- 再局部實作
- 再驗收
- 再更新文件

不要走：
- 一次噴大量改動
- 還沒確認就直接重構
- 邊改邊發散新增功能

---

## 15. 若有衝突時的優先順序

1. 使用者當前明確指令
2. `CLAUDE.md`
3. `metronome_factory.md`
4. `DEVLOG.md`

若三者之間有衝突，請先指出，再請使用者確認。

---
