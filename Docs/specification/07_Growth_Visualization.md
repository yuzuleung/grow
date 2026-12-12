# 07 成長可視化

真機フィードバック後の第一段階調整として、星図ホームでは主星・構造星・補助星のサイズと明度差を強め、詳細の Skill 星群では矩形状の散布を楕円状に変更した。実機での見え方は未確認。

## VIS-001 島の世界

World に実在する島を配置し、中央 Mimo GIF、Home、手紙、Quick Record へ遷移する。Level は算出値を使用し、画像 `island_lv1`〜`island_lv7`、Lv8以上は Lv7 を使用。画像透過部分を考慮する描画、レベルサイズ差、Reduce Motion 等の表示分岐がある。島詳細は成長進捗、3か月前と現在、Skill、カレンダー等を表示。**Implemented／静的確認、各画面サイズ未実機検証**。[画像](../../Grow/Features/Map/WorldView.swift#L896)、[detail](../../Grow/Features/Map/IslandOverviewView.swift#L4)。

## VIS-002 星の世界

実在 Island を6領域へマッピング。既定名／Demo ID は指定順、その他は安定ハッシュ `% 6` で割り当てるため、複数島が同じ領域に入る場合は Menu。Skill は独立 Group、parentSkillId があれば親の anchor を参照。各 Evidence ID を安定 hash で6 bucket に分配し、偶数 bucket を構造星として結ぶ。World 描画は bucket 内の残余 ID を satellite に配置するため、bucket 数6は Evidence 全体の上限ではない。実 Evidence がない Skill は Group を生成しない。履歴上の累積 Energy で Level／reward 横断した Evidence を milestone として識別。背景の装飾星70個は Evidence ではない。

星 detail は拡大星域、Before/Now、選択 Skill と折り畳み軌跡。軌跡は発生日→createdAt→ID順、既定末尾6件、すべて表示可能。星点中心の anchor preference と線が同じ座標を用い、詳細の高さ変化を GeometryReader が反映する。共通 `EvidenceDisclosure` は本文と保存済み写真を inline 展開する。旧データに枚数しかない写真は復元しない。**Implemented／星生成と一部操作を自動テスト、実機表示は未検証**。[layout](../../Grow/Models/ConstellationLayout.swift)、[星World](../../Grow/Features/Map/ConstellationWorldView.swift)、[disclosure](../../Grow/Features/Map/IslandOverviewView.swift)。

## VIS-003 Growth Moment

Evidence 保存前後で record、新 Skill、Level Up を比較し、足跡や進捗・報酬を表示する。アニメーション／触覚と Reduce Motion 分岐を持つ。データの保存と表示は別で、閉じることは取り消しではない。**Implemented／判定ロジック一部 Verified、アニメーション未検証**。[判定](../../Grow/Models/GrowthWorld.swift#L216)、[表示](../../Grow/Features/Map/WorldView.swift#L1188)。

### VIS-004 詳細の表示件数と展開

Skill は直近 Evidence 日順に並べ、初期状態では4 Skill、残りは「すべてのSkillを見る」で切り替える。選択中の Skill は一つ。Island World の足跡軌跡は最近20件、古い記録はカレンダー等で辿る。Constellation は最近6件から「すべて見る」で全件を表示する。本文は両スタイルで同じ `EvidenceDisclosure`、タイトルは1行表示、本文は全文を展開する。**Implemented／静的確認**。[Skill](../../Grow/Features/Map/IslandOverviewView.swift#L1111)、[Island footstep](../../Grow/Features/Map/IslandOverviewView.swift#L1240)。

## VIS-005 実画面への投影と未確認

6領域に名前で一致しないカスタム島は `stableHash(domain.id) % 6`。同一区域に複数島がある場合 Menu で選ぶ。最大8島であり6を超えると複数同一区域となる。Skillごとの最大6 bucket は星座 Group の主座標数であり、`ConstellationWorldView` は bucket 内の残りの Evidence ID それぞれを satellite として描く。背景70星は装飾。これはデータ構造上の個数で、画面上で星点が重なり見分けられる保証ではない。[sector](../../Grow/Models/ConstellationLayout.swift#L36)、[satellite](../../Grow/Features/Map/ConstellationWorldView.swift#L96)。

Before は `max(島作成日, 現在から3か月前)`、島作成日が基準以上なら空、そうでなければ `createdAt <= beforeDate` の Evidence。Now は全 Evidence。同一 `skills` 並びと Evidence ID の安定ハッシュで座標を計算し、比較画面では同じ `DetailStarField` を使う。ただし Skill の配列が将来増えると index／行数に依存する anchor が変わり得るため、別時点や将来の再表示を通じた絶対座標の不変は保証しない。[detail](../../Grow/Features/Map/IslandOverviewView.swift#L259)、[anchor](../../Grow/Features/Map/IslandOverviewView.swift#L353)。

星域の Skill タップは対象 Skill を選択してスクロール、Skill 項目選択は共有 binding で上方の星座を強調。直近6件の trail は ID hash から水平位置を得て、`Anchor<CGPoint>` で星点と折線を接続する。Evidence 内容の展開時は行の高さを再計測する。星座縮略図は Skill の実 Evidence 最大3件を輪郭に選び、全記録の点を描く。星の追加専用の飛来／誕生アニメーションは本調査では確認できない。Growth Moment と島のレベルアップ演出は別に存在する。**静的確認／画面描画・高密度の識別性は未検証**。[skill](../../Grow/Features/Map/IslandOverviewView.swift#L1111)、[trail](../../Grow/Features/Map/IslandOverviewView.swift#L1220)。

### 2026-12-07 Evidence 共有の確認

両スタイルは同じ `EvidenceDisclosure` を使用し、星軌跡の点と線は `Anchor<CGPoint>` を共有する。隔離 Simulator の Demo で両スタイルの各1件を開き、行の下に本文が現れることを確認した。星では1件展開後の見えている範囲で星点中心と線の接続を目視した。全件・全サイズ・長文のスクロールと閉じた後の全線、VoiceOver は未検証。既存の Evidence コンポーネントに変更は加えていない。[実装](../../Grow/Features/Map/IslandOverviewView.swift#L1220)。
