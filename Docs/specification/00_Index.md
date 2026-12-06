# Grow 現行サービス仕様書（AS-IS）

初回調査日：2026-12-06（Asia/Tokyo）。当時の branch `ver6`、HEAD `0ce5c9e29f0e85c3f2c60fca626fb3b9bd99b8ef` と未コミット・未追跡のコードを含めた。後にコードは `37271c3ba8808a83c86841b844f1783d6000ee78` として push された。初回スナップショットと当該 commit の照合結果、Git 管理外の Finder メタデータは [18](18_Code_Snapshot.md) を参照。

本書は計画書ではなくコード読解時点の観察結果である。リンクは調査時の行番号であり、後の編集で移動する。UI の実機操作、モデルの回答品質、全環境の権限・性能は本調査では保証しない。ユーザーの実記録や秘密情報を掲載しない。

- **Implemented**：到達可能な実装を静的に確認。**Verified**：本調査で対象の自動テストを実行し通過した範囲。**Partial**：一部のみ実装または条件付き。**Known Issue**：コードから確認できる制約や不整合。**Planned**：コードから実装を確認できない将来事項。実装状態と検証状態は別に記す。
- 各機能の ID は接頭辞と番号で識別し、[15](15_Source_Traceability.md) に集約する。未確認事項は[14](14_Implementation_Status.md)にまとめる。

| 文書 | 対象 |
|---|---|
| [01](01_Product_Overview.md) | サービス概要 |
| [02](02_Information_Architecture.md) | 画面・遷移 |
| [03](03_Data_Model.md) | データと保存 |
| [04](04_Growth_System.md) | Energy・Level・報酬 |
| [05](05_Record_Function.md) | 記録 |
| [06](06_Mimo_AI.md) | Mimo・AI 実行 |
| [07](07_Growth_Visualization.md) | 可視化 |
| [08](08_Growth_History.md) | 履歴・振り返り |
| [09](09_Letter_and_Feedback.md) | 手紙・通知・文案 |
| [10](10_Visual_Style_and_Theme.md) | テーマ |
| [11](11_Settings_and_Data_Management.md) | 設定・データ管理 |
| [12](12_Demo_Mode.md) | Demo・Exhibition |
| [13](13_Technical_Specification.md) | 技術・権限・テスト |
| [14](14_Implementation_Status.md) | 差異・未確認 |
| [15](15_Source_Traceability.md) | 要件とソースの索引 |

## 調査対象の未コミット変更

変更済み：`Grow.xcodeproj/project.pbxproj`、`Grow/App/GrowApp.swift`、`Grow/Features/AddGrowth/AddGrowthView.swift`、`SkillExtractionView.swift`、`Grow/Features/GrowthHistory/GrowthOverTimeView.swift`、`Grow/Features/Map/HomeMapView.swift`、`IslandOverviewView.swift`、`MeView.swift`、`ReflectionChatView.swift`、`SkillMapUpdatedView.swift`、`WorldView.swift`、`Grow/Resources/DesignTokens.swift`、`Localizable.xcstrings`。未追跡：`Grow/Features/Map/ConstellationWorldView.swift`、`Grow/Models/ConstellationLayout.swift`、`WorldVisualStyle.swift`、`Tests/ConstellationLayoutTests.swift`、`WorldVisualStyleTests.swift`。文書生成前の `git status --short` に基づく。本書の生成で `Docs/specification/` が未追跡として追加された（ファイルシステムは大文字小文字を区別しないため、要求の `docs/specification/` と同じ実体）。

## Review Follow-up

[16 差分管理](16_Specification_Gaps.md)・[17 受入条件](17_Acceptance_Criteria.md)・[画面仕様一覧](screens/00_Screen_Index.md)・[コード内容の SHA-256](18_Code_Snapshot.md)。初回監査の検証結果と今回の追加調査は区別する。
