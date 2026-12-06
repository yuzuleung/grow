# 04 成長システム

## GROW-001 Energy と Level

- **入力／出力**：確認された Evidence の写真数と新規 Skill 判定から一回の `energyValue` を求め、島内 Evidence の値を累積し Level／進捗を導出する。
- **式**：`18 + 2 × min(max(photoCount, 0), 3) + (新Skill ? 8 : 0)`。写真0枚・既存Skillで18、新Skillで26、写真ボーナス最大6。行動時間と Growth Type は係数に含まれない。値は Evidence に保存され、後のルール変更で再計算しない。
- **閾値**：累積 `[0, 100, 300, 700, 1300, 2100, 3100, 4300, 5700, 7300]` が Lv1〜10 の下限。各差は `100,200,400,600,800,1000,1200,1400,1600`。Lv10以降も Energy は累積し Level は10。進捗は現 Level 下限から次閾値までの比率、上限は完了状態。
- **例**：30分・60分・時間未記録のいずれも他条件が同じなら18。欠落時間を0分とみなして行動時間合計に加算しない。
- **テーマ**：どちらも共通計算。**Implemented／計算と閾値は Phase1WorldTests Verified**。[Energy](../../Grow/Models/GrowthWorld.swift#L125)、[式](../../Grow/Models/GrowthWorld.swift#L312)、[集計](../../Grow/Models/GrowthWorld.swift#L410)。

## GROW-002 Skill と保存

候補の既存島／Skill 照合には正規化、同義名等のローカル規則を使用する。曖昧な一致は安全に一意決定せず、確認画面で編集可能。新規 Skill は確認保存時に作る。新規候補、独立行動の分割、推論失敗時の扱いは [05](05_Record_Function.md) 参照。**Implemented／静的確認**。[照合](../../Grow/Models/GrowthWorld.swift#L1224)、[確定](../../Grow/Models/GrowthWorld.swift#L445)。

## GROW-003 報酬・Before/Now

報酬の累積閾値は 100、300、700、1000、1300、1567、1834、2100、2434、2767、3100。新旧 Energy 間に含まれる閾値を検出する。報酬表示高水位が再通知を抑える。Before/Now は履歴の時点による累積 Evidence と保存 Energy を用い、3か月前または島作成時を基準にする。成長 Moment は保存前後の世界を比較し record／newSkill／levelUp を決定。**Implemented／一部ロジック自動テスト Verified、表示は未実機確認**。[報酬](../../Grow/Models/GrowthWorld.swift#L177)、[GrowthMoment](../../Grow/Models/GrowthWorld.swift#L216)、[比較](../../Grow/Features/Map/IslandOverviewView.swift#L1345)。

### GROW-004 報酬と visual ceiling の対応

| 累積Energy | `IslandReward.id` | 内容 |
|---:|---|---|
| 100 | palm | 小さなヤシの木 |
| 300 | palms | ふたつのヤシの木 |
| 700 | hut | 小さな小屋 |
| 1000 | lounge | ひとやすみの場所 |
| 1300 | stone-house | 石のおうち |
| 1567 | terrace | くつろぎのテラス |
| 1834 | dock | 船着き場と小舟 |
| 2100 | vines-house | 緑に包まれた家 |
| 2434 | upgraded-dock | 新しい船着き場 |
| 2767 | waterfall | 滝のある水辺 |
| 3100 | villa | 大きくなったおうち |

Lv8～10にも成長閾値はあるが、この配列には 3100 超の専用報酬はない。画像上限と Level 上限は異なる。1枚も写真を付けず最初の1件で新Skillを作成し、以降同じSkillを使う例では、Lv2〜Lv10への必要件数はそれぞれ6、17、39、72、117、172、239、317、406件。これは `26 + 18 × (件数 - 1)` を使う条件付きの算術例であり、ユーザーの成長ペースの予測ではない。**Implemented／閾値と式はモデルテスト Verified**。[定義](../../Grow/Models/GrowthWorld.swift#L177)。

### GROW-005 Energy の可視性

数値は全UIから一律に削除されていない。期間振り返りの島比較には `Text("Energy \(energy)")` がある。`GrowthEnergyBar` の accessibility value は Lv10 のとき累積 Energy を含む。Debug Demo controls は累積Energyを Milestone 件数の計算に使うが、その数値自体の表示は確認できない。World のローカル候補生成には「次のレベルまであと… Energy」があるが、実表示は候補の呼出し元・条件を確認する必要がある。**Implemented／静的確認、視認・VoiceOver実操作未実施**。[比較](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L1144)、[バー](../../Grow/Features/Map/WorldView.swift#L1317)、[候補](../../Grow/Models/GrowthWorld.swift#L719)。
