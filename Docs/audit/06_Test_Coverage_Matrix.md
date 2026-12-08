# テストカバレッジ・マトリクス

本表は要求単位の**シナリオ**対応であり、行・分岐・要件網羅率の数値ではない。PASS は列挙した CLI assertion だけを指す。仕様の Screen / Acceptance Case の対応は [15_Source_Traceability](../specification/15_Source_Traceability.md) から引き、受入済みを意味しない。「直接なし」は静的に当該目的を明示した今回実行テストを確認できないことで、未実装の断定ではない。全行で UI 操作、実機音声・AI、画面撮影、実機通知は未実施。

| Requirement | Screen / Acceptance Case | 今回 PASS の直接関連 assertion | 優先する未検証項目 | 優先度 |
|---|---|---|---|---|
| PROD-001 | SCR-001, SCR-002, SCR-003, SCR-008, SCR-013 / AC-001, AC-002, AC-003 | 直接なし | 実画面・例外・環境差 | P2 |
| PROD-002 | SCR-028 / AC-019, AC-020 | 直接なし | 実画面・例外・環境差 | P2 |
| IA-001 | SCR-003, SCR-004, SCR-005 / AC-002 | 直接なし | 両テーマの描画・遷移・サイズ境界 | P1 |
| IA-002 | SCR-007, SCR-008, SCR-010, SCR-011, SCR-012, SCR-014, SCR-020, SCR-025, SCR-029, SCR-030 / AC-002, AC-003, AC-008, AC-010, AC-015, AC-021 | 直接なし | 両テーマの描画・遷移・サイズ境界 | P1 |
| IA-003 | SCR-001, SCR-002 / AC-001 | 直接なし | 両テーマの描画・遷移・サイズ境界 | P1 |
| DATA-001 | SCR-005, SCR-008, SCR-016 / AC-005, AC-010, AC-013 | Worldモデルの関連・IDを一部検証 | 保存失敗、欠損復旧、実データ移行 | P1 |
| DATA-002 | SCR-013, SCR-016, SCR-019, SCR-021, SCR-022 / AC-007, AC-013, AC-015, AC-021 | 直接なし | 保存・読み直し・異常データ境界 | P1 |
| DATA-003 | SCR-013, SCR-014, SCR-018 / AC-008, AC-014 | 直接なし | 保存・読み直し・異常データ境界 | P1 |
| DATA-004 | SCR-005, SCR-018 / AC-012, AC-014 | 期間集計・seedの一部 | 大量データの表示と各時点の実測 | P2 |
| GROW-001 | SCR-003, SCR-005, SCR-011 / AC-010 | Energy計算・閾値の一部 | 全境界・組合せの網羅 | P1 |
| GROW-002 | SCR-008, SCR-014 / AC-005, AC-006 | Skill照合・confirmの一部 | 曖昧な同義語、保存競合、UI選択 | P1 |
| GROW-003 | SCR-005, SCR-011, SCR-012 / AC-010, AC-012 | GrowthMoment種別・レベルアップと報酬の一部 | アニメーション・触覚・全報酬境界 | P1 |
| GROW-004 | SCR-005, SCR-011, SCR-012 / AC-010 | 報酬とレベルアップの一部 | 全段階の演出・重複防止 | P2 |
| GROW-005 | SCR-005, SCR-018 / AC-010, AC-014, AC-021 | 直接なし | 保存・読み直し・異常データ境界 | P1 |
| REC-001 | SCR-003, SCR-007, SCR-009, SCR-010, SCR-013 / AC-003 | 直接なし | 画面操作・入力／保存・失敗時の挙動 | P1 |
| REC-002 | SCR-008 / AC-004 | 日付・時間・候補検証のローカル規則一部 | 実機モデル結果と再試行 | P1 |
| REC-003 | SCR-008, SCR-014 / AC-005, AC-008 | 直接なし | 画面操作・入力／保存・失敗時の挙動 | P1 |
| REC-004 | SCR-008, SCR-014 / AC-004 | 相対日付・時間の一部 | タイムゾーン、曖昧表現の全境界 | P1 |
| REC-005 | SCR-007, SCR-008, SCR-010, SCR-014 / AC-003, AC-005, AC-006 | Skill名正規化・照合の一部 | 全同義表現、ユーザー選択・保存前の競合 | P1 |
| REC-006 | SCR-008 / AC-022 | 直接なし | 画面操作・入力／保存・失敗時の挙動 | P1 |
| AI-001 | SCR-008, SCR-013, SCR-014, SCR-018, SCR-019, SCR-026, SCR-028 / AC-003, AC-007, AC-008, AC-014, AC-015, AC-018 | 診断状態・scheduler の独立テスト | 実画面と実機推論の時間・失敗の連携 | P1 |
| AI-002 | SCR-013, SCR-015 / AC-007 | 直接なし | 実会話・AI失敗／再試行・セッション境界 | P1 |
| AI-003 | SCR-013, SCR-014 / AC-008 | 直接なし | 実会話・AI失敗／再試行・セッション境界 | P1 |
| AI-004 | SCR-008, SCR-013, SCR-014, SCR-018, SCR-019, SCR-026 / AC-004, AC-007, AC-008, AC-014, AC-015, AC-018 | 直接なし | 実会話・AI失敗／再試行・セッション境界 | P1 |
| AI-005 | SCR-008, SCR-013, SCR-014, SCR-018, SCR-019, SCR-026 / AC-004, AC-007, AC-008, AC-014, AC-015, AC-018 | 直接なし | 実会話・AI失敗／再試行・セッション境界 | P1 |
| AI-006 | SCR-008, SCR-013, SCR-014, SCR-028 / AC-004, AC-007, AC-008 | 直接なし | 実会話・AI失敗／再試行・セッション境界 | P1 |
| AI-007 | SCR-013, SCR-015 / AC-007, AC-009 | 直接なし | 実会話・AI失敗／再試行・セッション境界 | P1 |
| AI-008 | SCR-008, SCR-013, SCR-014, SCR-018, SCR-019, SCR-026 / AC-004, AC-007, AC-008, AC-014, AC-015, AC-018 | 直接なし | 実会話・AI失敗／再試行・セッション境界 | P1 |
| AI-009 | SCR-008, SCR-013, SCR-014, SCR-018, SCR-019, SCR-026, SCR-027 / AC-004, AC-007, AC-008, AC-014, AC-015, AC-018 | 直接なし | 実会話・AI失敗／再試行・セッション境界 | P1 |
| AI-010 | SCR-008, SCR-013, SCR-014, SCR-018, SCR-019, SCR-026 / AC-004, AC-007, AC-008, AC-014, AC-015, AC-018 | 直接なし | 実会話・AI失敗／再試行・セッション境界 | P1 |
| VIS-001 | SCR-003, SCR-005 / AC-002, AC-011 | 直接なし | 両テーマの描画・遷移・サイズ境界 | P1 |
| VIS-002 | SCR-003, SCR-005 / AC-011, AC-012 | 決定的な星座レイアウトの一部 | 実画面の折線、タップ・密集時描画 | P1 |
| VIS-003 | SCR-011 / AC-010 | GrowthMoment種類とモデル出力 | 両テーマ描画・実機演出 | P1 |
| VIS-004 | SCR-005 / AC-011, AC-012 | 直接なし | 両テーマの描画・遷移・サイズ境界 | P1 |
| VIS-005 | SCR-003, SCR-005 / AC-011, AC-012 | 固定seedと星配置の一部 | スクロール・展開時の実座標と描画 | P1 |
| HIST-001 | SCR-016, SCR-017 / AC-013 | 直接なし | 画面操作・入力／保存・失敗時の挙動 | P1 |
| HIST-002 | SCR-018 / AC-014 | 直接なし | 画面操作・入力／保存・失敗時の挙動 | P1 |
| HIST-003 | SCR-006 / AC-013 | 直接なし | 画面操作・入力／保存・失敗時の挙動 | P1 |
| LETTER-001 | SCR-019, SCR-020 / AC-015 | 生成キーの日単位・scope差の一部 | 配送、未読、保存失敗、生成競合 | P1 |
| FEED-001 | SCR-003, SCR-004 / AC-002, AC-021 | ローカルfeed文言の一部 | 自動画面更新とモデル応答 | P2 |
| FEED-002 | SCR-003, SCR-013 / AC-017 | Greeting時間・文脈の一部 | 実機時計・休止復帰・UI遷移 | P2 |
| FEED-003 | SCR-013, SCR-026, SCR-029 / AC-018 | 直接なし | 生成・保存・未読・時刻境界 | P2 |
| FEED-004 | SCR-007 / AC-017 | 直接なし | 生成・保存・未読・時刻境界 | P2 |
| FEED-005 | SCR-003 / AC-017 | Greeting選択の一部 | 描画・操作・長時間連続運用 | P2 |
| LETTER-002 | SCR-019, SCR-020 / AC-015 | 直接なし | 生成・保存・未読・時刻境界 | P2 |
| THEME-001 | SCR-023 / AC-016 | 隔離UserDefaultsの保存・resolve・切替とworld不変 | 実アプリ再起動・両方向切替UI | P1 |
| THEME-002 | SCR-003, SCR-005, SCR-008, SCR-013, SCR-016, SCR-019, SCR-021, SCR-023 / AC-016, AC-021 | 直接なし | 両テーマの描画・遷移・サイズ境界 | P1 |
| THEME-003 | SCR-001, SCR-002, SCR-003, SCR-004, SCR-005, SCR-006, SCR-007, SCR-008, SCR-009, SCR-010, SCR-011, SCR-012, SCR-013, SCR-014, SCR-015, SCR-016, SCR-017, SCR-018, SCR-019, SCR-020, SCR-021, SCR-022, SCR-023, SCR-024, SCR-025, SCR-026, SCR-027, SCR-028, SCR-029, SCR-030 / AC-016, AC-021 | 直接なし | 両テーマの描画・遷移・サイズ境界 | P1 |
| SET-001 | SCR-021, SCR-022, SCR-026, SCR-027 / AC-018, AC-021 | 直接なし | 実画面・例外・環境差 | P2 |
| SET-002 | SCR-024, SCR-025 / AC-001, AC-021 | 直接なし | 実画面・例外・環境差 | P2 |
| DEMO-001 | SCR-028 / AC-019 | 全scenario seedの決定性・参照・レベルの一部 | アプリ画面でのロード・reset | P1 |
| DEMO-002 | SCR-028 / AC-020 | 一時ディレクトリworld保存の名前空間隔離 | 実アプリの全store・通知・並行処理 | P1 |
| DEMO-003 | SCR-028 / AC-019 | seed状態とレベルアップ条件 | 実際の保存、演出、Exhibition再起動 | P1 |
| DEMO-004 | SCR-028 / AC-019 | 直接なし | 保存・読み直し・異常データ境界 | P1 |
| TECH-001 | — / — | 直接なし | 実画面・例外・環境差 | P2 |
| TECH-002 | SCR-009, SCR-010, SCR-026, SCR-030 / AC-003, AC-018, AC-021 | 直接なし | 実画面・例外・環境差 | P2 |
| TECH-003 | — / — | 直接なし | 実画面・例外・環境差 | P2 |
| TECH-004 | — / — | 直接なし | 実画面・例外・環境差 | P2 |
| STATUS-001 | — / — | 直接なし | 実画面・例外・環境差 | P2 |
| STATUS-002 | — / — | 直接なし | 実画面・例外・環境差 | P2 |

## 実行方法と結果

いずれも repository root で実行。生成物は `/tmp`、一時 store はテストが管理するディレクトリで、正式ユーザーデータを使用していない。

```sh
xcrun swiftc -module-cache-path /tmp/grow-audit-cache1 Grow/Models/GrowthWorld.swift Tests/Phase1WorldTests.swift -o /tmp/grow-audit-world && /tmp/grow-audit-world
xcrun swiftc -module-cache-path /tmp/grow-audit-cache2 Grow/Models/GrowthWorld.swift Grow/Models/WorldVisualStyle.swift Tests/WorldVisualStyleTests.swift -o /tmp/grow-audit-style && /tmp/grow-audit-style
xcrun swiftc -module-cache-path /tmp/grow-audit-cache3 Grow/Models/GrowthWorld.swift Grow/Models/ConstellationLayout.swift Tests/ConstellationLayoutTests.swift -o /tmp/grow-audit-stars && /tmp/grow-audit-stars
xcrun swiftc -module-cache-path /tmp/grow-audit-cache4 Grow/Models/GrowthWorld.swift Grow/Models/MimoGreeting.swift Tests/MimoGreetingTests.swift -o /tmp/grow-audit-greeting && /tmp/grow-audit-greeting
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer sh Tests/run-ai-diagnostics-tests.sh
```

5 コマンドとも exit 0 / PASS。AI diagnostics は `GrowthOrganizer.swift` 冒頭の診断部分を切り出したテストであり、モデル呼出し全体ではない。コンパイラ警告は存在した。Phase1 は seed、保存、成長・照合・ローカル文言等の一部を `precondition` で検証し、画面・AI 全体の受入試験ではない。

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Grow.xcodeproj -scheme Grow -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/grow-audit-build CODE_SIGNING_ALLOWED=NO PRODUCT_BUNDLE_IDENTIFIER=com.yuzu.Grow.audit build
```

sandbox 内では CoreSimulatorService 接続不可により失敗、権限付きで同コマンドを再実行し `BUILD SUCCEEDED`。コンパイルのみでインストール・UI操作はしていない。Release／Exhibition build、テスト実機、音声権限／拒否、通知配信、Foundation Models live、UI・長時間性能計測は未実施。coverage instrumentation も未実行。`Tests/run-foundation-live-tests.py` は存在するが本監査では未実行。

## AUDIT-TEST-001 — UI・実機・障害注入の回帰不足

- 状態：Confirmed（本監査で確認した test suite の範囲）。優先度／重大度：P1／高。
- 根拠：`Tests/Phase1WorldTests.swift`、`Tests/WorldVisualStyleTests.swift`、`Tests/ConstellationLayoutTests.swift`、`Tests/MimoGreetingTests.swift`、`Tests/run-ai-diagnostics-tests.sh` は主に独立実行の assertion。画面の実体験や実機AI成功を証明しない。
- 影響：テーマ、複数保存失敗、データ復旧、権限拒否、会話復帰、Demo／通知の相互作用の回帰を見逃し得る。
- 提案：隔離Demoで XCTest UI smoke（両テーマ遷移・再起動・開閉・確認）、ストレージ／権限／時刻の障害注入、対応iPhoneでAI・音声・通知を別々に記録。変更リスク：時刻と非同期によるフレーク、テストデータの取り違え。便益：実操作と例外経路の再現性。回帰：本表 P1 の正常・異常・境界、実データ非使用を確認。

## AUDIT-TEST-002 — 自動カバレッジ計測が未確認

- 状態：Needs Verification。優先度／重大度：P2／中。
- 根拠：`Tests/` の CLI harness と本監査の build は coverage を出力しない。CI の外部設定の有無は未調査。
- 影響：実行行／分岐の定量的な欠落を判断できない。
- 提案：既存フローを壊さずテストターゲット／CI の存在を確認し、必要なら coverage を任意取得する。変更リスク：ビルド構成追加・数字の誤読。便益：未到達分岐の可視化。回帰：Debug／Release build と既存 harness、テスト対象の確認。

## AUDIT-TEST-003 — モデル live harness と実呼出しとの差分

- 状態：Potential。優先度／重大度：P3／低。
- 根拠：`Tests/run-foundation-live-tests.py`、`Tests/FoundationModelsLiveTests.swift` は独立実行用であり、アプリ全体の実行経路ではない。今回未実行。
- 影響：別環境の生成成功を製品の全処理成功と取り違える可能性。
- 提案：harness と製品の prompt/schema を比較し、それぞれの対象を記録する。変更リスク：モデル版・OS差で不安定。便益：結果の適用範囲を誤解しない。回帰：実機の Quick Record／Mimo と harness を別々に記録。
