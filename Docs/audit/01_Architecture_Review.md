# 01 アーキテクチャ

## 現状の依存

```mermaid
flowchart LR
  Views[SwiftUI Views] --> State[GrowAppState MainActor]
  Views --> Org[GrowthOrganizer / AI scheduler]
  State --> World[GrowthWorld 値型]
  State --> Store[JSON World Store / UserDefaults]
  Org --> World
  World --> Rules[GrowthOrganizeRules / AIBehaviorRules]
  Views --> Theme[GrowTheme / GrowColors]
  Theme --> Pref[UserDefaults]
  Org --> FM[Foundation Models]
```

`GrowAppState` は world・プロフィール・手紙・通知・Demo切替を保持し、World store は検証して atomic write する。[State](../../Grow/App/GrowAppState.swift#L150)、[Store](../../Grow/Models/GrowthWorld.swift#L1333)。親子参照の検証と draft ID の冪等化、手紙 task の key 共用／revision チェックは有効な境界であり維持する。

## AUDIT-ARCH-001 大きな責務の集中

- **状態／優先度／重大度**：Confirmed・P2・中。WorldView 3159行、GrowthOrganizer 1990行、GrowthOverTimeView 1704行、GrowthWorld 1572行、IslandOverviewView 1477行。行数は `wc -l`、品質や実行性能そのものの測定ではない。
- **位置**：[WorldScene](../../Grow/Features/Map/WorldView.swift#L15) と [DailyPromptModal](../../Grow/Features/Map/WorldView.swift#L1481)、[GrowthOrganizer](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L591)、[GrowthWorld／rules](../../Grow/Models/GrowthWorld.swift#L363)。View と入力状態・処理・描画、Organizer と診断／session／schema、モデルと Demo fixture／文字規則が同一ファイルに集中。
- **影響**：改修時の読み違い・レビュー負担、複数テーマ同時変更の衝突。依存が大きいという事実と、保守障害が発生したという主張は分ける。
- **提案／リスク／利益**：まず型単位のファイル分割と純粋処理の test seam を検討。責務境界の再設計は既存の挙動を固定してから。`private`・SwiftUI state identity・build target membership の変更がリスク。テスト可能性と差分の可読性が期待利益。
- **回帰**：AC-002、003、005、007、008、010、011、015、016、019、020。

## AUDIT-ARCH-002 テーマ参照経路の混在

- **状態／優先度／重大度**：Confirmed・P2・中。共有設定キーは一つだが、環境 `growTheme` と `GrowTheme.current` の `UserDefaults.standard` 直接読取、View独自 `@AppStorage`、`isConstellation` 分岐を併用する。[tokens](../../Grow/Resources/DesignTokens.swift#L3)、[root](../../Grow/App/GrowApp.swift#L38)、[detail](../../Grow/Features/Map/IslandOverviewView.swift#L4)。
- **影響**：環境値を上書きしたプレビュー／部分表示では環境と static 色が異なる可能性。実際の表示不良は未再現。第三スタイル追加で二値判定の全 else が暗黙に Island 相当になる可能性がある。
- **提案／リスク／利益**：表示の依存を段階的に environment に寄せ、色・画像を意味的 token にまとめる。Islandの既存外観、preview・sheet の継承に差が出る危険。第三テーマ対応とプレビュー一貫性が利益。
- **回帰**：AC-016／021、両スタイルの全sheet、再起動、Demo切替、子環境 preview。

## AUDIT-ARCH-003 ルート型と条件付き入口

- **状態／優先度／重大度**：Needs Verification・P3・低。[GrowRoute](../../Grow/App/GrowApp.swift#L591) の `homeChat`／`updated` は destination を持つが、通常画面から append する箇所は今回の検索では見つからない。`addGrowth` は updated から到達する。Preview／将来入口／条件付きコードを含め最終到達性は未証明。
- **影響**：正規導線と残存コードの区別が難しく、テーマや修正範囲を誤りやすい。
- **提案／リスク／利益**：計測・UIルート一覧で到達性を確かめ、不要と承認された後に整理。削除で preview・外部起動・将来動線が失われるリスク。入口の理解が改善する。
- **回帰**：初回／Demo／Exhibition／全 route と Preview。
