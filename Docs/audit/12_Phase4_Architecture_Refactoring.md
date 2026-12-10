# Phase 4 責務とファイル構成の整理

対象は ver9 `513ebd6` を起点とする ver10 の作業ツリー。変更は既存の型・処理の配置とテストの参照先に限定し、挙動やデータ形式を変更しない。

## 主な構成（変更前 → 変更後）

```text
Grow/
├─ App/GrowAppState.swift                 → 同左
├─ Models/GrowthWorld.swift                → 同左
├─ Features/AddGrowth/
│  ├─ GrowthOrganizer.swift                → AI 実行基盤を分離
│  └─ AIExecution.swift                   → 診断・scheduler（新規）
├─ Features/GrowthHistory/
│  ├─ GrowthOverTimeView.swift              → 記録履歴を分離
│  └─ RecordHistoryView.swift              → 記録履歴と会話履歴表示（新規）
└─ Features/Map/
   ├─ WorldView.swift                      → Quick Record と Home を分離
   ├─ DailyPromptModal.swift               → Morning／記録・確認（新規）
   ├─ HomeIslandDetailView.swift           → Home と専用視覚部品（新規）
   ├─ ReflectionChatView.swift             → 会話画面に集中
   ├─ ReflectionChatStore.swift            → 会話モデルと保護付き保存（新規）
   └─ IslandOverviewView.swift             → 同左
```

```mermaid
flowchart LR
  Root[ContentView / GrowTheme] --> World[WorldView]
  Root --> Home[HomeIslandDetailView]
  Root --> History[RecordHistoryView]
  World --> Record[DailyPromptModal]
  World --> Island[IslandOverviewView]
  Island --> Record
  Record --> Organizer[GrowthOrganizer]
  Chat[ReflectionChatView] --> Organizer
  Chat --> ChatStore[ReflectionChatStore]
  Organizer --> AI[AIExecution / Scheduler]
  Record --> State[GrowAppState]
  Chat --> State
  State --> Model[GrowthWorld / ProtectedDefaults]
  ChatStore --> Model
```

## 実際の変更と判断

- SwiftUI の View 型、`@State`、Binding、Task、revision guard、保存処理そのものは移動のみ。Home・Quick Record・履歴の View identity や navigation の呼び出し元は維持。
- `ReflectionChatStore` と message/day 型を会話画面から分離。revision と読み取り保護の実装は変更しない。
- AI status、診断、scheduler を整理器から分離。Foundation Models Prompt、スキーマ、呼び出し方針は変更しない。CLI および live test runner の抽出先のみ更新し、assertion は変更しない。
- `GrowthWorld` は Energy、互換デコード、Demo、実行規則が既存の CLI harness に共有されるため、本輪は保持。`IslandOverviewView` は視覚と折り畳みの状態連携、`GrowAppState` は保護／通知／Demo の既存状態境界を不用意に変えないため保持。`GrowthOrganizer` の schema と整理処理、成長振り返りと Letter の周辺 private View も既存の結合を維持した。
- Xcode project の明示的 Sources に 5 ファイルを追加。Phase 3 の `GrowTheme`、`GrowthRecordFields`、`GrowthRecordCommit` は保持。

## 規模（Swift、`Grow/` のみ）

| 指標 | ver9 | ver10 作業ツリー |
|---|---:|---:|
| Swift ファイル | 19 | 24 |
| Swift 行数 | 13,991 | 14,007 |
| 最大ファイル | WorldView 2,661 | GrowthWorld 1,597 |
| WorldView | 2,661 | 1,578 |
| GrowthOrganizer | 1,448 | 1,224 |
| GrowthOverTimeView | 1,727 | 1,394 |
| ReflectionChatView | 1,123 | 1,031 |

## 回帰結果

- CLI 7 組 PASS: Phase1World、ConstellationLayout、WorldVisualStyle、MimoGreeting、AIExecutionDiagnostics、ProtectedRecovery、ReflectionChatStore。先行診断・Chat Store テストは移動後の実ファイルをコンパイルし、元の assertions を維持した。
- Debug／Release／Exhibition Simulator build PASS。`DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Grow.xcodeproj -scheme Grow -configuration <構成> -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO SWIFT_EMIT_LOC_STRINGS=NO build`。AppIntents metadata extraction skipped の既存警告あり。
- 移動した 5 ファイルの各コード断片について、ver9 の元ソースと文字単位で一致することを確認（import と移動先ファイル作成を除く）。
- UI PASS: `Grow-Isolated-UI`、iPhone 17／iOS 26.5 の一時 Simulator、独立 bundle `com.yuzu.Grow.uitest`、Mock AI と Demo fixture を使用。13 Mock E2E／5 Recovery／5 Smoke、合計 23 tests・0 failures。`xcodebuild -project Grow.xcodeproj -scheme Grow-Isolated-UI -destination 'platform=iOS Simulator,id=<一時端末>' -derivedDataPath /tmp/grow-1d-ui CODE_SIGNING_ALLOWED=NO SWIFT_EMIT_LOC_STRINGS=NO -parallel-testing-enabled NO -resultBundlePath /tmp/grow-10-ui-results.xcresult test`。ログ `/tmp/grow-10-ui.log`。一時 Simulator は終了後に削除。

## 残るリスク・未実施

- 実機での Foundation Models、音声、通知、画面全体の pixel 差分は未実施。Mock AI の PASS は実モデル品質の保証ではない。
- 既知の `AUDIT-AI-001`／`AUDIT-AI-002`、UserDefaults 同期永続化の制限、画面終了時の未送信草稿の制約は継続。Phase 5 の性能最適化には着手していない。
