# 04 成長システム

## GROW-001 Energy と Level

- 確認した Evidence の行動時間から `18 + round(12 × log2(1 + 分 / 30))` を計算し、未入力は 0 分とする。写真と新 Skill による加算はない。30 分は 30、60 分は 37、未入力は 18。
- 累積閾値 `[0, 100, 300, 800, 2000, 5000, 12000, 25000, 50000, 100000]` が Lv.1〜10 の下限。Lv.10 以降も蓄積し、次 Level の進捗は表示しない。
- 行動時間の変更ではその Evidence を再計算し、その他の内容の編集では値を維持。Skill の移動と削除は関連する島の合計に反映する。Phase 1B の共通 Evidence 編集・削除 UI からもこの更新規則を使用する。
- 旧 World はバックアップ後、時間から再計算して version 2 の JSON を atomic 保存する。旧 UserDefaults 高水位は変更せず、対応する Level／報酬の履歴を World に保存する。失敗時は元 JSON を残し、保存を阻止する。
- **Implemented／モデルテスト Verified、実機での移行は未検証**。[モデルと移行](../../Grow/Models/GrowthWorld.swift)。

## GROW-002 Skill と保存

候補の既存島／Skill 照合には正規化、同義名等のローカル規則を使用する。曖昧な一致は安全に一意決定せず、確認画面で編集可能。新規 Skill は確認保存時に作る。新規候補、独立行動の分割、推論失敗時の扱いは [05](05_Record_Function.md) 参照。**Implemented／静的確認**。[照合](../../Grow/Models/GrowthWorld.swift#L1224)、[確定](../../Grow/Models/GrowthWorld.swift#L445)。

## GROW-003 報酬・Before/Now

旧報酬の所属 Level と段階内割合を新閾値へ写像。累積閾値は 100、300、800、1400、2000、3000、4000、5000、7334、9667、12000。過去に達成した Level と報酬高水位は保持し、低下後の再到達で初回報酬を再発行しない。Before/Now、Reflection、星図は保存された Evidence Energy を使用する。移行時には成長 Moment を生成しない。

### GROW-004 報酬と visual ceiling

島の画像は Lv.7 まで、Lv.8〜10 は Lv.7 を使用。Lv.7 以降の専用報酬はない。各 Reward の ID と素材は維持する。[定義](../../Grow/Models/GrowthWorld.swift#L216)。

### GROW-005 Energy の可視性

2026-12-07 の修復で、期間振り返りの島比較、Home のローカル Feedback、Lv.10 の `GrowthEnergyBar` の読み上げから内部 Energy 数値を除いた。AI に渡す期間比較の文字列からも内部 Energy 数値を除外した。Level、足跡数、進捗率、計算式・保存データは維持する。Debug や本仕様の内部計算説明は対象外。**Implemented／該当箇所の静的確認、モデルテスト Verified。Lv.10 VoiceOver と実機AIの文面は未検証**。[比較](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L811)、[バー](../../Grow/Features/Map/WorldView.swift#L1317)、[候補](../../Grow/Models/GrowthWorld.swift#L719)。
