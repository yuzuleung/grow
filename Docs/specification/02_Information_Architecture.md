# 02 情報構造・画面遷移

## IA-001 ルートと画面

`NavigationStack` の型付き `GrowRoute` は home、homeChat、aiLetters(domainID)、addGrowth(domainID)、extraction(text, domainID, manualMode, photoData)、updated、island(id)、history、reflection、me、profile、meSetting(kind)。World の Mimo は同 route ではなく既存の全画面会話表示も用いる。モデル型の存在だけで未到達画面を現行導線と見なさない。

```mermaid
flowchart TD
  Start[初回: 名前・目的・島選択] --> W[World]
  W --> Home[Home]
  W --> M[Mimo 全画面]
  W --> L[手紙]
  W --> I[島詳細]
  W --> Q[Quick Record 入力]
  Q --> C[AI 整理・候補確認]
  I --> Add[島の記録入力] --> C
  I --> Cal[島カレンダー]
  I --> L
  Home --> H[記録の履歴]
  H --> R[成長を振り返る]
  Home --> S[自分と設定]
  Home --> L
  S --> ST[世界のスタイル]
  S --> SM[島の管理]
  M --> MC[振り返り候補確認] --> G[成長フィードバック]
  C --> G
```

- **入口**：World の Home、中央 Mimo、手紙、各島、下部入力。Home の四入口は履歴・手紙・Mimo・設定。振り返りは履歴から入る。
- **出力／データ**：遷移自体はデータを変更しない。記録確認や設定操作のみ更新する。
- **境界**：画面表示と各 `sheet`／overlay の到達条件は個々の条件式に依存する。内部補助 View、Preview、未参照部品は別画面として数えない。
- **テーマ**：World・島詳細はスタイル分岐、その他は共通テーマと従来部品が混在。
- **状態**：Implemented／静的確認。全経路の実操作は未実施。
- **根拠**：[GrowRoute と destination](../../Grow/App/GrowApp.swift#L591)、[WorldScene](../../Grow/Features/Map/WorldView.swift#L15)、[HomeRoomScene](../../Grow/Features/Map/WorldView.swift#L2285)。

## IA-002 Modal 等

記録入力・確認、成長完了、手紙表示、島カレンダー、島編集、削除確認、初回・日次 prompt、Mimo 全画面、写真ピッカー、音声認識、診断・Demo 確認等が独立画面または overlay/sheet として現れる。対応は [WorldView](../../Grow/Features/Map/WorldView.swift#L1432)、[IslandOverviewView](../../Grow/Features/Map/IslandOverviewView.swift#L4)、[MeView](../../Grow/Features/Map/MeView.swift#L565)、[ReflectionChatView](../../Grow/Features/Map/ReflectionChatView.swift#L90) を参照。Implemented／静的確認。全ダイアログの網羅的操作は未検証。

### IA-003 初回の島選択

Starter 候補は学び・仕事・健康・こころ・趣味・創作・人とのつながりの7種類。目的未設定時の既定推薦は学び・仕事・健康・こころ。目的により推薦候補を最大4件選択するロジックがある。Demo はこのうち人とのつながりを除く6種類を別途選ぶ。実際のユーザーが必ず6島を持つという制約はない。**Implemented／静的確認**。[StarterIslandSeed](../../Grow/App/GrowApp.swift#L265)、[DemoScenarioManager.seed](../../Grow/App/GrowAppState.swift#L779)。
