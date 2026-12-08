# 07 優先度付き改善候補

優先度は監査上の提案であり実装依頼ではない。P0 は現時点で実機障害を確認できず該当なし。ユーザーデータを操作する前に対象を隔離し、要件・migration の決定と失敗注入テストを先に行う。

| 優先 | Issue | 順序・改善対象 | 主要リスク | 完了条件の例 |
|---|---|---|---|---|
| P1 | [AUDIT-DATA-001](05_Data_and_Reliability.md) | 名前移行の判別と保存の保護を設計 | placeholder移行の後方互換 | 実名・旧placeholder・再起動を区別するテスト |
| P1 | [AUDIT-DATA-002](05_Data_and_Reliability.md) | 復号失敗と空値を区別し原データを保護 | 旧schemaユーザーの起動を遮断 | 壊れた値の退避と明示リカバリーを失敗注入で検証 |
| P1 | [AUDIT-DATA-003](05_Data_and_Reliability.md) | 複数候補の成功単位・復旧方法を決定 | 既存保存とMoment順序 | 途中失敗・再試行・同IDのintegrity試験 |
| P1 | [AUDIT-TEST-001](06_Test_Coverage_Matrix.md) | 通常／Demoを分離したUI・実機AIの基礎試験を確保 | 実データ・通知・課金等への副作用 | 独立bundleと一時fixtureを使い後始末を検証 |
| P2 | [AUDIT-DATA-004/005](05_Data_and_Reliability.md) | Demo通知とtask lifecycleの期待を確定 | 通常通知や会話retryの退行 | 予約済み切替、閉じる／再入場、timeout |
| P2 | [AUDIT-COMP-001](02_Component_Duplication.md)、[AUDIT-ARCH-001/002](01_Architecture_Review.md) | 既存挙動を固定後、候補処理とテーマ依存を段階的に整理 | 島と星、旧route、状態identity | 両スタイル・全入口・保存・再起動の回帰 |
| P2 | [AUDIT-PERF-001〜004](04_Performance_Review.md) | 実機で件数別・build別に測定しホットスポットに限定 | cache不整合、表示タイミング変更 | baseline／改善後を同条件で比較 |
| P3 | [AUDIT-DEAD-001〜003](03_Dead_Code_and_Resources.md)、[AUDIT-TEST-003](06_Test_Coverage_Matrix.md) | 到達性・利用者・build資源を調べた後に整理 | Preview・診断・旧導線・多言語 | 各構成で到達不能と資源不要を証明 |

## 現時点で推奨しない変更

- `GrowthWorld` の Energy／Level 公式、既存ID・日付・reward履歴、Demo fixture を監査だけで変更すること。
- `EvidenceDisclosure` をスタイル別に複製したり、島の画像と星のCanvasを行数削減だけで万能描画器に統合すること。
- 利用未確認の route、画像、ローカライズ、Debug比較を検索結果だけで削除すること。
- 全データを新DBへ一括移行すること。性能実測と失敗復旧・migration を先に検証する。
- Mimo のPrompt・安全検証を統一の名目で一括置換すること。実機品質と商品仕様を別途確認する。
