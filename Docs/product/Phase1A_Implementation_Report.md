# Phase 1A 実装報告

## 対象

Phase 1A 完了時点の記録：ver10 `e10ebdd` を起点とする ver11 作業ツリー。当時は Phase 1B の編集／削除 UI と添付画像を実装していなかった。現在の記録仕様は [Phase 1B 実装報告](Phase1B_Implementation_Report.md) を参照する。

## 実装

- `GrowthEvidence.energy(durationMinutes:)` と Lv.1〜10 の新閾値を使用。時間がない場合は 18、30 分は 30、60 分は 37。写真と新 Skill は加算しない。
- `GrowthWorld.updateEvidence` は時間変更時のみ再計算し、ID・作成日時を維持。分類変更と削除は Evidence の所属から集計値へ反映する。変更・削除前に最高 Level と報酬高水位を保持する。画面から操作する機能は未実装。
- Lv.10 の次 Level 進捗バーを隠す。ユーザー向け UI・読み上げの Energy 名を成長表現へ変更する。
- 報酬閾値は従来の Level／段階に対応する新値へ変更。`historicalLevels` と `rewardFloors` で過去に達成した Level／報酬の再発行を抑える。保存前の高水位を一時保持し、今回初めて達成した報酬は表示する。

## 移行と隔離

`GrowthWorldStore.load` が旧 JSON の decode と整合性検証後、旧 JSON の正確な bytes と島別旧 UserDefaults 高水位を同じ backup に atomic 保存・読み返し検証する。既存 backup がある場合は元 JSON の一致を確認し、backup に収めた高水位を使用する。その後 Evidence の時間から再計算し、旧報酬の Level／段階を新閾値に写像して World の version 2、履歴、移行日時と共に atomic 保存する。旧 UserDefaults は書き換えない。途中失敗は読み込みエラーとなり、既存 `loadFailed` が保存を防ぐ。version 2 は再移行しない。旧データは backup に残す。Demo は各シナリオの URL と UserDefaults 名前空間を使う。

移行時には Growth Moment を作らず、移行以前の記録から Home の祝賀アニメーションを再生しない。UserDefaults が OS への同期永続化を保証しない従来の制約は残る。実ユーザーデータでの移行・実機障害試験は未実行。

## Demo seed

新しい式のみを用いる。純粋な seed の検査では、growingWorld／newSkill／mimoReflection は各 1,137 件、levelUp は 1,146 件、longTerm は 891 件、newWorld は 0 件。growingWorld は学び Lv.7 約65%、仕事 Lv.5 約45%、健康 Lv.4 約81%、こころ Lv.2 約37%、趣味 Lv.6 約60%、創作 Lv.1 約18%。levelUp の健康は Lv.4 で、30 分の Evidence を追加すると Lv.5。シナリオ Reset はこの seed を使う。保存済み旧 Demo は初期化せず通常データと同じ移行を行うため、Reset 前の Level は個々の保存内容に依存する。

新閾値では目標を達成するのに以前より多くの記録を要し、有限のストーリーを補足文と回数を伴って再利用している。全てが独立した手書きの長期物語ではない。

## 検証

- CLI: 既存 7 組（World、ConstellationLayout、WorldVisualStyle、MimoGreeting、AI diagnostics、ProtectedRecovery、ReflectionChatStore）PASS。旧 Energy に依存する期待値のみ新仕様に更新。
- `GrowthSystemV2Tests`: PASS。新式、各 Level 境界、Lv.10 超、旧 JSON 移行、旧高水位の保持、再読込、繰り返し、backup 失敗、backup 後の書込失敗と再試行、時間／本文／写真／分類変更、削除と再到達を検証。
- Debug／Release／Exhibition Simulator build: PASS。3 構成とも既存の AppIntents metadata extraction skipped 警告あり。
- UI: `Grow-Isolated-UI`・iPhone 17／iOS 26.5 の一時 Simulator で 23 tests／0 failures（Mock AI 13、Recovery 5、Smoke 5）。`xcodebuild -project Grow.xcodeproj -scheme Grow-Isolated-UI -destination 'platform=iOS Simulator,id=<一時端末>' -derivedDataPath /tmp/grow-1d-ui CODE_SIGNING_ALLOWED=NO SWIFT_EMIT_LOC_STRINGS=NO -parallel-testing-enabled NO -resultBundlePath /tmp/grow-11-acceptance-ui-results.xcresult test`。結果ログ `/tmp/grow-11-acceptance-ui.log`。一時 Simulator は終了後削除。
- 先行 UI 実行では、Demo 件数が 1,000 を超えた際に Debug 用 snapshot の数値が桁区切りされテストが失敗した。Debug 用 `Text(verbatim:)` で機械可読の出力に修正し、件数・Skill の既存 assertion を維持して全件再実行した。

## 残る制約

- 実機でのユーザーデータ移行、実機 AI・音声・通知、VoiceOver は未実行。backup を検証できない場合は自動上書きせず読み込みエラーになるため、原因を解消して再起動する必要がある。UserDefaults の OS への同期完了は保証できない。
- Demo は目標 Level と旧ストーリーを同じ式で満たすため記録数が増えている。UI 回帰は通過したが、長期運用時の性能測定や全件の物語品質の人工レビューは行っていない。
