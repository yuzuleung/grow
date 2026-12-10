# Phase 3 共通コンポーネントとテーマ

## 対象と境界

ver8 `3e4cf101c0e646431a3330cdb272a9cc00e341a5` を起点とする ver9 の作業ツリー。Energy、AI Prompt、永続データ形式、星図計算、複数候補の保存仕様は変更していない。Phase 4 のファイル分割は対象外。

## 共通化

- `GrowthRecordFields` は Quick Record と Mimo の確認画面に共通する任意の実施日・行動時間の Binding を提供する。空欄、正数のみを有効とする既存の挙動を維持する。
- `GrowthRecordCommit.save` は両画面の `confirm` と保存前後の `GrowthMoment.make` を共通化する。重複 ID の扱いは既存の `confirm` と `GrowthMoment.make` に委ねる。複数候補は従来通り逐次保存であり、選択・原子保存の仕様を追加しない。
- 既存の `EvidenceDisclosure`、Skill 一覧、ボタンおよび入力部品はそのまま再利用。Island の足跡と Constellation の星軌、個別の描画・配置・アニメーションは共通化しない。

## テーマ

`WorldVisualStyle.storageKey` の選択値をルートの `ContentView` が読み、`GrowTheme` を SwiftUI environment に注入する。設定画面は同じキーに書き込む。World と Island Detail が個別に同じ値を読み直す経路、`GrowColors` が `UserDefaults` を直接参照する経路を廃止。既存色値・透明度は `GrowTheme` の semantic property として維持し、既存の `GrowMetrics` を保持した。Debug の UI fixture による初期値設定は残す。

三つ目のスタイルには `WorldVisualStyle` の case と設定表示、`GrowTheme` token 値、および専用 World／詳細 renderer の追加が必要。現状、二択の `isConstellation`、ページ固有の色・装飾・素材は残るため、case の追加だけで全ページに第三の世界が完成するわけではない。現行 UI を維持するため、独自の星図・島風景および個別画面の視覚分岐は残した。

## 検証

以下は今回の実行結果であり、過去の結果を代用しない。実機 AI／音声／通知、全画面の視覚差分比較は対象外。Mock AI の通過は実機モデル品質を保証しない。

- CLI 7 組: PASS。`Phase1WorldTests`、`ConstellationLayoutTests`、`WorldVisualStyleTests`、`MimoGreetingTests` を `xcrun swiftc` でビルド・実行し、`Tests/run-ai-diagnostics-tests.sh`、`Tests/run-protected-recovery-tests.sh`、`Tests/run-reflection-chat-store-tests.sh` を実行。AI diagnostics は `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` 指定で PASS（未指定では FoundationModels module が見つからず失敗）。
- Debug／Release Simulator build: PASS。`xcodebuild -project Grow.xcodeproj -scheme Grow -configuration <Debug|Release> -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO SWIFT_EMIT_LOC_STRINGS=NO build`。
- Exhibition Simulator build: PASS（上記コマンドの configuration を `Exhibition` に変更）。3 構成とも `AppIntents` dependency がないため metadata extraction skipped の警告あり。
- UI: PASS、23 tests／0 failures。`Grow-Isolated-UI` scheme、iPhone 17／iOS 26.5 の作成・終了後削除した Simulator、`com.yuzu.Grow.uitest`、Mock AI／隔離 Demo を使用。Mock E2E 13、Recovery 5、Smoke 5。実行は `xcodebuild -project Grow.xcodeproj -scheme Grow-Isolated-UI -destination 'platform=iOS Simulator,id=<一時端末>' -derivedDataPath /tmp/grow-1d-ui CODE_SIGNING_ALLOWED=NO SWIFT_EMIT_LOC_STRINGS=NO -parallel-testing-enabled NO -resultBundlePath /tmp/grow-9-ui-results.xcresult test`。ログ `/tmp/grow-9-ui.log`。

## 残るリスク

- UI テストは操作・状態の回帰を対象とし、すべての画面・端末サイズの pixel 比較や VoiceOver を検証していない。実機で両テーマの色・コントラスト確認が必要。
- 画面固有の固定色、既存のテーマ別分岐と装飾は残る。第 3 スタイル対応には追加実装が必要。
- `AUDIT-AI-001`／`AUDIT-AI-002`、UserDefaults の同期永続化制約、実機 AI／音声／通知の未検証は引き続き別途管理する。
