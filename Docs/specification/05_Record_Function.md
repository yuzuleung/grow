# 05 記録機能

## REC-001 入力

World 下部 composer と島詳細の＋から文字・音声・写真を扱う。島詳細は preferred domain を渡すが、World は自動分類を使用する。録音は `AddGrowthSpeechController` の音声権限・マイク許可、録音停止後の Speech 認識を利用する。入力・写真を AI 候補へ渡し、失敗時はリトライ／手動入力を用いる。写真はカウントだけ Evidence に保存する。島から Mimo を開く場合も島文脈を渡す。**Partial：添付画像の永続化なし／静的確認**。[入力](../../Grow/Features/AddGrowth/AddGrowthView.swift#L7)、[音声](../../Grow/Features/AddGrowth/AddGrowthView.swift#L238)、[World確認](../../Grow/Features/Map/WorldView.swift#L2139)、[島詳細](../../Grow/Features/Map/IslandOverviewView.swift#L4)。

```mermaid
flowchart TD
 A[現在の入力] --> B{具体的な行動か}
 B -- 不足 --> Q[質問・補足]
 B -- 候補 --> AI[Foundation Models 整理]
 AI --> V{検証}
 V -- 失敗 --> E[再試行・手動]
 V -- 成功 --> C[候補ごとに編集・確認]
 C --> S[Evidence 保存]
 S --> M[Growth Moment]
```

## REC-002 AI 整理と確認

現在入力を分割し、候補の抜粋が入力に存在するか、タイトル・詳細・分類・数値・日付・重複を検証。選択島と関連 Skill をコンテキストとして絞る。1行動用／複数行動用の構造化 schema を選び、容量超過時はコンパクトな新 session で1回再試行する。重複懸念時には追加 audit を行う分岐がある。`quickChunks` は既定900文字、最大8分割、処理できない入力はエラーとして扱う。期間、時長はローカルパーサーとモデルの値を照合する。日付不明は質問等を通じて扱う。モデルによる出力の正しさは常に保証できない。**Implemented／ローカルルールの一部は Phase1WorldTests Verified、AI実機は未検証**。[organizeQuick](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L626)、[ローカル規則](../../Grow/Models/GrowthWorld.swift#L990)。

## REC-003 確認・保存・エラー

候補の経験・詳細・島・Skill・実施日・時間等を変更し「この足跡を残す」で保存する。複数候補の状態と current draft は確認画面で管理される。保存時は既存 Skill を再照合し、成功後 Growth Moment を示す。保存失敗は UI でエラー、未保存入力を無条件に AI 結果として保存しない。保存時に同一 draft ID を再実行しても Evidence が重複しない。**Implemented／モデルなし自動テストで一部 Verified、UI操作未検証**。[SkillExtraction](../../Grow/Features/AddGrowth/SkillExtractionView.swift#L4)、[保存](../../Grow/Features/AddGrowth/SkillExtractionView.swift#L433)、[World内確認](../../Grow/Features/Map/WorldView.swift#L2190)。

### REC-004 日付・時間の具体的な限界

`occurrence` は「今日／きょう」「昨日／きのう」「一昨日／おととい」のうち一つをローカル日付に変換する。「先週」は曜日が一つ特定でき、他の相対日が混在しない場合に曜日を解決し、単独の「先週」では正確な日付を返さない。`duration` は全角数字を正規化し、数字または一〜九の「時間」、分、英語 minutes/mins、「時間半」、時間と分を解釈し、1〜1440分に制限する。二つを超える時間表現等は確定しない。モデル値はローカル文字列解析結果と検証する。Evidence 保存時に発生日が未指定なら保存日時が使われる。**Implemented／ローカル規則の一部自動テスト Verified**。[date](../../Grow/Models/GrowthWorld.swift#L1158)、[duration](../../Grow/Models/GrowthWorld.swift#L1180)、[保存](../../Grow/Models/GrowthWorld.swift#L445)。

## REC-005 Skill 照合・島の衝突・入力画像

`matchingSkills` は `normalizedSkillName`、大小文字・全角半角・空白を正規化し、Illustrator／Adobe Illustrator、ジョギング／ジョグ／running／jogging／ランニング、walking／ウォーキング、React／React.js／ReactJS をそれぞれ同一キーにする。一意一致のみ既存 Skill を採用し、複数一致は `duplicateName`。その他の自由な意味的同義性はローカル実装で保証されず、AI が候補名を選ぶ部分に依存する。入力の直接一致・同義語・過去タイトル一致・選択島の関連 Skill を順位付けし、候補は通常12件、縮約4件、島は最大8件。入力がヒットしないとき最近の Skill を渡す。[照合](../../Grow/Models/GrowthWorld.swift#L1067)、[同義語](../../Grow/Models/GrowthWorld.swift#L1224)。

島詳細 `DailyPromptModal.organize` と Mimo summary は、AI が別の島を提案しても `defaultingToIsland` が draft を入口島に上書きする。提案名は Mimo では別途保持されるが、初期選択は入口島である。旧 `SkillExtractionView` 経路ではこの後処理を使わない。いずれも画面で編集可能。**入口島を既定にすることは要望に沿う。AI の別島候補の表示・切替方針は Product Design 要確認／実操作未検証**。[後処理](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L248)、[Quick](../../Grow/Features/Map/WorldView.swift#L2139)、[Mimo](../../Grow/Features/Map/ReflectionChatView.swift#L637)。

写真最大8枚を Picker から読み、確認画面で一時表示するが、AI の organize 引数には文字・島ID・world・言語のみで画像 Data は渡さない。画像のみの場合、入力文は写真追加を示すローカル文言に置換される。保存時は `photoCount` のみ、画像理解や添付本体の保存ではない。[World](../../Grow/Features/Map/WorldView.swift#L2139)、[legacy input](../../Grow/Features/AddGrowth/AddGrowthView.swift#L49)。

候補の重複は source・skill 等の照合で整理し、保存は draft ID が既存 Evidence ID と同じ場合に既存値を返す。**同内容を別の新しい draft ID で再入力した場合の横断的重複検出はない**。Growth Type は候補オブジェクトに存在するが、現行の主な確認UIはタイプを表示しない。[保存](../../Grow/Models/GrowthWorld.swift#L445)、[候補](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L230)。

### REC-006 複数候補・フィールド既定値

複数候補は候補番号と左右移動を表示し、`selectedCandidateIDs` に生成候補を全て入れて保存対象にする。`currentSelection` binding は定義されるが現在どちらの確認画面からも使用されず、各候補を UI で除外する toggle は確認できない。候補を除外できると断定しない。保存ループは各候補ごとに `appState.confirm` を呼ぶため、複数候補全体は一つの atomic transaction ではない。途中失敗時は先に保存した候補が残り得る。

`occurredAt` が nil の DatePicker は現在日付を表示するが、ユーザーが変更しなければ nil のまま；保存時に現在日時を使用する。duration の欄は正の整数のみを採用し、未入力・0・不正値は nil。島・Skill・経験・詳細は編集でき、本文・Skill名の空や島上限等は model が検証する。**Implemented／静的確認、複数候補の途中失敗は未実行**。[初期化](../../Grow/Features/Map/WorldView.swift#L2139)、[未使用 binding](../../Grow/Features/Map/WorldView.swift#L2038)、[保存](../../Grow/Features/Map/WorldView.swift#L2190)、[確認](../../Grow/Models/GrowthWorld.swift#L445)。

### ver7 候補ナビゲーション

World の整理確認中は背後の World の hit testing を止め、共通の候補前後ボタンに 44pt の操作領域を設ける。候補選択・保存単位・Energy は変更しない。実機・自動テストの確認範囲は [Phase 1B 回帰](../audit/08_Phase1_Data_Protection.md) を参照。
