# 03 到達性・重複・資源

> ver8 での到達性再確認・削除範囲と回帰結果は [Phase 2 清理報告](10_Phase2_Code_Cleanup.md) を参照。以下は ver6 監査時点の記録。

静的な文字列検索は動的構築、`#if DEBUG`／`EXHIBITION`、Preview、外部ツールからの参照を除外しきれない。以下は削除候補ではなく調査候補である。

## AUDIT-DEAD-001 旧 View／Route・未参照 binding

- **状態／優先度／重大度**：Needs Verification・P3・低。[GrowRoute](../../Grow/App/GrowApp.swift#L629) に `homeChat`／`updated` があり destination もあるが通常の `path.append` は検索で見つからない。`AddGrowthView` は updated から呼べるため連鎖で判断する。[HomeChat preview](../../Grow/Features/Map/WorldView.swift#L3127) も存在。
- **影響**：実導線・保守対象・テーマ適用の判定が難しい。`currentSelection` は両確認画面で定義されるが使用箇所を確認できない。[World](../../Grow/Features/Map/WorldView.swift#L2038)、[SkillExtraction](../../Grow/Features/AddGrowth/SkillExtractionView.swift#L353)。
- **提案／リスク／利益**：route instrumentation、Previewとテスト／外部起動の確認後に利用者と必要性を決める。早期削除は隠れた導線・テストを壊す。保守範囲の明確化が利益。
- **回帰**：全route、Demo／Exhibition、Preview、複数候補。

## AUDIT-DEAD-002 旧 Prompt と fallback

- **状態／優先度／重大度**：Needs Verification・P3・低。`fallbackOrganization`、`fallbackConversationReply`、`AIBehaviorRules.fallbackQuestion`、`reflectWorldFeedback` 等は定義があるが正規呼出しを確認できない。Quick／Mimo は [organize の早期分岐](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L850) から compact 経路へ進む。Debug 比較や live test は legacy instruction／schema を参照する。
- **影響**：固定文 fallback が現在の本番経路と誤認される、テスト補助と実装が乖離する可能性。
- **提案／リスク／利益**：コンパイル条件別に参照図とテストを作り、機能 owners の承認後に整理。診断比較や古い route を壊すリスク。説明責任とPrompt監査が改善する。
- **回帰**：Quick／Mimo unavailable・retry、debug比較、EXHIBITION／Release。

## AUDIT-DEAD-003 Assets／Localizable／依存

- **状態／優先度／重大度**：Needs Verification・P3・低。`ParchmentLetterOverlay`、`WorldAddIslandNode`、`HomeIslandScene`、`GrowBackground` は今回検索で定義以外の確定呼出しを確認できない。`kraft_letter_paper.png` は project の Resources にあるが Swift 名称検索に一致なし。[resource phase](../../Grow.xcodeproj/project.pbxproj#L342)。
- **影響**：同梱候補が包体積を増やす可能性。ただし動的 name、Preview、build phase、OS asset catalog は検索だけでは確定できない。`reward_lounge_terrace.png.png` は `imageName` に `.png` が含まれ `BundlePNGImage` がさらに拡張子を指定する組合せであり、二重拡張子だけを理由に削除・改名しない。[定義](../../Grow/Models/GrowthWorld.swift#L193)、[loader](../../Grow/Features/Map/HomeMapView.swift#L12)。
- **提案／リスク／利益**：Release archive の asset 実測、動的参照の一覧化、ローカライズ全キー・対象端末の実行確認後に整理。言語・報酬・Preview が壊れるリスク。利益は保守・配布容量の可能性。
- **回帰**：全言語・島Lv1〜10・全報酬・Preview・Release／Exhibition bundle。

Localizable.xcstrings の未使用率や未使用依存の全数は未測定。外部 package reference が project に存在するかの確認だけでは OS frameworks や Xcode生成設定の全依存を証明しない。
