# ver7 Phase 1D 最終回帰検証

## 対象と判定の範囲

2026-12-09、開始時の branch は `ver7`、HEAD は `8668aff8e8ce0e08d1822a129a5ab23eb60f3b31`。開始時には Phase 1C の Chat 修復・テスト・報告の未コミット変更が存在した。本書と最終コードは同一 commit に含める。検証時に実機の正式データを読み書きしていない。

未コミット状態で検証した主要ファイルの SHA-256：`Grow/App/GrowAppState.swift` は `08ebd5d7178411ab33fdedef24e98726f49475e5be9dbb1d391d5c76e70a3710`、`Grow/Features/Map/ReflectionChatView.swift` は `61aa803f39d7c05518336fb311df3788cfc5dcc7be80385d82f62d5674736981`、`GrowUITests/GrowSmokeTests.swift` は `7305d48f142aedc7abf6e7edf8b1a77bf898213b8ea728d2d8aeb9c9827c4dc5`。同一 commit 内の全文は Git で参照する。

Phase 1 の自動化受入と実機受入は分けて判定する。実機 Foundation Models、音声、通知、権限、署名済みデバイス版の確認は **Not run**。Mock AI と Mac 合成 live harness は実機品質を保証しない。

## 修復と ver6 との差分

- `AUDIT-DATA-001`：特定名の自動置換を除去し、ユーザー名を保持。
- `AUDIT-DATA-002`：Profile／Letter／Chat の読取不能データを保護。明示再読込・必要時の破棄確認を追加し、Chat では保存失敗時の入力消失を防止。
- `AUDIT-MOCK-001`：複数候補のクリック阻害と操作領域を修正。
- `AUDIT-MOCK-002`：Mimo の古い非同期処理による上書きを防止。キャンセルだけでなく request／revision／保存時の revision を確認。
- `AUDIT-TEST-001`：テスト用 AI／storage／時刻の注入と独立 UI target を追加。自動化の基礎は整備したが、同項目の実機 AI は未実施。UI 差分には上記保護ダイアログ、候補のタップ領域、accessibility 属性がある。これらを「UI 変更なし」とは扱わない。
- `git diff ver6 -- Grow/Models/GrowthWorld.swift` では追加は `ProtectedDefaults` のみであり、Energy／Level 実装の差分は確認されない。既存 user data を移行・削除する操作は本検証で行っていない。全入力・全端末での完全な同一挙動までは保証しない。
- `ver6` 以降の 4 commit と開始時の未コミット差分を対象に、App／Model／View／Test／project 設定および資料の差分を点検した。上記の承認済み保護・候補操作・テスト基盤以外に、意図しない成長アルゴリズム・素材・仕様変更は確認されなかった。`ReflectionChatDay.revision` の追加は古い値がない場合も読み込める optional フィールドであり、旧 schema の fixture を検査済み。静的差分確認はすべての実行経路を証明しない。

## CLI／合成モデル

| テスト | 実行と結果 |
|---|---|
| Phase1World、ConstellationLayout、WorldVisualStyle、MimoGreeting | 各 Swift ソースを `xcrun swiftc` で独立コンパイルし PASS |
| `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer sh Tests/run-ai-diagnostics-tests.sh` | PASS。既存の到達不能コード警告あり |
| `sh Tests/run-protected-recovery-tests.sh` | PASS |
| `sh Tests/run-reflection-chat-store-tests.sh` | PASS |
| `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer python3 Tests/run-foundation-live-tests.py` | **FAIL 1**。Mac の合成入力で最後の会話回想が支払調査を含まず `MIMO memory response needs review`。同一話題の生出力も2候補。`/tmp/grow-1d-foundation-live.log`。モデルの非決定性と harness／iPhone 実経路の差に注意 |

```sh
xcrun swiftc -module-cache-path /tmp/grow-1d-cache-world Grow/Models/GrowthWorld.swift Tests/Phase1WorldTests.swift -o /tmp/grow-1d-world && /tmp/grow-1d-world
xcrun swiftc -module-cache-path /tmp/grow-1d-cache-layout Grow/Models/GrowthWorld.swift Grow/Models/ConstellationLayout.swift Tests/ConstellationLayoutTests.swift -o /tmp/grow-1d-layout && /tmp/grow-1d-layout
xcrun swiftc -module-cache-path /tmp/grow-1d-cache-style Grow/Models/GrowthWorld.swift Grow/Models/WorldVisualStyle.swift Tests/WorldVisualStyleTests.swift -o /tmp/grow-1d-style && /tmp/grow-1d-style
xcrun swiftc -module-cache-path /tmp/grow-1d-cache-greeting Grow/Models/GrowthWorld.swift Grow/Models/MimoGreeting.swift Tests/MimoGreetingTests.swift -o /tmp/grow-1d-greeting && /tmp/grow-1d-greeting
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer sh Tests/run-ai-diagnostics-tests.sh
sh Tests/run-protected-recovery-tests.sh
sh Tests/run-reflection-chat-store-tests.sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer python3 Tests/run-foundation-live-tests.py
```

## UI、Build、製品バイナリ検査

Debug、Release、Exhibition はいずれも Simulator build に成功。`xcodebuild -project Grow.xcodeproj -scheme Grow -configuration <DebugまたはRelease> -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/grow-1d-<構成> CODE_SIGNING_ALLOWED=NO build`、Exhibition は Release に `-xcconfig Config/Exhibition.xcconfig` を指定。AppIntents metadata extraction skipped 警告あり。Release の Bundle ID は `com.yuzu.Grow`、Exhibition は `com.yuzu.Grow.Exhibition`。

`#if DEBUG`、isolated Bundle ID と環境引数の条件をコードで確認し、Release／Exhibition の実 executable に `GROW_UI_AI`、`GROW_UI_RECOVERY`、`fixture.breakChat`、`uitest.world.snapshot`、Mock 応答の各文字列がないことと、アプリ bundle に UITest bundle がないことを確認。これは指定した文字列・ファイルの検査であり、任意の全テスト情報が存在しないことの形式的証明ではない。Debug build は開発ツールのコードを含むが、テスト fixture と Mock 設定は `com.yuzu.Grow.uitest` に限定される。正式 Release と Exhibition は DEBUG ではない。

全 UI suite は iPhone 17／iOS 26.5 の独立した一時 Simulator と `com.yuzu.Grow.uitest` で実行し、**23 tests／0 failures／TEST SUCCEEDED**。内訳は Mock AI E2E 13、Profile／Letter／Chat 復旧 5、両テーマと画面遷移等の smoke 5。結果 bundle は `/tmp/grow-1d-ui-results.xcresult`、ログは `/tmp/grow-1d-ui.log`。一時 Simulator は実行後に削除。テスト対象の自動化構成は本番 Bundle と別コンテナであり、正式ユーザーデータは使用していない。

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Grow.xcodeproj -scheme Grow-Isolated-UI -destination 'platform=iOS Simulator,id=<一時Simulator>' -derivedDataPath /tmp/grow-1d-ui CODE_SIGNING_ALLOWED=NO SWIFT_EMIT_LOC_STRINGS=NO -parallel-testing-enabled NO -resultBundlePath /tmp/grow-1d-ui-results.xcresult test
```

自動化結果の判定：CLI の通常／保存テスト 7 組と UI 23 件、3 構成の Simulator build は PASS。ただし Foundation Models の Mac 合成 live test は FAIL であり、実機の AI／音声／通知は未実施である。このため **Phase 1 の保護・Mock 回帰は完了、実モデルを含む全自動試験および実機受入は未完了** とする。

## 残課題と実機チェック

- `AUDIT-AI-001`（同一話題の候補分割）と `AUDIT-AI-002`（会話回想不足）は未解決。今回 Prompt、モデル設定、assertion を変更していない。
- `UserDefaults.set` はディスクへの書き込み完了を同期的に保証しない。未送信 Chat 草稿はメモリ上の一時データで、画面終了や強制終了をまたぐ保持は保証しない。
- 独立端末検証は、署名と Provisioning が許す別 Bundle ID（例 `com.yuzu.Grow.phase1d.manual`）の Debug build を使う。Xcode の対象 Build Setting `GROW_APP_BUNDLE_ID` を一時 override し、既存の `com.yuzu.Grow` を上書きしない。署名の可否は Apple Developer 設定に依存し、未実行。独立コンテナには正式データが自動コピーされない。
- 実機チェック：1. AI 利用可否／Quick Record の整理・保存、2. Mimo の複数ターン・まとめと `AUDIT-AI-001/002`、3. マイクと音声権限拒否／許可、4. 8:00 通知の権限・配信、5. 両テーマ切替と再起動、6. Demo／通常の分離。各項目 **Not run**。
