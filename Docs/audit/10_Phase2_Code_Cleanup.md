# ver8 Phase 2 到達不能コード・資源の整理

## 対象と判断方法

開始点は clean な `ver7` commit `e66ab8d042d8b9a3db7924fc4803738afad34c89`。そこから `ver8` を作成した。`AUDIT-DEAD-001`〜`003`、`AUDIT-ARCH-003` について route の作成元・destination、通常／Demo／Exhibition、Preview、テスト、条件付きコンパイル、Bundle 名の動的取得と Xcode の build phase を照合した。削除した経路の旧 Preview も削除したが、現行の画面と Preview の共通基盤は残した。

## 削除したもの

- `GrowRoute.homeChat`／`updated`／`addGrowth`／`extraction` は、route 作成元が旧画面間の循環のみで通常入口がなく、URL／外部 deep link からの生成も確認できない。専用 `HomeChatView`、旧 `AddGrowthView`、`SkillExtractionView`、`SkillMapUpdatedView` とその専用 Preview を削除。旧 Home Chat の UserDefaults データ自体は削除・移行していない。現在の World／Home／島からの Mimo は `ReflectionChatView`、記録確認は `DailyPromptModal`／`ReflectionSummaryReview` を使用する。`AddGrowthView.swift` 内の `AddGrowthSpeechController` と `VoiceRecordingContent` は現役のため保持した。
- 旧 Home Chat 専用の返信 AI 呼出し、到達不能の旧整理分岐・専用変換、未使用の島 insight と固定 fallback、固定質問 fallback とその専用テストを削除。現行 Quick／Mimo の instruction、`reflectHome`、手紙／回顧の fallback は変更していない。
- 参照先がない `ParchmentLetterOverlay` 一式、`WorldAddIslandNode`、旧 `HomeIslandScene` と専用子 View、`GrowBackground`、未使用 `currentSelection` binding を削除。候補選択状態と現行保存処理は変更していない。
- `kraft_letter_paper.png` は project resources に登録されていたが Swift 名、動的 Bundle loader、Preview、テストから参照されないことを確認し、ファイルと project の参照を削除。
- 診断テストの到達不能コード警告は「無効時に work が実行されない」assertion を残したまま解消した。

## 保持したもの・未確定

- `legacyQuickInstructions`、旧 `SuggestedGrowthOrganization` schema、`legacyMimoInstructions` は Debug の比較・token 診断および `Tests/run-foundation-live-tests.py` に参照があるため保持。AI の正式 Prompt を新しいものに書き換えていない。旧固定質問を使用するテストのみを取り除き、他の `Phase1WorldTests` は維持。
- 現行 Preview を含む Debug target は build したが、Xcode Canvas 上での各 Preview 表示は未実行。
- `fallbackLetter` 等は実際の回顧や手紙の経路から参照されるため保持。`AIFeature` の未参照の旧分類値、未使用の可能性がある localization、動的に名前を作る素材は、診断互換性や利用可能性が確定しないため保留。
- `AppIcon.png` と `MorningReminderIcon.png` は同一バイトだが、それぞれ app icon と通知内表示用の別 Asset Catalog として参照されるため両方保持。`mimo_orb.gif` と Level／reward 素材、将来の編集元として使われ得る未同梱 SVG／WebP は維持。
- 既存データ構造、Energy／Level 公式、素材の配置、実行時の主要画面・AI 設定は変更しない。旧 route が作れなくなることと専用 Preview の削除は上記の意図した変更である。

## 同条件のサイズ比較

Swift は `Grow` 配下の `*.swift` に対する `wc -l`（空行・コメントを含む）。Resources は `.DS_Store` と symlink を除く通常ファイルの論理サイズ合計。Release Simulator は ver7 を `git archive` で `/tmp` に展開し、前後とも同じ `Grow` scheme・Release・generic iOS Simulator・`CODE_SIGNING_ALLOWED=NO`・`SWIFT_EMIT_LOC_STRINGS=NO` で build した `.app` のファイル論理サイズ合計。App Store の圧縮／ダウンロードサイズではない。

| 指標 | ver7 | ver8 |
|---|---:|---:|
| Swift ファイル | 21 | 19 |
| Swift 行数 | 16,131 | 13,916 |
| Resources ファイル | 57 | 56 |
| Resources 論理サイズ | 86,563,362 bytes | 82,997,150 bytes |
| Release Simulator `.app` | 104,924,243 bytes | 98,159,030 bytes |

`.app` のファイル数は 41 → 40、論理サイズ差は 6,765,213 bytes。baseline の source は `git archive HEAD`（ver7）で作成。両方に `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Grow.xcodeproj -scheme Grow -configuration Release -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath <別々の一時ディレクトリ> CODE_SIGNING_ALLOWED=NO SWIFT_EMIT_LOC_STRINGS=NO build` を使用し、bundle 内の通常ファイルの `stat.st_size` を合算した。filesystem の圧縮・clone 等を含む `du` 値とは異なる。

## 回帰・残課題

最終版を確定する前の先行 UI／build 実行は追加の未到達コード整理に伴い中断したため、最終結果には数えない。最終コードに対して7組の CLI テストを再実行しすべて PASS（World、ConstellationLayout、WorldVisualStyle、MimoGreeting、AI diagnostics、ProtectedRecovery、ReflectionChatStore）。診断テストの旧到達不能警告は発生しなかった。Debug／Release／Exhibition Simulator build はすべて PASS、AppIntents metadata extraction skipped 警告は残る。

`Grow-Isolated-UI` scheme、iPhone 17／iOS 26.5 の一時 Simulator および専用 Bundle `com.yuzu.Grow.uitest` による全 UI 回帰は **23 tests／0 failures／TEST SUCCEEDED**。内訳は Mock AI E2E 13、データ復旧 5、画面・テーマ smoke 5。結果は `/tmp/grow-2-verified-ui-results.xcresult`、ログは `/tmp/grow-2-verified-ui.log`。一時 Simulator はテスト終了時に削除した。実行は `xcodebuild -project Grow.xcodeproj -scheme Grow-Isolated-UI -destination 'platform=iOS Simulator,id=<一時端末>' -derivedDataPath /tmp/grow-1d-ui CODE_SIGNING_ALLOWED=NO SWIFT_EMIT_LOC_STRINGS=NO -parallel-testing-enabled NO -resultBundlePath /tmp/grow-2-verified-ui-results.xcresult test`（`DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`）。Mock と Simulator の PASS は実機 AI の品質を保証しない。

`AUDIT-AI-001`／`AUDIT-AI-002`、Mac 合成 live test の過去の失敗および実機 AI／音声／通知の未検証は独立事項として維持する。`UserDefaults` の同期永続化と未送信草稿の画面終了／強制終了に対する保証は増えていない。
