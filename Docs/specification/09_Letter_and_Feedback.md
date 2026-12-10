# 09 手紙・成長フィードバック・朝の提案

## LETTER-001 手紙の生成と閲覧

- **入力／入口**：World・Home・島から手紙。`today`、`week`、`month`、`milestone` の期間選択、島フィルタ、既存保存手紙、未読表示。Scope の日・週・月は Calendar の期間、milestone はプロフィール作成日または初回 Evidence から現在。
- **生成**：対象期間に変化がなければ生成しない。`ensureTodayLetters()` は Demo では実行せず共有今日信を用意する。週間／月間は既存コメント上 on demand。日信の重複キーは日だけで domain を無視し1日1通、他は scope＋domain＋期間開始。並行生成は同一 key の Task を共有。AI 成功（`usedAI`）のみ通常保存し、失敗時は生成信として保存しない。
- **出力／保存**：`SavedAILetter` に生成時 snapshot と readAt を持ち、既読数は同一保存データから数える。未読を順次表示し既読にする挙動がある。
- **境界**：Demo fixture はモデル推論を行わず `usedAI: true` で組み立てる。実生成と区別が必要。`milestone` scope が存在することだけから特定 Level Up 毎の自動生成を断定しない。
- **テーマ／状態**：用紙表示は共通部品とテーマ値を用いるが全コントラストは未検証。Implemented／ポリシー key は自動テスト Verified、AIと UI は未検証。
- **根拠**：[scope](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L44)、[受信箱](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L321)、[保存・生成](../../Grow/App/GrowAppState.swift#L353)、[policy](../../Grow/Models/GrowthWorld.swift#L207)。

## FEED-001 World／Home 文案

World と Home に事実ベースの候補および AI 補助の文案生成がある。Home のローカル候補は内部 Energy の残数を表示しない。`GrowthFeedbackFeed` は直近の日・週・月、Skill／島・Level Up 等を利用し、生の長文をそのまま表示しないことを意図する。`preparedGrowthFeedback` は候補文字列から異なる2つを選ばせる。表示 view や候補作成は別実装なので両者を単一機構と断定しない。データなしの場合の一般文言あり。**Implemented／一部候補生成 Verified、表示タイミング未検証**。[ローカル候補](../../Grow/Models/GrowthWorld.swift#L719)、[AI選択](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L1077)、[World](../../Grow/Features/Map/WorldView.swift#L1434)。

## FEED-002 Mimo Greeting

ローカルの100文を `morning/daytime/evening/monday/friday/saturday/sunday/learning/reflection/welcomeBack/general/monthBoundary` に分類。端末暦・時刻で5–10時台 morning、11–16 daytime、17–22 evening、その他 late night。7日以内 Evidence の有無・島スタイル、月初末、曜日・時間から優先候補を選ぶ。7日以上の再訪は welcomeBack を優先し同一訪問中の再表示を避ける。最近候補の履歴と幅を使って重複・収まりを抑え、切替は AI を呼ばない。Demo と通常の最終訪問キーは別。**Implemented／挨拶規則は自動テスト Verified。UI描画は未検証**。[Provider](../../Grow/Models/MimoGreeting.swift#L242)、[文案](../../Grow/Models/MimoGreeting.swift#L19)。

## FEED-003 朝の通知・popup

通知識別子 `grow.todayOne.morning` はローカル時刻08:00の繰り返し trigger。権限に応じ登録／取消し、v3 移行で旧同一識別子を削除。App active／background および world 更新等で再準備。直近7日最大6件、最活発 Skill・島、goal を使い、日付＋内容ハッシュで cache。AI は行動と各画面文を生成、55文字／改行等を検証。未入力・不可用・失敗時は短い共通文に fallback。午後の Mimo 開始文も同じ `MorningSuggestion` から選択。**Implemented／静的確認、OS配送・真機生成未検証**。[scheduler](../../Grow/App/GrowAppState.swift#L621)、[context](../../Grow/App/GrowAppState.swift#L698)、[lifecycle](../../Grow/App/GrowApp.swift#L78)。

## FEED-004 六領域の記録誘導

| 島 | タイトル | Placeholder |
|---|---|---|
| 学び | 今日は何を学んだ？ | 例：サービスデザインの本を1時間読んだ |
| 仕事 | 今日はどんなことに取り組んだ？ | 例：初めて会議の進行を担当した |
| 健康 | 今日は体のために何をした？ | 例：30分間ランニングをした |
| こころ | 今日はどんな気づきがあった？ | 例：自分の気持ちをゆっくり整理できた |
| 趣味 | 今日は何を楽しんだ？ | 例：公園で季節の風景を撮影した |
| 創作 | 今日は何をつくった？ | 例：イラストのラフを描いた |
| その他 | 今日は何に取り組んだ？ | 文字を入力… |

判定は domain の **名称文字列の完全一致**、styleによる一致ではない。**Implemented／静的確認**。[islandGuidance](../../Grow/Features/Map/DailyPromptModal.swift#L153)。

## FEED-005 Greeting 全文

以下は現行 `MimoGreetingData.all` から ID、カテゴリ、文面、時刻適合条件、月日条件を抽出したもの。月日 `-1` は月末、`nil` は日付指定なし。選択の優先順は FEED-002 を参照。**文案の存在・100件は自動テスト Verified、画面表示は未検証**。[原本](../../Grow/Models/MimoGreeting.swift#L19)。

| ID | Category | 文案 | 時刻 | 月日 |
|---|---|---|---|---|
| morning-01 | morning | おはよう！今日は何をしようか？ | morning | nil |
| morning-02 | morning | おはよう。どんな一日にしたい？ | morning | nil |
| morning-03 | morning | 今日の楽しみは何かある？ | morning | nil |
| morning-04 | morning | 今日はどんな一日になるかな？ | morning | nil |
| morning-05 | morning | 新しい一日、何から始めようか？ | morning | nil |
| morning-06 | morning | 今日は何をしてみたい？ | morning | nil |
| morning-07 | morning | おはよう！今日のプランは？ | morning | nil |
| morning-08 | morning | 今朝はどんな気分？ | morning | nil |
| morning-09 | morning | 今日は何か楽しみなことある？ | morning | nil |
| morning-10 | morning | ゆっくり、自分のペースで始めよう。 | morning | nil |
| daytime-01 | daytime | 今日も半分。どんな感じ？ | daytime | nil |
| daytime-02 | daytime | ちょっとひと息つかない？ | daytime | nil |
| daytime-03 | daytime | 今日は何か面白いことあった？ | daytime | nil |
| daytime-04 | daytime | 今、どんなことを考えてる？ | daytime | nil |
| daytime-05 | daytime | 午後は何をしようか？ | daytime | nil |
| daytime-06 | daytime | 何か新しい発見はあった？ | daytime | nil |
| daytime-07 | daytime | ちょっとおしゃべりしない？ | daytime | nil |
| daytime-08 | daytime | 気になること、何でも聞いてね。 | daytime | nil |
| evening-01 | evening | 今日もおつかれさま！ | evening | nil |
| evening-02 | evening | 今日はどんなことをやったの？ | evening | nil |
| evening-03 | evening | 今日のこと、少し聞かせて。 | evening | nil |
| evening-04 | evening | 今日は何かいいことあった？ | evening | nil |
| evening-05 | evening | 一緒に今日を振り返ってみる？ | evening | nil |
| evening-06 | evening | 今日、心に残ったことは？ | evening | nil |
| evening-07 | evening | 今日はどんな発見があった？ | evening | nil |
| evening-08 | evening | 明日は何をしてみたい？ | evening | nil |
| evening-09 | evening | そろそろ、ひと息つこうか。 | evening | nil |
| evening-10 | evening | 眠る前に、少しお話ししない？ | evening | nil |
| monday-01 | monday | 新しい一週間！今週のプランは？ | morning | nil |
| monday-02 | monday | 今週はどんなことをしてみたい？ | morning | nil |
| monday-03 | monday | 月曜日、自分のペースで始めよう。 | morning | nil |
| monday-04 | monday | 今週の楽しみは何かある？ | morning | nil |
| monday-05 | monday | 今週、挑戦してみたいことは？ | morning | nil |
| monday-06 | monday | 新しい一週間、何から始めようか？ | morning | nil |
| friday-01 | friday | 金曜日！週末のプランは？ | daytime, evening | nil |
| friday-02 | friday | 今週もおつかれさま！ | daytime, evening | nil |
| friday-03 | friday | もうすぐ週末。何をしようか？ | daytime, evening | nil |
| friday-04 | friday | 今週はどんな一週間だった？ | daytime, evening | nil |
| friday-05 | friday | 週末に楽しみなことはある？ | daytime, evening | nil |
| friday-06 | friday | 今週の思い出、聞かせて。 | daytime, evening | nil |
| saturday-01 | saturday | 素敵な土曜日を！今日のプランは？ | morning, daytime | nil |
| saturday-02 | saturday | 土曜日だね！今日は何をしようか？ | morning, daytime | nil |
| saturday-03 | saturday | 今日は好きなことを楽しもう。 | morning, daytime | nil |
| saturday-04 | saturday | 週末、どこか行きたい場所はある？ | morning, daytime | nil |
| saturday-05 | saturday | 今日は何か新しいことをしてみる？ | morning, daytime | nil |
| saturday-06 | saturday | のんびり過ごすのもいいね。 | morning, daytime, evening | nil |
| saturday-07 | saturday | 今日はどんな時間を過ごしたい？ | morning, daytime | nil |
| saturday-08 | saturday | 週末の楽しみ、聞かせて。 | morning, daytime, evening | nil |
| sunday-01 | sunday | 素敵な日曜日を！今日は何する？ | morning, daytime | nil |
| sunday-02 | sunday | 今日はどんなふうに過ごそうか？ | morning, daytime | nil |
| sunday-03 | sunday | 日曜日、自分の時間を楽しもう。 | morning, daytime | nil |
| sunday-04 | sunday | 今週、心に残ったことは？ | morning, daytime, evening | nil |
| sunday-05 | sunday | 来週はどんな一週間にしたい？ | morning, daytime, evening | nil |
| sunday-06 | sunday | 最近のこと、少し振り返ってみる？ | morning, daytime, evening | nil |
| sunday-07 | sunday | 今日はゆっくりお話ししない？ | morning, daytime, evening | nil |
| sunday-08 | sunday | どんな週末を過ごした？ | morning, daytime, evening | nil |
| learning-01 | learning | 最近、何か面白いことを学んだ？ | morning, daytime, evening | nil |
| learning-02 | learning | 今、知りたいことはある？ | morning, daytime, evening | nil |
| learning-03 | learning | 今日は何を学んでみたい？ | morning, daytime | nil |
| learning-04 | learning | 気になること、一緒に考えよう。 | morning, daytime, evening | nil |
| learning-05 | learning | 最近、夢中になっていることは？ | morning, daytime, evening | nil |
| learning-06 | learning | 何か新しく始めたいことはある？ | morning, daytime | nil |
| learning-07 | learning | 学んだこと、少し聞かせて。 | morning, daytime, evening | nil |
| learning-08 | learning | 次は何を勉強しようか？ | morning, daytime | nil |
| learning-09 | learning | 最近の発見を聞かせて。 | morning, daytime, evening | nil |
| learning-10 | learning | 一緒に好奇心を広げてみよう。 | morning, daytime, evening | nil |
| reflection-01 | reflection | 最近の歩み、一緒に振り返ろう。 | morning, daytime, evening | nil |
| reflection-02 | reflection | 最近、どんな変化があった？ | morning, daytime, evening | nil |
| reflection-03 | reflection | できるようになったこと、ある？ | morning, daytime, evening | nil |
| reflection-04 | reflection | 最近の挑戦について聞かせて。 | morning, daytime, evening | nil |
| reflection-05 | reflection | 心に残っている経験はある？ | morning, daytime, evening | nil |
| reflection-06 | reflection | 最近の自分について話してみる？ | morning, daytime, evening | nil |
| reflection-07 | reflection | 新しい発見、一緒に振り返ろう。 | morning, daytime, evening | nil |
| reflection-08 | reflection | 最近、うれしかったことは？ | morning, daytime, evening | nil |
| reflection-09 | reflection | これまでの歩みを見てみよう。 | morning, daytime, evening | nil |
| reflection-10 | reflection | 次はどんなことに挑戦したい？ | morning, daytime, evening | nil |
| welcomeBack-01 | welcomeBack | 久しぶり！最近どう？ | morning, daytime, evening, lateNight | nil |
| welcomeBack-02 | welcomeBack | また会えたね。元気だった？ | morning, daytime, evening, lateNight | nil |
| welcomeBack-03 | welcomeBack | 最近はどんなふうに過ごしてた？ | morning, daytime, evening, lateNight | nil |
| welcomeBack-04 | welcomeBack | 今日は何を話そうか？ | morning, daytime, evening, lateNight | nil |
| welcomeBack-05 | welcomeBack | ゆっくりお話ししよう。 | morning, daytime, evening, lateNight | nil |
| welcomeBack-06 | welcomeBack | 最近のこと、聞かせて。 | morning, daytime, evening, lateNight | nil |
| general-01 | general | 今日は何を話そうか？ | morning, daytime, evening | nil |
| general-02 | general | 何でも気軽に話してね。 | morning, daytime, evening, lateNight | nil |
| general-03 | general | 今、気になることはある？ | morning, daytime, evening | nil |
| general-04 | general | ちょっとおしゃべりしよう。 | morning, daytime, evening, lateNight | nil |
| general-05 | general | 一緒に考えてみない？ | morning, daytime, evening, lateNight | nil |
| general-06 | general | 最近、何に夢中になってる？ | morning, daytime, evening | nil |
| general-07 | general | 今日は何か聞きたいことある？ | morning, daytime, evening | nil |
| general-08 | general | これから何をしてみたい？ | morning, daytime, evening | nil |
| general-09 | general | 今、楽しみにしていることは？ | morning, daytime, evening | nil |
| general-10 | general | 何か相談したいことはある？ | morning, daytime, evening | nil |
| general-11 | general | ふと思いついたこと、聞かせて。 | morning, daytime, evening | nil |
| general-12 | general | どんな話でも聞かせてね。 | morning, daytime, evening, lateNight | nil |
| monthBoundary-01 | monthBoundary | 新しい月！今月のプランは？ | morning, daytime, evening | 1 |
| monthBoundary-02 | monthBoundary | 今月は何を楽しみたい？ | morning, daytime, evening | 1 |
| monthBoundary-03 | monthBoundary | 今月、始めてみたいことはある？ | morning, daytime, evening | 1 |
| monthBoundary-04 | monthBoundary | 今月はどんな一ヶ月だった？ | morning, daytime, evening | -1 |
| monthBoundary-05 | monthBoundary | 今月の思い出を振り返ってみる？ | morning, daytime, evening | -1 |
| monthBoundary-06 | monthBoundary | 来月はどんなことをしてみたい？ | morning, daytime, evening | -1 |

### LETTER-002 生成の開始と未読順序

World の `onAppear` と scene が `.active` に変わる時に `ensureTodayLetters` を呼ぶ。Demo ではこの自動生成を行わない。手紙一覧の各期間は `createdAt` 降順だが、未読キューは `createdAt` **昇順**（古いものから）であり、最新未読を最初に開く仕様ではない。`openLetter` の時点で readAt を更新し、閉じた後に次を表示。手動生成は画面の `generateAndSaveLetter` から行われる。**Implemented／静的確認、UI未検証**。[発火](../../Grow/Features/Map/WorldView.swift#L166)、[unread](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L356)、[queue](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L587)。
