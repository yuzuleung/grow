# 16 仕様・検証差分管理

基準とハッシュは [00](00_Index.md)・[18](18_Code_Snapshot.md)。状態は実装と検証を独立に管理する。未検証を Bug とせず、製品要求の明示がない事項を予定機能にしない。

| ID | 分類 | 実装上の事実・差分 | 根拠 | 検証／次の処理 |
|---|---|---|---|---|
| GAP-001 | 実装済み | Energy と Level はローカル固定式、写真最大3枚と新規Skillにボーナス。 | [GROW-001](04_Growth_System.md) | 自動テスト Verified。実画面未実施。 |
| GAP-002 | 実装済み・実機未検証 | Phase 1B で写真をローカル添付として保存し、既存の枚数のみのデータはそのまま保持。AI に画像は渡さない。 | [REC-005](05_Record_Function.md) | 実機 PhotosPicker と障害時挙動は未検証。 |
| GAP-003 | 挙動・要確認 | 島入口を既定の選択とすること自体は要望に沿う。現行コードは AI の別島候補があっても draft の島を入口島へ上書きする。Mimo は別候補を提示できる一方、DailyPromptModal は提示を確認できない。 | [REC-005](05_Record_Function.md) | 別候補の表示・自動切替の許容範囲を Product Design で確認。UI操作は未実施。全面的な要求違反とは判定しない。 |
| GAP-004 | 部分検証 | 期間選択と手紙種別の星テーマにおける白い未選択背景を共通 surface に修正。 | [THEME-003](10_Visual_Style_and_Theme.md) | 模擬器で日暦・島詳細を確認。全画面／全Modalの外観は未検証。 |
| GAP-005 | 修復済み・一部未検証 | 成長比較、Home Feedback、Lv.10 読み上げ、およびAI回顧入力から内部 Energy 数値を除いた。 | [GROW-005](04_Growth_System.md) | 静的確認・モデルテスト済み。Lv.10 VoiceOver と実機AIは未検証。 |
| GAP-006 | 要求と実装の差 | 新星飛来専用アニメーションの到達可能な実装を確認できない。 | [VIS-005](07_Growth_Visualization.md) | 正式要求の有無と演出方針は要確認。 |
| GAP-007 | 実装済み | Demo Scenario別 JSON／defaults と Exhibition xcconfig。 | [DEMO-001](12_Demo_Mode.md) | 実Appの再起動と本番分離は未実行。 |
| GAP-008 | 実装済み | Mimo は最大512 tokens の応答とヒューリスティックな続きを表示。 | [AI-007](06_Mimo_AI.md) | 真の生成打切りと品質は実機未検証。 |
| GAP-009 | 解消 | 通常入口のない HomeChat、旧 AddGrowth、updated および旧候補確認 route と専用 View を削除。音声入力部品と現行確認画面は維持。 | [画面一覧](screens/00_Screen_Index.md) | ver8 の回帰結果は [Phase 2](../audit/10_Phase2_Code_Cleanup.md) を参照。 |
| GAP-010 | 過去の検証未実施 | 仕様調査時は UI／実機テストを実施していない。2026-12-07 は一部の Simulator UI を確認した。 | [TECH-003](13_Technical_Specification.md) | 未実施は過去の既知 Bug の解消・非再現を意味しない。履歴の照合と再現確認が必要。 |
| GAP-011 | 部分検証 | Simulator で島→星→島、星選択後の再起動、両スタイルの Evidence 展開と星日暦を一部確認。通知送達、全画面、Reduce Motion、VoiceOver、実機AI、長期性能は未確認。 | [17](17_Acceptance_Criteria.md) | 明記した手順で実施する。 |
| GAP-013 | Product Design 要確認 | 現行コードは未読手紙を `createdAt` 昇順で開く。 | [LETTER-002](09_Letter_and_Feedback.md) | 新着順・古い順の期待を Product Design で確定する。UI未実行。 |
| GAP-014 | 実装済み・実機未検証 | 候補を一件ずつ保存し、不要な候補はスキップできる。 | [REC-006](05_Record_Function.md) | 隔離 UI 回帰 PASS。実機受入は未実施。 |
| GAP-015 | 実装済み・実機未検証 | 真機フィードバックにより一括保存を廃止し、表示中の候補を一件ずつ確認・保存する。保存失敗後は草稿を保持する。 | [REC-006](05_Record_Function.md) | 新仕様の隔離 UI 回帰 PASS。実機受入は未実施。 |
| GAP-012 | 判定不能 | 開発／実装には product target、Motivation 設計根拠、将来の定位の確証がない。 | ソース対象外 | Product Design から提供を受ける。 |

## Product Design 待補足

背景、市場、対象ユーザー、解決すべき課題、Motivation・報酬の心理学的根拠、成果指標、今後の製品定位はコードから確定できない。歴史的な依頼文は現行実装の根拠ではなく、判断を補完しない。
