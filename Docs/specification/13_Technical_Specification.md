# 13 技術・非機能仕様

> Phase 1D の最新実行、Mac live test の失敗、Simulator build と実機未検証の区別は [最終回帰報告](../audit/09_Phase1_Final_Regression.md) を参照。以下の結果は各調査時点の履歴であり、最新結果を上書きしない。

## TECH-001 構成・依存

SwiftUI App／NavigationStack、`GrowAppState`、値型 `GrowthWorld`、`GrowthWorldStore`、Foundation Models による organizer、音声は AVFoundation／Speech、画像選択は PhotosUI、通知は UserNotifications、ハッシュに CryptoKit。World JSON と UserDefaults は端末ローカル。project は iOS deployment target 17.0、Swift 5 build setting、iPhone/iPad、iPhone portrait、Bundle ID `com.yuzu.Grow`。AI API は iOS 26 以降の availability 条件付き。OSや端末により音声認識／モデルの実行可否・実行場所は異なり、完全なオフライン保証はコードからは確定しない。**Implemented／静的確認**。[App](../../Grow/App/GrowApp.swift#L1)、[設定](../../Grow.xcodeproj/project.pbxproj#L541)、[voice](../../Grow/Features/AddGrowth/AddGrowthView.swift#L238)。

## TECH-002 権限・プライバシー・異常

Info.plist 生成設定にマイク、音声認識、写真ライブラリ usage description。通知は初回権限を要求し、拒否時は予約しない。AI 入力には機能に必要な会話や Evidence の一部が含まれ得る。Debug でのみ Mimo 生出力の任意 capture が存在しメモリ保持する。Release に同機能 UI を出さない `#if DEBUG` を確認。全データフローや OS 転送挙動を実測していない。保存検証や atomic write、AI 失敗／timeout 等は個別仕様参照。**Implemented／静的確認**。[権限](../../Grow.xcodeproj/project.pbxproj#L545)、[診断](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L65)、[通知](../../Grow/App/GrowAppState.swift#L627)。

## TECH-003 本調査のテスト

| 対象 | 本調査結果 | 検証範囲・限界 |
|---|---|---|
| `Tests/Phase1WorldTests.swift` | PASS | World 整合性、Energy、reward、Demo seed、部分的 AI ローカル規則。UI／端末AIではない。 |
| `Tests/ConstellationLayoutTests.swift` | PASS | 安定配置、bucket、Evidence ID、Demo に基づく幾何ルール。実描画の目視ではない。 |
| `Tests/WorldVisualStyleTests.swift` | PASS | isolated defaults suite、既定・保存・Demo namespace と World 値不変。画面操作ではない。 |
| `Tests/AIExecutionDiagnosticsTests.swift` | PASS（Xcode toolchain を明示） | 診断状態のみ、モデル品質ではない。 |
| `Tests/MimoGreetingTests.swift` | PASS | 100文、時間・曜日・月境界・履歴とモード分離。UI描画ではない。 |
| `Tests/FoundationModelsLiveTests.swift` | 未実行 | 実機／モデルを伴うテストは未実施。 |
| Xcode build・Simulator | 未実施 | コンパイルとアプリ操作を区別する。 |

CLI のモデル・レイアウト・テーマ・Greeting の4テストは `xcrun swiftc` で対象モデルと各 test を `/tmp` にコンパイルし実行。テスト用 suite は UUID 名前空間を使う。実ユーザーの App Store／データは操作していない。包括的な性能、メモリ、スクロール、VoiceOver、Reduce Motion、画面サイズ、動的フォント、復元、実機 Foundation Models、通知到達を実測していないため保証値は記載しない。

診断テストは標準の Command Line Tools では FoundationModels module がなくコンパイル失敗したため、`DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer` を指定して再実行し PASS。`xcodebuild -list` は Xcode 指定で実行できたが、CoreSimulatorService の接続拒否とログ書込み権限エラーを出した。アプリの build／Simulator 起動は行っていない。

### TECH-004 実際に実行したコマンド（2026-12-06 初回監査）

以下は先行監査で実行したコマンドと結果であり、本フォローアップでの再実行結果ではない。各コマンドの PASS は対象 test の assertion のみを意味し、UI・実機・AI回答・通知配送は含まない。

```sh
xcrun swiftc -module-cache-path /tmp/grow-spec-swift-cache Grow/Models/GrowthWorld.swift Tests/Phase1WorldTests.swift -o /tmp/grow-spec-phase1 && /tmp/grow-spec-phase1
xcrun swiftc -module-cache-path /tmp/grow-spec-swift-cache2 Grow/Models/GrowthWorld.swift Grow/Models/ConstellationLayout.swift Tests/ConstellationLayoutTests.swift -o /tmp/grow-spec-constellation && /tmp/grow-spec-constellation
xcrun swiftc -module-cache-path /tmp/grow-spec-swift-cache3 Grow/Models/GrowthWorld.swift Grow/Models/WorldVisualStyle.swift Tests/WorldVisualStyleTests.swift -o /tmp/grow-spec-style && /tmp/grow-spec-style
xcrun swiftc -module-cache-path /tmp/grow-spec-swift-cache5 Grow/Models/GrowthWorld.swift Grow/Models/MimoGreeting.swift Tests/MimoGreetingTests.swift -o /tmp/grow-spec-greeting && /tmp/grow-spec-greeting
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer sh Tests/run-ai-diagnostics-tests.sh
```

5件とも PASS。Command Line Tools の既定 toolchain による `sh Tests/run-ai-diagnostics-tests.sh` は `FoundationModels` module 不在で失敗し、上記 Xcode toolchain 指定で成功。`DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -list -project Grow.xcodeproj` は exit 0、Simulator service 接続拒否のログあり。`xcodebuild -list` は build ではない。FoundationModelsLiveTests・画面・実機テストは未実行。[test sources](../../Tests/)。

### 2026-12-07 回帰実行記録

対象は `ver6` の `f428741` を基にした本輪の未コミット変更。iOS Simulator Debug build は `xcodebuild -project Grow.xcodeproj -scheme Grow -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/grow-visual-regression CODE_SIGNING_ALLOWED=NO PRODUCT_BUNDLE_IDENTIFIER=com.yuzu.Grow.regressionqa build` で成功。独立の一時 Bundle ID を iPhone 17 Pro Max / iOS 26.5 にインストールし、Growing World を使用した。終了後に当該 Bundle ID を uninstall した。

`Phase1WorldTests`（Feed の内部Energy非表示を含む）、`WorldVisualStyleTests`、`ConstellationLayoutTests`、`MimoGreetingTests`、`AIExecutionDiagnosticsTests` は PASS。いずれも CLI の assertion の範囲。Simulator では島→星→島と星選択後の再起動、両風格での Evidence 一件の inline 展開、星 Calendar の表示を確認。Quick Record は文字入力、AI利用不可時の再試行／手動入口まで確認したが、保存、音声認識、Mimo AI／まとめ、真機の Level Up／Growth Moment は実行していない。Demo の model test は実データ保存・隔離・Level Up を検証するが、画面操作や実機AI成功を証明しない。
