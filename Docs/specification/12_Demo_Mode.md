# 12 Demo Mode

## DEMO-001 分離と Scenario

シナリオ別に `Grow/Demo/<scenario>/world-v1.json` と `grow.demo.<scenario>.` で始まる defaults を使用。切替先の store を準備・読込後に context を変更し、進行中 task を中断して画面 revision を変える。Reset は対象シナリオを再 seed。通常モードの World と会話等を複製・上書きしない設計。EXHIBITION では Demo nil への切替を拒否するコード。**Implemented／データモデルテスト Verified、実際の切替・再起動・保護は未操作確認**。[DemoStorage](../../Grow/Models/GrowthWorld.swift#L1559)、[switch](../../Grow/App/GrowAppState.swift#L520)、[seed](../../Grow/App/GrowAppState.swift#L779)。

| Scenario | 状態・目的 | 生成器が作る Evidence / Skill |
|---|---|---|
| newWorld | 六島 Lv1、足跡なし | 0 / 0 |
| growingWorld | 半年の成長 | 1,137 / 26 |
| levelUp | 健康 Lv.4 → Lv.5 のレベルアップ直前 | 1,146 / 26 |
| newSkill | 新 Skill 候補を試す | 1,137 / 26 |
| mimoReflection | 未整理の会話を試す | 1,137 / 26 |
| longTerm | 一年間 | 891 / 26 |

上表は ver11 の純粋な `DemoDataSeeder.makeWorld` の検査結果。UI を通す保存済みユーザー操作後の実データ件数ではない。新規シナリオを直接生成した値であり、既存の保存済み Demo store が同一値とは限らない。

**以下の表と 2026-12-06 の件数は旧 Energy 仕様の履歴値。ver11 の新 seed の件数・進捗は [Phase1A 実装報告](../product/Phase1A_Implementation_Report.md) を参照。**

| 島 | growingWorld Lv / 足跡 / Energy | levelUp の相違 | longTerm Lv / 足跡 / Energy |
|---|---|---|---|
| 学び | 7 / 213 / 3882 | 同左 | 7 / 170 / 3108 |
| 仕事 | 5 / 90 / 1660 | 同左 | 5 / 70 / 1300 |
| 健康 | 4 / 64 / 1184 | 4 / 70 / 1292 | 4 / 38 / 716 |
| こころ | 2 / 8 / 168 | 同左 | 3 / 16 / 312 |
| 趣味 | 6 / 148 / 2704 | 同左 | 7 / 170 / 3100 |
| 創作 | 1 / 1 / 18 | 同左 | 2 / 5 / 114 |

旧仕様では levelUp の健康に 18 を加えると Lv5 だった。ver11 は 30 分のランニングで Lv.4→5 となる。正規 Energy を使用。growth story は有限の entries と補足文を周回して生成されるため、十分な種類の長期自然文や無重複が常に保証されるとは断定しない。画像本体はなく `photoCount` は既定0。会話は Evidence に紐づく一部の savedRecord と知識／計画会話等を生成し、mimoReflection に未整理会話を追加。通常の生成目標は base 17 件（longTerm 32）に固定会話2件等を加えるが利用可能日数と種別に依存。手紙 fixture は日・週・月と複数島を列挙し、該当期間に Evidence がないものを除外するため件数は期間に依存。fixture は AI 実行なし。**実際の会話／手紙件数、全期間の内容整合性、添付画像表示は今回未実行**。[生成](../../Grow/Models/GrowthWorld.swift#L1394)、[会話と手紙](../../Grow/App/GrowAppState.swift#L812)。

## DEMO-002 Build 条件

Debug：Demo／診断 UI を条件付きで提供。Release：起動時 activeScenario を消し通常データ。`EXHIBITION` では初回 growingWorld を seed する条件分岐があるが、Xcode project 自体の構成は Debug／Release であり、別途 `Config/Exhibition.xcconfig` が `EXHIBITION` と `com.yuzu.Grow.Exhibition` を指定する。`xcodebuild -project Grow.xcodeproj -scheme Grow -configuration Release -xcconfig Config/Exhibition.xcconfig -destination 'generic/platform=iOS' build` という利用方法が既存資料にある。実 build、署名、OS sandbox および再起動時の隔離は未検証。**Implemented／静的確認**。[初期化](../../Grow/App/GrowAppState.swift#L176)、[ビルド設定](../../Grow.xcodeproj/project.pbxproj#L479)。

既存の展示版資料 [Demo-Exhibition.md](../Demo-Exhibition.md) にあるコマンドは現存する [xcconfig](../../Config/Exhibition.xcconfig) と一致する。現行仕様と異なるか未確認の資料中の説明については本書側のコード根拠を優先する。

### DEMO-003 行動時間と内容の重複（固定日時 seed）

| Scenario | 件数 | 時間あり | 時間なし | 時間あり比 | 異なる全文数 | 異なるタイトル数 |
|---|---:|---:|---:|---:|---:|---:|
| newWorld | 0 | 0 | 0 | — | 0 | 0 |
| growingWorld | 524 | 344 | 180 | 65.6% | 524 | 65 |
| levelUp | 530 | 350 | 180 | 66.0% | 530 | 65 |
| newSkill | 524 | 344 | 180 | 65.6% | 524 | 65 |
| mimoReflection | 524 | 344 | 180 | 65.6% | 524 | 65 |
| longTerm | 469 | 294 | 175 | 62.7% | 469 | 69 |

`DemoDataSeeder.makeWorld` を 2026-12-06 12:00 Asia/Tokyo・Gregorian Calendar で実行。全文の完全一致は0件だが、タイトルは繰り返され、finite な本文テンプレートに補足を付ける構造である。意味や表現の類似度はこのカウントだけでは評価できない。写真Dataは0。各島の時間あり／総数：growingWorld は学び172/213、仕事36/90、健康59/64、こころ2/8、趣味74/148、創作1/1。levelUp の健康は65/70、他同じ。longTerm は137/170、30/70、35/38、3/16、85/170、4/5。計測は seed の純粋関数のみで会話／手紙・UIは含まない。[seeder](../../Grow/Models/GrowthWorld.swift#L1481)。

### DEMO-004 シナリオで試せることと制約

- newWorld：6島の空状態、初めての Evidence 保存。初回オンボーディングの通常モードとは異なる。
- growingWorld：全六島の多様な Level、期間比較、Skill展開と既存手紙・会話の表示。
- levelUp：健康 Lv.4→Lv.5 の直前。既存ランニング Skill の30分の入力を提案する。AI利用可能・確認保存が必要。
- newSkill：既存データにない陶芸関連の入力を候補として確認。分類の結果は AI とユーザー編集次第。
- mimoReflection：当日の未保存会話からまとめる操作。実際の推論は端末 availability に依存。
- longTerm：365日を基準とするデータと期間比較。生成目標は各レベルの開始値であり growingWorld の進捗割合ではない。

上記は seed と画面導線に基づく展示可能性であり、各場面の実機操作が成功したという結果ではない。[Scenario](../../Grow/Models/GrowthWorld.swift#L1354)、[seed](../../Grow/App/GrowAppState.swift#L779)。
