# Phase 1 データ保護の作業記録

> Phase 1D の最新の全回帰結果と実機チェックは [最終回帰報告](09_Phase1_Final_Regression.md) を参照。以下は各段階の実施履歴である。

2026-12-08。基準は ver6 `bb96d29c66a3462d6b0dd919baed67e55b3bc546`、開始時 worktree は clean。ver7 の未コミット変更として実施。

- AUDIT-DATA-001：名前による置換分岐を削除。既に保存されたデータの遡及変更はしない。
- AUDIT-DATA-002：UserDefaults の absent／型不一致／decode 失敗を区別する共通読み込みと、既存値が読めない場合の上書き防止を追加。起動・モード切替時に警告、保存失敗時も警告する。World JSON の既存保護は維持。
- 限界：UserDefaults の set は永続化失敗を同期的に報告しない。復元専用 UI・バックアップ取出し機能は未実装。保護された値は自動削除しない。メモリ上の仮データは保存成功を意味しない。旧schema互換性と同時書き込みの実機確認は未実施。
- AUDIT-TEST-001：一時 UserDefaults suite に absent、空、損壊データ、型不一致、再オープン、名前保持の検査を追加。AI response／時計注入と UI smoke の整備は未完了。実機AI、音声、通知は未検証。

## 検証結果

- Debug／Release／Exhibition（`Config/Exhibition.xcconfig`）Simulator build：成功。インストールなし。Debug の初回 sandbox build は CoreSimulator 接続制限で失敗、権限付き再実行が成功。3 build とも AppIntents.framework 非依存のため metadata extraction skipped 警告。
- `Tests/Phase1WorldTests.swift`：既存テストと隔離 UserDefaults の追加検査が PASS。旧schema検査は簡易fixtureであり、全 production schema の互換性を証明しない。
- `WorldVisualStyleTests`、`ConstellationLayoutTests`、`MimoGreetingTests`、`run-ai-diagnostics-tests.sh`：PASS。後者に既存の never-executed 警告。
- 実画面 UI smoke、AI／clock 注入、実機 AI、音声、通知、実データの復旧・永続化失敗：Not run／未実装。実モデル live harness は未実行。Coverage 数値は取得していない。
- 複数候補保存の仕様、Energy、Mimo prompt、星図は変更していない。

## 追加作業（2026-12-08）

- `ProtectedDefaults.Storage` に読み書きクロージャを注入し、読み込み例外・書き込み例外・再試行と元値保全を分離した `Phase1WorldTests` で検査した。既定の UserDefaults adapter は `set` の返却時点で実際のディスク書込み成功を確認できない。
- 読めない Profile／Letter は書込みを停止し、明示的な「再読み込み」で読めた場合に読み直す。Chat の読込み／保存エラー後は当該画面での書込みを止め、再読み込み後に画面を開き直す。元値の自動削除はしない。再読み込みにより、一時的な未保存内容が置き換わる場合がある。
- Debug 限定で Quick Record／Mimo 整理及び Mimo 応答に注入クロージャを追加。通常値は nil、Release には存在しない。単一／複数候補は `OrganizedGrowth`、失敗は throw で注入できる。実アプリのテストターゲットからの使用およびタイムアウト・再試行の end-to-end 検証は未実行。
- 日付注入は `GrowAppState` の日付キーと morning 計算に追加。Greeting の `date` 引数と Letter の範囲計算の `anchor` 引数は既存の仕組み。全アプリの時計が統一されたわけではない。
- `Tests/AIExecutionDiagnosticsTests.swift:61` の warning は、絶対に戻らない `preconditionFailure` をテストクロージャの本文に使用するためコンパイラが後続を到達不能とみなすもの。背景処理が実行された場合にテストを失敗させる既存意図があり、本フェーズでは変更していない。

### 未完了／Not run

独立 UI test target と isolation launch 構成は未整備。Island／Constellation 双方向操作、全画面遷移、Skill／Evidence 開閉、Quick Record／Mimo の Mock AI を通す UI smoke、アプリ再起動・Demo 切替の end-to-end は未実行。旧 schema は簡易 fixture と既存モデル試験のみで、Profile／Letter／Chat の全旧版 archive は未検証。ユーザーへの警告と再試行の実画面、実機の保護・復旧も未検証。Mock 注入と時刻注入の実 UI 接続試験、timeout を含む AI 注入試験も未実施。コードカバレッジ未取得。

### 実機の手動確認手順（未実施）

1. テスト専用データまたは展示専用環境で両テーマを往復し再起動、World・領域詳細・Home・Calendar・History・Letter・Settings と Skill／Evidence 開閉を確認する。
2. テスト用の別 bundle／ストアで文字 Quick Record、既存 Skill 選択、候補確認・保存・再起動を確認する。通常データを消去しない。
3. 対応 iPhone で Mimo の会話、まとめ、失敗後の再試行を確認し、Mock 結果と実モデル結果を分けて記録する。
4. マイク権限許可／拒否、録音・変換・再試行を確認する。通知はテスト端末の許可・予約状況を確認して 8:00 前後の配信を確認する。
5. 壊れたデータの再現は必ず分離されたテストストアで行い、警告、上書き拒否、元値の保持と復元後の明示的な再読込みを確認する。正式ユーザーデータを故意に破損させない。

### 追加の実行結果（2026-12-08）

現行変更後の Debug／Release／Exhibition Simulator build は各 `BUILD SUCCEEDED`。全5組の既存 CLI テストおよび追加した storage 読取・書込み故障／retry 試験は PASS。実機 UI 試験と Mock AI の end-to-end 試験は依然 Not run。

`Tests/run-foundation-live-tests.py` を合成入力で実行。sandbox 内は FoundationModels macro plugin の起動に失敗、権限付き再実行ではモデル実行まで進んだが **FAIL (1 case)**：同一 Mimo 話題の入力に対し 2 候補を返し、同一行動を1候補とする assertion に不一致。これは macOS の独立 harness の実測であり、iPhone 製品経路の成否ではない。AI prompt と整理ルールの変更は本フェーズ対象外のため修正していない。以前の「live harness 未実行」の記述はこの追補により更新する。

## AUDIT-AI-001 同一 Mimo 話題の候補分割

- 状態：実行済みの macOS Foundation Models 合成 harness で再現。iPhone の製品経路は未確認。
- 入力：`今日は2時間楽天ペイオンラインとau PAYネット決済について調査しました。\n主に決済フローの違いを調べました。`
- 期待：同じ調査を補足した一つの行動として1候補。
- 実際：決済サービスの調査と決済フローの違いの調査の2候補。`Tests/FoundationModelsLiveTests.swift` の `mimo-topic` assertion が FAIL（2026-12-08）。
- 影響：同一行動の重複記録の可能性。モデルの非決定性と harness／アプリ経路の差がある。
- 次段階：製品の入力境界・正規化・重複判定を実機と合成テストで調査する。Phase 1 では Prompt、モデル、整理規則、assertion を変更しない。

## AUDIT-AI-002 Mimo 会話の回想不足

- 状態：2026-12-08 の macOS Foundation Models 合成 live harness で FAIL。iPhone 製品経路の再現は未確認。AUDIT-AI-001 とは別件。
- 再現入力：挨拶後、「今日は2時間楽天ペイオンラインとau PAYネット決済について調査しました」「主に決済フローの違いを調べました」「明日はAPI仕様について調べたいです」と伝え、最後に「私が話したことを覚えている？」と尋ねる。
- 期待：決済調査と明日の API 仕様調査の両方を本人の発言として簡潔に回想する。
- 実際：第5ターンの生出力は「『はい』と覚えています。」、validation は `incompleteRecall`。ハーネスが `MIMO memory response needs review` と `FAIL (1 cases)` を記録した（`/tmp/grow-bugfix-live.log`、永続証跡ではない）。
- 留保：同実行のモデル出力と入力は合成テストであり、実機の会話品質を保証しない。Phase 1C では Prompt、モデル設定、assertion を変更せず、live test の再実行も行っていない。

## Phase 1 収尾の確認（2026-12-08）

- `GrowUITests` target、`Grow-Isolated-UI` scheme、`UIAutomation` configuration を追加。対象アプリ Bundle ID は `com.yuzu.Grow.uitest`、runner は `com.yuzu.Grow.UITests`。専用の一時 Simulator を作成して起動テストを実行し、終了後に削除。正式 App の削除・初期化は行っていない。
- `GrowSmokeTests.testIsolatedAppLaunches` は PASS。**これは起動だけのテスト**で、要求されたテーマ往復・再起動、World／各画面遷移、Skill／Evidence、Quick Record、Mimo、Demo 操作の自動化ではない。Mock AI の単数／複数、failure／timeout／retry、二重送信、退出・Demo切替も未実行。Phase 1 終了条件は未達。
- 読み込み失敗中に保存を試した Profile／Letter の一時変更は、再読み込みや Demo 切替で黙って置換しないよう保護した。未保存変更が残る間は再読み込み／切替を拒否する。復元後の変更の統合・破棄の選択 UI は未実装のため、この状態から安全に操作を再開する方法は未完成。アプリ終了時の一時変更の永続保持は保証しない。
- Git commit `7089b47` の `ReflectionChatMessage`／`ReflectionChatDay` を確認。現行で追加された `evidenceID`／pending 系は optional だが、当該実 schema fixture を使用した本番型へのデコード自動試験は未作成。旧データ互換性を検証済みとはしない。
- 既存 CLI 5組 PASS。Foundation Models 合成 live harness は前回 `AUDIT-AI-001` の FAIL であり、Prompt・判定・テスト assertion は変更していない。真機 AI・音声・通知 Not run。

## Phase 1A ページ UI Smoke（2026-12-08）

`Grow-Isolated-UI`／`UIAutomation`、App ID `com.yuzu.Grow.uitest`、iPhone 17・iOS 26.5 の一時 Simulator を使用。`--ui-demo-fixture` は DEBUG かつ当該 Bundle ID に限定し、固定日時の Growing World と当該コンテナ内の独立した通常モードの marker world を用意する。テスト終了時に作成した Simulator を削除。正式 Bundle／実ユーザーデータにはアクセスしない。実 AI・音声・通知は利用しない。前節の「起動だけ」は本節の実行によって更新する。

| 範囲／テスト名 | Expected Result | Actual Result | 結果 |
|---|---|---|---|
| World／`testWorldAndIslandCalendar` | Home、学び、手紙、入力欄を表示 | 各要素を検出 | PASS |
| 両テーマ／`testThemeRoundTripAndRestart` | Island → Constellation → Island の選択が切り替わる | 両選択の selected 状態を確認 | PASS |
| 再起動／同上 | Constellation 選択がアプリ再起動後も残る | 再起動後 selected を確認 | PASS |
| 领域詳細／`testWorldAndIslandCalendar` | 学びを開いて追加入口を表示し、戻ると World に戻る | 追加入口・World の Home と学びを確認 | PASS |
| Skill／Evidence／`testSkillAndEvidenceDisclosure` | Skill と記録の展開／収起と本文表示が連動する | 値の変化と本文の表示を確認 | PASS（Island） |
| 领域 Calendar／`testWorldAndIslandCalendar` | Calendar を開き閉じると詳細に戻る | 閉じる操作後に詳細の追加入口を確認 | PASS |
| Home／`testHomeDestinationsAndReturns` | World から Home へ入り4入口を表示 | Home の設定入口を確認 | PASS |
| Home 履歴／同上 | 履歴へ遷移、絞り込みを表示し Home に戻る | segmented control と戻り先を確認 | PASS |
| Home 手紙／同上 | 未読を閉じて Home に戻る | 未読処理後に Home の設定入口を確認 | PASS |
| Home Mimo／同上 | 対話画面と送信入口を表示し閉じる | 対話 title・送信と戻り先を確認 | PASS（AI 推論なし） |
| Home Settings／同上 | 設定とスタイル入口を表示し Home に戻る | 該当ボタンと戻り先を確認 | PASS |
| Demo／`testDemoSwitchAndReset` | Growing World → New World 切替、Reset、通常モード切替で隔離を維持 | 空の足跡数、学び削除後の Reset 復元、隔離した通常モードの marker を確認 | PASS |
| データ共有／`testThemeRoundTripAndRestart` | 同一 Skill の名前・表示された集計値が両テーマで一致し、往復後も残る | Island、Constellation、Island の同一 Skill のラベルを比較 | PASS（全レコードの完全比較ではない） |

第一・第二試行は未読手紙の自動表示と Picker のアクセシビリティ型をテスト側で誤認し FAIL、第三試行は XCTest API の型誤りで compile FAIL。テスト側の操作／識別子を修正し、第四試行は5テスト PASS。追加の跨テーマ比較と削除後 Reset の復元確認は、それぞれ独立した `-only-testing` 実行で PASS。テスト対象の業務仕様は変更していない。Xcode の AppIntents metadata extraction skipped 警告は残る。別途 Mock AI E2E、実機 AI／音声／通知は本ラウンドの対象外・未実行。

再実行コマンド（`<UDID>` は本用途に新規作成した iPhone 17 / iOS 26.5 Simulator）：

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Grow.xcodeproj -scheme Grow-Isolated-UI -destination 'platform=iOS Simulator,id=<UDID>' -derivedDataPath /tmp/grow-ver7-ui CODE_SIGNING_ALLOWED=NO SWIFT_EMIT_LOC_STRINGS=NO test
```

実行結果：全5テスト PASS（`/tmp/grow-phase1a-results4.xcresult`）。同一 Skill の両テーマ比較 PASS（`/tmp/grow-phase1a-theme.xcresult`）、Demo 島の削除後 Reset 復元と隔離通常データの維持 PASS（`/tmp/grow-phase1a-reset.xcresult`）。後者2つは追加した断言を `-only-testing` で各々実行。UIAutomation のテスト fixture と識別子は通常の正式アプリの画面・保存処理を変更しない。

## Phase 1B Mock AI E2E（2026-12-08）

`Grow-Isolated-UI`／UIAutomation、`com.yuzu.Grow.uitest`、iPhone 17 / iOS 26.5 の一時 Simulator と固定 Demo fixture を使用。`GROW_UI_AI` を受け取る注入は DEBUG かつ専用 Bundle ID に限定し、既存 `organizeOverride`／`mimoReplyOverride` を使用。実 Foundation Models は呼ばない。テスト専用 accessibility snapshot は実際の `GrowthWorld`／`ReflectionChatStore` から件数・ID・Skill 関連を読み、専用 Bundle にのみ表示する。結果 bundle は `/tmp/grow-phase1b-final.xcresult`、`/tmp/grow-phase1b-counts.xcresult`、`/tmp/grow-phase1b-compare.xcresult`、`/tmp/grow-phase1b-summary3.xcresult`。試験用 Simulator は各終了時に削除。

| テスト | Expected Result | Actual Result | 状態 |
|---|---|---|---|
| Quick 単候補・重複 `testQuickSingleAndSameIDDedupIsland` | 確認と Growth Moment、二重タップ／同 ID 再保存で1件だけ増え、既存 Skill を参照 | 実 Evidence 数 +1、ID とサービスデザインの関連、同 ID 再保存後の値不変 | PASS |
| Quick 複数候補 `testQuickMultiCandidatesConstellation` | 候補切替、編集、2件保存と各 Skill 関連 | 有効な「次の候補」をタップ後も 1 / 2 のまま、10秒以内に 2 / 2 が現れず。編集・2件保存の assertion には未到達 | FAIL／後続 Not run |
| Quick 複数候補 `testQuickMultiNavigationIsland` | 島テーマでも2番目に切り替わる | 有効な「次の候補」タップ後に 2 / 2 が現れない | FAIL |
| Quick `testQuickUnavailableAndInvalid` | 不可用・validation 失敗で入力保護、retry 後も保存なし | 各エラーと再試行後の mock Evidence 0 を確認 | PASS |
| Quick `testQuickFailureAndTimeoutRetry` | 例外／注入 timeout の次の retry で確認・保存 | 両ケースで保存し mock Evidence 1 | PASS |
| Mimo `testMimoReplyHistoryAndSummaryConstellation` | 応答、閉じて再開、まとめ、確認・保存 | 会話を再表示し Evidence 数 +1、既存 Skill ID 関連 | PASS |
| Mimo `testMimoFailureAndTimeoutRetry` | 応答・まとめで例外／注入 timeout の後 retry、重複送信しない | 各エラー後に retry が成功、入力は1回、まとめ確認まで到達 | PASS |
| Mimo `testMimoUnavailableAndInvalid` | 不可用／空応答でユーザーメッセージを保ち retry | どちらもエラー維持、ユーザー文は1回 | PASS |
| Mimo `testMimoExitReenterWhileReplyPending` | 応答待ち中の退出・再入場後、後続メッセージを残す | 新旧ユーザー文と重複なしを確認 | PASS（このタイミングのみ） |
| Mimo `testMimoPendingReplyDoesNotCrossDemoSwitch` | 旧 scenario の遅延応答が新 scenario の会話に混入しない | 切替後、遅延完了まで待って旧会話・返答が現れない | PASS |
| Mimo `testMimoPendingSummaryDoesNotOverwriteReenteredChat` | まとめ待ち中に退出し再入場して送った新メッセージが再起動後も残る | 新メッセージ送信を確認後、旧タスク完了を待ち再起動すると保存済み chat の対象メッセージ数 0 | FAIL |

注入 timeout は制御された timeout エラーを返すテストであり、実際の60秒タイマーや Foundation Models 品質の検証ではない。単一・複数 Mock はモデルの構造化出力 validator を通さず、アプリの確認・保存フローを検査する。真機 AI／音声／通知は Not run。Phase 1A の画面 smoke を本ラウンドで再実行していない。

### AUDIT-MOCK-001：複数候補の次候補を開けない

- 再現：World から2候補 Mock を受け取り、1 / 2 の有効な「次の候補」をタップ。両テーマで2 / 2 への遷移を待っても起きない。XCTest が検出した control は enabled、候補1の画面が残った。
- 根拠：[candidateNavigation](../../Grow/Features/Map/WorldView.swift#L2049)、[moveCandidate](../../Grow/Features/Map/WorldView.swift#L2126)。イベントの hit testing／原因は未確定。`AUDIT-AI-001` のモデル出力重複とは別件。
- 影響：2件目の編集確認と保存の E2E を検証できない。複数候補の選択・保存仕様は変更しない。

### AUDIT-MOCK-002：退出後のまとめタスクが新しい会話を上書きする可能性

- 再現：15秒遅延のまとめを開始→画面を閉じる→再入場し新メッセージ送信→旧まとめ完了を待つ→アプリ再起動。新メッセージは送信直後 UI に存在したが、再起動後に実際の chat store を読む test snapshot では 0 件。再入場時に現れるまとめ確認を閉じた後も UI 上に存在しなかった。
- 根拠：[onDisappear](../../Grow/Features/Map/ReflectionChatView.swift#L246) では summary task を cancel せず、[summaryTask](../../Grow/Features/Map/ReflectionChatView.swift#L653) が古い view state を使って [persist](../../Grow/Features/Map/ReflectionChatView.swift#L711) し、[ReflectionChatStore.save](../../Grow/Features/Map/ReflectionChatView.swift#L51) は当日全体を置換する。隔離 Mock／Simulator で再現、実機は未確認。
- 影響：同じ日付・scenario の新しい会話を失う危険。データ保護に直結するため優先調査が必要。本ラウンドでは修正しない。

## ver7 Phase 1B 不具合修復・回帰（2026-12-08）

前記の AUDIT-MOCK-001／002 の FAIL は修正前の履歴として保持する。基準 commit は `5776f5f9df73f314b61759e8432ed92835806156`、着手時 worktree clean。本節はその後の未コミット変更を対象とする。

### AUDIT-MOCK-002：旧タスクと保存競合

- 原因：画面退出後もまとめ／応答 Task が生存し、当時の View State にある1日分の会話を、更新後の同じ日の会話に対して全体置換していた。Demo epoch のみでは同じ scenario の再入場・日付変更を識別できなかった。
- 修正：[ReflectionChatView](../../Grow/Features/Map/ReflectionChatView.swift) の退出・日付選択で Task の cancel と request ID／session revision 無効化を行い、結果適用前に日付・context revision・scenario・epoch を再確認する。保存側でも main actor 上で日単位の `revision` を比較し、不一致を拒否する。revision のない旧データは 0 として読む。保存競合は通知し古い snapshot を書かない。自動マージは行わず、競合した View の未保存入力を永続化する機構はない。
- 検証：旧来失敗していた再入場・再起動の persisted chat 検査、日付切替、Demo 切替／Reset、retry、旧データ decode、日単位 revision の競合、壊れた chat の非破壊を実施。キャンセルを無視して遅れて返る Mock にも結果適用チェックを実施。実機とプロセス外の同時書込みは未検証。UserDefaults のディスク書込み成否を同期的に保証しない。

### AUDIT-MOCK-001：候補ナビゲーションの hit testing

- 原因の確認：失敗時には「次の候補」が enabled で見えていたが、テスト専用の一時イベント計数は 0 で、候補 index の変更処理に到達していなかった。小さな矢印と背後の World 操作領域が重なる hit-testing 上の問題であり、候補データや index の生成ではなかった。どちらのレイヤーが個々のタップを奪ったかは独立に特定していない。
- 修正：[WorldView](../../Grow/Features/Map/WorldView.swift) で整理画面表示中の背後 World の hit testing を無効化し、共通の前後矢印に 44pt の操作領域を設けた。候補選択／保存・Energy の仕様は変えていない。一時イベント計数は削除済み。
- 検証：Island／Constellation の切替、前後移動、第二候補の編集、保存、Evidence +2、既存 Skill 関連の原 assertion を保持して実行。

### CLI と build

既存 Phase1World、WorldVisualStyle、ConstellationLayout、MimoGreeting、AI diagnostics および追加 `Tests/run-reflection-chat-store-tests.sh` は PASS。Debug／Release／Exhibition の Simulator build は PASS。AppIntents metadata extraction skipped と既存 diagnostics の `preconditionFailure` 由来の到達不能警告あり。Mac 合成 `Tests/run-foundation-live-tests.py` は **FAIL 1**：最後の会話記憶応答が期待語を含まない。`mimo-topic` でも2候補が出力され、`AUDIT-AI-001` は継続。これは実機アプリの AI 品質検証ではなく、Prompt・モデル設定・assertion は変更していない。UI・実機 AI／音声／通知の結果は個別に区別する。

### 最終 UI 回帰結果（2026-12-09 JST）

| 対象 | Expected Result | Actual Result | 状態 |
|---|---|---|---|
| Phase 1A `GrowSmokeTests` | World、両テーマ切替・再起動、詳細／Skill／Evidence／Calendar、Home の各遷移、Demo 切替／Reset が維持される | 5件すべて成功 | PASS |
| Phase 1B `GrowMockE2ETests` | 元の失敗 assertion を保持し、Mimo の保存・retry・退出／再入場・日付／Demo 切替／Reset と、Quick の前後候補・編集・保存・件数／Skill・重複防止が成立する | 13件すべて成功。旧まとめの再入場後メッセージは再起動後の chat store でも確認 | PASS |
| キャンセルに非協力的な遅延まとめ | cancel 後もモデルが返す場合に旧結果が会話・選択した日を変更しない | 退出／再起動・別日選択の2件成功 | PASS |
| 日単位 revision／破損保護 | 新しい snapshot を古い revision で上書きできず、別日は独立し旧 schema／不正データを保護 | `Tests/run-reflection-chat-store-tests.sh` 成功 | PASS |
| 実機 AI・音声・通知 | 実端末で別途確認 | 本ラウンドでは実行なし | Not run |

最終コードと修正済み待機 assertion に対する全18件の XCTest UI 結果は `/tmp/grow-verified-regression.xcresult`、`TEST SUCCEEDED`。iPhone 17 / iOS 26.5 の独立 Simulator と `com.yuzu.Grow.uitest` を使用し、生成した Simulator は削除した。直前の並列 smoke では `testDemoSwitchAndReset` が削除直後の同期的 `exists` 判定で1回 FAIL。削除完了まで待つようにした上で同じ「削除される」assertion を維持し、単独再実行および全18件の最終実行は PASS。この失敗をテスト結果から除外せず記録する。

Foundation Models の Mac 合成 live test は前節のとおり FAIL 1 を維持。`AUDIT-AI-001` は未解決であり、Mock UI の PASS は実機モデルの品質を意味しない。

## Phase 1C データ保護と再読み込み（2026-12-09）

基準は `ver7` commit `c2a13ddd25c8da63f281f24bb8a2d82508c852a1`、着手時 worktree clean。本節はその後の未コミット変更を対象とする。Profile／Letter の未保存内容がある状態で再読み込みを選ぶと、破棄確認を表示する。対象全件の読み込みに成功してからメモリを更新し、失敗または欠落時は未保存内容と保護状態を保持する。Chat は再読み込み後に画面を開き直す。データを自動削除・補完しない。

| 試験・期待結果 | 実際 | 結果 |
|---|---|---|
| `sh Tests/run-protected-recovery-tests.sh`：Profile／Letter の破損を上書きせず、未確認・再読込失敗時に編集を保持。全読取成功後のみ反映し再保存 | 実コードから抽出した retry と実型の隔離 harness で成功。`7089b47` で確認した型の旧形式を decode。片方のみ修復しても部分反映せず、missing／Chat破損でも保持 | PASS（harness。アプリ再起動ではない） |
| 同上：Demo 側復旧が別の通常データに影響しない | UUID キーの別 Profile が不変 | PASS（分離 defaults fixture。実機の通常／Demo 切替ではない） |
| `sh Tests/run-reflection-chat-store-tests.sh`：Chat の破損保護、再読込、修復後保存、既存旧schema／revision | 成功 | PASS（CLI、アプリ再起動ではない） |
| `GrowRecoveryUITests/testConfirmedReloadPreservesEditsOnFailureAndRestoresOnSuccess`：確認キャンセル、破損中の確定、修復後確定、保存、アプリ再起動 | 独立 Bundle `com.yuzu.Grow.uitest`、独立 Simulator 上で Profile の各 assertion 成功 | PASS |
| `GrowSmokeTests/testWorldAndIslandCalendar`：World／島／Calendar 遷移 | 同じテスト実行で成功 | PASS |
| `Phase1WorldTests`：既存 world／保存／Energy 等回帰 | 成功 | PASS |
| `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer sh Tests/run-ai-diagnostics-tests.sh` | 成功。既存の到達不能コード警告あり | PASS |
| Letter／Chat の実 UI における破損復旧・再起動、通常／Demo 間の実 UI 復旧 | 今回は実施していない | Not run |
| 実機 AI／音声／通知、実機の UserDefaults ディスク障害 | 今回は実施していない | Not run |

Simulator 試験コマンド：`DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Grow.xcodeproj -scheme Grow-Isolated-UI -destination 'platform=iOS Simulator,id=<一時端末>' -derivedDataPath /tmp/grow-phase1c-ui CODE_SIGNING_ALLOWED=NO SWIFT_EMIT_LOC_STRINGS=NO -only-testing:GrowUITests/GrowRecoveryUITests -only-testing:GrowUITests/GrowSmokeTests/testWorldAndIslandCalendar test`。結果は `/tmp/grow-phase1c-ui-final.log` の `TEST SUCCEEDED`、2 tests / 0 failures。一時端末は試験後に削除。先行する Debug Simulator build も成功した。旧 schema の検証は該当 fixture に限定され、すべての過去形式を保証しない。

判定：保護と確認の実装、および上記の自動検査は完了。Letter／Chat の実 UI 復旧と通常／Demo の実 UI 復旧は未検証のため、Phase 1C の全受入完了とは判定しない。`UserDefaults` は同期ディスク書込み成功を返さず、OS 終了等による永続化失敗を保証できない。`AUDIT-AI-001`／`AUDIT-AI-002` は未解決で Phase 1C の復旧機能とは独立。

## Phase 1C 最終検証（2026-12-09）

基準 `ver7`／`37ba817`、着手時 worktree clean。この追補は当該 commit 後の未コミット変更を対象とする。既存の隔離 Bundle と DEBUG 専用 fixture を拡張し、実際の `GrowAppState`／`ReflectionChatStore`、確認 alert、会話画面と永続データを検査した。通常 App のデータにはアクセスしていない。モード切替はテスト専用ボタンから既存 `switchDataContext` を呼び出しており、設定画面の操作そのものの再検証ではない。

| 試験 | Expected Result | Actual Result | 状態 |
|---|---|---|---|
| `testLetterRecoveryAndModeIsolation` | 破損時に原値と未保存の手紙を保護。取消／失敗時は編集保持・切替拒否。修復後は確認して再読込、保存、通常→Demo→通常、再起動 | 破損・未保存を確認し、取消と再読込失敗で保持。復旧済みと再保存した手紙は通常側に残り Demo 側に現れず、復帰・再起動後も確認 | PASS |
| `testChatRecoveryAndRestart` | 破損時は原値を保持し再読込失敗。復旧後に会話を表示、新規メッセージを保存、再起動・通常→Demo→通常後も保持 | 破損と再読込失敗、外部修復を模した fixture 後の会話復元、Mock AI 会話・新規保存・再起動・両モードの分離を確認 | PASS |
| `testConfirmedReloadPreservesEditsOnFailureAndRestoresOnSuccess` | Profile の確認取消／失敗時に未保存内容を維持し、復旧後に保存・再起動 | 全 assertion 成功 | PASS |
| `sh Tests/run-protected-recovery-tests.sh`／`sh Tests/run-reflection-chat-store-tests.sh` | 実型・既存 Chat Store の破損保護、旧形式、修復後保存と revision 検査 | 両方成功 | PASS |
| 追加探索 `testUnreadableChatKeepsUnsentComposer` | 読取失敗中の Chat で入力を試み、未保存の本文が保持されるか確認 | 初回実行で破損通知を閉じた後、テストは Chat の入力欄に到達できず失敗。送信や入力保持の assertion には未到達。対象 test は安定した検査にできず最終 suite から除外。`/tmp/grow-phase1c-final-tests.log` に初回失敗を記録 | FAIL（手順／製品のいずれが原因か未確定、入力保護 Not run） |

最終 UI 実行は `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Grow.xcodeproj -scheme Grow-Isolated-UI -destination 'platform=iOS Simulator,id=<一時端末>' -derivedDataPath /tmp/grow-phase1c-final CODE_SIGNING_ALLOWED=NO SWIFT_EMIT_LOC_STRINGS=NO -only-testing:GrowUITests/GrowRecoveryUITests -resultBundlePath /tmp/grow-phase1c-final2-results.xcresult test`、iPhone 17／iOS 26.5、3 tests／0 failures、`TEST SUCCEEDED`。一時 Simulator は終了後に削除。既存 AppIntents metadata extraction skipped 警告あり。真機・通知・音声・live AI は本輪未実施。

終了判定：指定の Letter／Chat 復元、保存、再起動、モード間分離と Letter／Profile の未保存変更保護は上記範囲で PASS。一方、Chat 読取失敗中の未保存入力の保護は検査に到達できておらず、Phase 1C の未保存内容を含む全受入を無条件で完了とは判定しない。原因と再現手順を確認した上で Chat の当該境界を別途検証する。`UserDefaults.set` のディスク永続化保証に関する制約、`AUDIT-AI-001`／`AUDIT-AI-002` は引き続き残る。

## Phase 1C Chat 未保存入力の追跡（2026-12-09）

基準は `ver7` commit `8668aff`、着手時 worktree clean。上記の未確定事項を調査した。コード上、読み込み失敗時に入力を禁止する実装はなかった。また、入力後は placeholder が要素識別子として安定しないため、前回の探索では入力欄を正しく追跡できない部分があった。安定した `mimo.composer` 識別子を追加した。

独立 Simulator／専用 Bundle の会話表示中に保存データを破損させると、従来の送信処理は入力欄を先に消してから `persist()` に失敗し、会話画面が閉じた。修正前の `testChatWriteFailurePreservesComposerAndRawData` は FAIL（`/tmp/grow-chat-recovery-before.log`）。これはテスト識別子だけの問題ではなく、未保存入力が失われ得る実際の問題として確認した。

修正後は送信するメッセージを先に保存し、失敗時には追加したメッセージを取り消して入力・写真を維持する。読み込み／保存エラーは Chat 内に表示し、取消・再読込失敗で入力を保持する。再読込では元データを変更せず、既に表示中の会話は revision とデータコンテキストの一致を確認する。不一致時は既存会話を自動上書きしない。復旧後は利用者が改めて送信する。

| 試験・期待 | 結果 | 状態 |
|---|---|---|
| `testInitiallyUnreadableChatDoesNotDiscardInput`：最初から破損した Chat で入力、再読込失敗・取消後も入力維持 | 入力を確認し、失敗した再読込と取消後も同一入力を確認 | PASS |
| `testChatWriteFailurePreservesComposerAndRawData`：会話中に破損、保存失敗・取消・失敗再読込・復旧後の再送と再起動 | 破損値を維持、入力維持、外部復旧を模擬後に送信し再起動後に会話を確認 | PASS |
| `testChatRecoveryAndRestart`：既存会話の修復、保存、再起動、Demo／通常切替 | 既存会話と保存内容を確認 | PASS（修正後の別実行） |
| `testMimoReplyHistoryAndSummaryConstellation`：Mock AI の通常会話とまとめ | 成功 | PASS（修正後の別実行。実機 AI の品質は対象外） |
| `sh Tests/run-reflection-chat-store-tests.sh` | 破損保護・旧 schema・revision 衝突の既存テスト成功 | PASS |

最終の2件は `Grow-Isolated-UI`／iPhone 17・iOS 26.5 の一時 Simulator で実行し、`/tmp/grow-chat-recovery-fix4.xcresult` に 2 tests／0 failures、`TEST SUCCEEDED`。通常会話／既存復旧の2件は `/tmp/grow-chat-recovery-fix2.xcresult` の該当試験が PASS。同実行中の他の新規試験は、要素識別とテスト用ボタン表示の問題で FAIL し、その後修正・再実行した。Simulator は各実行後に削除した。Letter／Profile の既存試験は指示どおり再実行していない。

`DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -project Grow.xcodeproj -scheme Grow -configuration Release -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/grow-chat-release CODE_SIGNING_ALLOWED=NO build` は `BUILD SUCCEEDED`。AppIntents metadata extraction skipped 警告あり。

Phase 1C 終了判定：指定された Chat の読み込み失敗・取消・再読込失敗・復旧時の未保存入力と原値保護が検証できたため、前節までの検証と合わせて **Phase 1C の対象受入は完了**。ただし未送信の入力はメモリ上の一時データであり、アプリ強制終了や利用者による画面終了をまたぐ保存は保証しない。`UserDefaults` の同期永続化保証の限界、実機未検証、独立事項 `AUDIT-AI-001`／`AUDIT-AI-002` は引き続き残る。
