# 16 仕様・検証差分管理

基準とハッシュは [00](00_Index.md)・[18](18_Code_Snapshot.md)。状態は実装と検証を独立に管理する。未検証を Bug とせず、製品要求の明示がない事項を予定機能にしない。

| ID | 分類 | 実装上の事実・差分 | 根拠 | 検証／次の処理 |
|---|---|---|---|---|
| GAP-001 | 実装済み | Energy と Level はローカル固定式、写真最大3枚と新規Skillにボーナス。 | [GROW-001](04_Growth_System.md) | 自動テスト Verified。実画面未実施。 |
| GAP-002 | 部分実装・要求差 | 写真は一時 Data・保存は枚数のみ。AIに画像を渡さない。 | [REC-005](05_Record_Function.md) | 画像理解／添付の必要性は Product Design 確認。 |
| GAP-003 | 挙動・要確認 | 島入口を既定の選択とすること自体は要望に沿う。現行コードは AI の別島候補があっても draft の島を入口島へ上書きする。Mimo は別候補を提示できる一方、DailyPromptModal は提示を確認できない。 | [REC-005](05_Record_Function.md) | 別候補の表示・自動切替の許容範囲を Product Design で確認。UI操作は未実施。全面的な要求違反とは判定しない。 |
| GAP-004 | 部分実装 | Theme token と星専用画面がある一方、共通画面に白背景・固定色等が残る。 | [THEME-003](10_Visual_Style_and_Theme.md) | 各 Screen の見た目・操作は未検証。 |
| GAP-005 | 要求と実装の差 | Energy 数字は成長比較・accessibility等に残る。 | [GROW-005](04_Growth_System.md) | 表示条件と製品上の扱いを確認。 |
| GAP-006 | 要求と実装の差 | 新星飛来専用アニメーションの到達可能な実装を確認できない。 | [VIS-005](07_Growth_Visualization.md) | 正式要求の有無と演出方針は要確認。 |
| GAP-007 | 実装済み | Demo Scenario別 JSON／defaults と Exhibition xcconfig。 | [DEMO-001](12_Demo_Mode.md) | 実Appの再起動と本番分離は未実行。 |
| GAP-008 | 実装済み | Mimo は最大512 tokens の応答とヒューリスティックな続きを表示。 | [AI-007](06_Mimo_AI.md) | 真の生成打切りと品質は実機未検証。 |
| GAP-009 | 到達性未確認 | HomeChat、AddGrowth、updated の route と View があるが通常の入口を確認できない。 | [画面一覧](screens/00_Screen_Index.md) | 将来・旧コードのどちらかは未確定。 |
| GAP-010 | 検証未実施 | 本輪は UI／実機テストを実施していない。 | [TECH-003](13_Technical_Specification.md) | 未実施は過去の既知 Bug の解消・非再現を意味しない。履歴の照合と再現確認が必要。 |
| GAP-011 | 未検証の実装 | 画面全遷移、テーマ往復、通知送達、Reduce Motion、VoiceOver、実機AI、長期性能。 | [17](17_Acceptance_Criteria.md) | 明記した手順で実施する。 |
| GAP-013 | Product Design 要確認 | 現行コードは未読手紙を `createdAt` 昇順で開く。 | [LETTER-002](09_Letter_and_Feedback.md) | 新着順・古い順の期待を Product Design で確定する。UI未実行。 |
| GAP-014 | 部分実装 | 複数候補の除外 binding はあるが画面から参照されず、既定では全候補を保存対象とする。 | [REC-006](05_Record_Function.md) | UI未実行。候補単位の保存可否を確認。 |
| GAP-015 | 保持仕様・要確認 | 複数候補の保存は一括transactionではなく、途中失敗で先に成功した候補が残り得る。 | [REC-006](05_Record_Function.md) | 途中失敗をテスト環境で検証。 |
| GAP-012 | 判定不能 | 開発／実装には product target、Motivation 設計根拠、将来の定位の確証がない。 | ソース対象外 | Product Design から提供を受ける。 |

## Product Design 待補足

背景、市場、対象ユーザー、解決すべき課題、Motivation・報酬の心理学的根拠、成果指標、今後の製品定位はコードから確定できない。歴史的な依頼文は現行実装の根拠ではなく、判断を補完しない。
