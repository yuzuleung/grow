# Grow コード品質・アーキテクチャ監査

監査日：2026-12-07（Asia/Tokyo）。対象 branch `ver6`、HEAD `f42874176de12bde0b42a5968cb1a46b7a6dea7d`。監査開始時 `git diff --binary` の SHA-256 は `faf5bef7ce3cfc4f6d3d5a127d8e23c1d9233c908e317dcc63c60dce01821c90`。この値は初期時点の追跡済み差分の識別子であり、commit 自体には含まれない。Grow の修正4ファイル・Tests 1ファイル・既存仕様書18ファイルに未コミット変更があった。監査ではそれらを含めて読み、変更・リセットせず、`Docs/audit/` のみ新規作成した。正確な初期状態は末尾の一覧を参照。実行時刻・環境により行番号は将来変わる。

## 結論

現状は小規模な一体型 SwiftUI アプリとしてデータの種類と画面構造を追えるが、大きな View、AI 構造化／規則／診断の集中、複数の保存経路により、変更影響と障害の局所化が難しい。スタイル差は主画面の分岐を実装済みであり、第三スタイルには enum 追加だけでなく複数画面の分岐・色・資産選択の変更が必要。大規模な層分割を直ちに行うより、データ保護と回帰試験を先にする。

- **P0**：本監査で再現・確認された即時対処必須の障害はない。未検証を安全の証拠とはしない。
- **P1**：特定の実名に一致したプロフィールの無条件置換（AUDIT-DATA-001）、復号失敗の空値扱いと後続保存（AUDIT-DATA-002）、複数候補の部分保存（AUDIT-DATA-003）、実機UI・AI・保存失敗経路の試験不足（AUDIT-TEST-001）。
- **P2**：Demo への切替時の既存通知（AUDIT-DATA-004）、会話非同期終了（AUDIT-DATA-005）、画面重複（AUDIT-COMP-001）、テーマ値の取得経路混在（AUDIT-ARCH-002）、計算・I/O の実測前リスク（AUDIT-PERF-001〜004）。
- **P3**：到達性未確定コードや素材、古いテスト補助の棚卸し（AUDIT-DEAD-001〜003、AUDIT-TEST-003）。削除は利用経路確認後に検討する。

`Confirmed` はコードの実在・条件付き動作の確認、必ず実機障害を再現した意味ではない。`Potential` は根拠あるリスクで、発生・程度の実測なし。`Needs Verification` は到達性・仕様・実機挙動の未確定。優先度は重大性・影響範囲と検証の必要性による提案であり、診断だけで仕様変更を決定しない。

[01 構造](01_Architecture_Review.md)／[02 共通化](02_Component_Duplication.md)／[03 未使用候補](03_Dead_Code_and_Resources.md)／[04 性能](04_Performance_Review.md)／[05 信頼性](05_Data_and_Reliability.md)／[06 テスト](06_Test_Coverage_Matrix.md)／[07 改善順序](07_Refactoring_Backlog.md)

## 今回の実行結果

5組の CLI テストは PASS（対象は各 assertion のみ）。Debug Simulator build は最初 sandbox 内で asset catalog が Simulator runtime に接続できず失敗し、別途権限付きの同一 build が成功。アプリのインストール、UI操作、実機AI、通知配送、Release archive、プロファイラ計測は本監査では実行していない。Coverage 計測なし。[実行条件](06_Test_Coverage_Matrix.md)。

## 監査開始時の差分

`Grow/Features/AddGrowth/GrowthOrganizer.swift`、`Grow/Features/GrowthHistory/GrowthOverTimeView.swift`、`Grow/Features/Map/WorldView.swift`、`Grow/Models/GrowthWorld.swift`、`Tests/Phase1WorldTests.swift`、および `Docs/specification/04`、`06`、`07`、`08`、`09`、`10`、`13`、`16`、`17`、`18` と screens `003`、`005`、`006`、`008`、`011`、`018`、`019`、`023`。これらの仕様書変更は前作業の結果であり、本監査の成果物と区別する。

Simulator build 時に Xcode が `Grow/Resources/Localizable.xcstrings` を自動更新したため、監査開始時に差分がなかった同ファイルだけを元に戻した。終了時の追跡済み差分 SHA-256 は開始時と一致する。
