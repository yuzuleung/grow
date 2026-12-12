# 05 記録機能

## REC-001 入力

World 下部 composer と島詳細の＋から文字・音声・写真を扱う。島詳細は preferred domain を渡すが、World は自動分類を使用する。録音は `AddGrowthSpeechController` の音声権限・マイク許可、録音停止後の Speech 認識を利用する。テキストを AI に渡し、失敗時はリトライ／手動入力を用いる。写真は選択候補にローカル添付する。島から Mimo を開く場合も島文脈を渡す。**Implemented：Quick Record と Mimo は共通の確認・保存を使用。実機の音声・写真選択は未検証**。[入力](../../Grow/Features/Map/WorldView.swift)、[音声](../../Grow/Features/AddGrowth/AddGrowthView.swift)、[確認](../../Grow/Features/Map/DailyPromptModal.swift)、[島詳細](../../Grow/Features/Map/IslandOverviewView.swift)。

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

現在入力を分割し、候補の抜粋が入力に存在するか、タイトル・詳細・分類・数値・日付・重複を検証。選択島と関連 Skill をコンテキストとして絞る。1行動用／複数行動用の構造化 schema を選び、容量超過時はコンパクトな新 session で1回再試行する。重複懸念時には追加 audit を行う分岐がある。`quickChunks` は既定900文字、最大8分割、処理できない入力はエラーとして扱う。期間、時長はローカルパーサーとモデルの値を照合する。日付不明は質問等を通じて扱う。モデルによる出力の正しさは常に保証できない。**Implemented／ローカルルールの一部は Phase1WorldTests Verified、AI実機は未検証**。[organizeQuick](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L402)、[ローカル規則](../../Grow/Models/GrowthWorld.swift#L990)。

経験タイトルは時間と末尾の「やりました」等を取り除き、実際の行動時間は時間欄に保存する。独立行動は候補ごとに分けるようモデルに指示し、明確な区切りと結合タイトルはローカルでも検査する。任意の自然文を常に正しく意味分割できる保証はなく、実機モデルでの検証が必要である。

## REC-003 確認・保存・エラー

候補の経験・詳細・島・Skill・実施日・時間等を変更し、「この足跡を残す」で現在の一候補を保存する。複数候補の状態と current draft は確認画面で管理される。保存時は既存 Skill を再照合し、未保存候補が残る場合は次を表示し、最後の保存では Growth Moment を示す。保存失敗は UI でエラー、未保存入力を無条件に AI 結果として保存しない。保存時に同一 draft ID を再実行しても Evidence が重複しない。**Implemented／自動テストの範囲は実装報告を参照、実機AI未検証**。[World内確認](../../Grow/Features/Map/WorldView.swift)、[Mimo確認](../../Grow/Features/Map/ReflectionChatView.swift)。

### REC-004 日付・時間の具体的な限界

`occurrence` は「今日／きょう」「昨日／きのう」「一昨日／おととい」のうち一つをローカル日付に変換する。「先週」は曜日が一つ特定でき、他の相対日が混在しない場合に曜日を解決し、単独の「先週」では正確な日付を返さない。`duration` は全角数字を正規化し、数字または一〜九の「時間」、分、英語 minutes/mins、「時間半」、時間と分を解釈し、1〜1440分に制限する。二つを超える時間表現等は確定しない。モデル値はローカル文字列解析結果と検証する。Evidence 保存時に発生日が未指定なら保存日時が使われる。**Implemented／ローカル規則の一部自動テスト Verified**。[date](../../Grow/Models/GrowthWorld.swift#L1158)、[duration](../../Grow/Models/GrowthWorld.swift#L1180)、[保存](../../Grow/Models/GrowthWorld.swift#L445)。

## REC-005 Skill 照合・島の衝突・入力画像

`matchingSkills` は `normalizedSkillName`、大小文字・全角半角・空白を正規化し、Illustrator／Adobe Illustrator、ジョギング／ジョグ／running／jogging／ランニング、walking／ウォーキング、React／React.js／ReactJS をそれぞれ同一キーにする。一意一致のみ既存 Skill を採用し、複数一致は `duplicateName`。その他の自由な意味的同義性はローカル実装で保証されず、AI が候補名を選ぶ部分に依存する。入力の直接一致・同義語・過去タイトル一致・選択島の関連 Skill を順位付けし、候補は通常12件、縮約4件、島は最大8件。入力がヒットしないとき最近の Skill を渡す。[照合](../../Grow/Models/GrowthWorld.swift#L1067)、[同義語](../../Grow/Models/GrowthWorld.swift#L1224)。

島詳細 `DailyPromptModal.organize` と Mimo summary は、AI が別の島を提案しても `defaultingToIsland` が draft を入口島に上書きする。提案名は Mimo では別途保持されるが、初期選択は入口島である。いずれも画面で編集可能。**入口島を既定にすることは要望に沿う。AI の別島候補の表示・切替方針は Product Design 要確認／実操作未検証**。[後処理](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L24)、[Quick](../../Grow/Features/Map/DailyPromptModal.swift#L733)、[Mimo](../../Grow/Features/Map/ReflectionChatView.swift#L545)。

写真最大8枚を Picker から読み、候補ごとに添付を選択できる。AI に画像 Data は渡さず、画像のみの記録生成は受け付けない。新規添付は JPEG と UUID 参照として保存し、旧 `photoCount` のみのデータに画像を捏造しない。Mimo の写真も永続化し、候補への割当を選択できる。保存済み Evidence の添付を追加・削除、閲覧、編集できる。[確認](../../Grow/Features/Map/DailyPromptModal.swift)。

候補の重複は source・skill 等の照合で整理し、保存は draft ID が既存 Evidence ID と同じ場合に既存値を返す。**同内容を別の新しい draft ID で再入力した場合の横断的重複検出はない**。Growth Type は候補オブジェクトに存在するが、現行の主な確認UIはタイプを表示しない。[保存](../../Grow/Models/GrowthWorld.swift#L445)、[候補](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L6)。

### REC-006 複数候補・フィールド既定値

複数候補は候補番号と左右移動を表示する。保存ボタンは現在表示中の一候補だけを保存し、成功後は次の未保存候補を表示する。候補ごとのスキップと手動追加が可能。保存失敗時は候補と編集内容を保持する。

Mimo の場合、World 保存後に別ストアの会話保存が失敗したときは、その旨を表示して保存済み候補を保持し、会話保存が完了するまで編集・選択変更を止める。再試行は同じ Evidence ID を使うため重複生成しない。会話保存にも成功した後に完了画面へ進む。両ストアを跨ぐ単一の atomic transaction ではない。[実装](../../Grow/Features/Map/ReflectionChatView.swift)。

`occurredAt` が nil の DatePicker は現在日付を表示するが、ユーザーが変更しなければ nil のまま；保存時に現在日時を使用する。duration の欄は正の整数のみを採用し、未入力・0・不正値は nil。島・Skill・経験・詳細は編集でき、本文・Skill名の空や島上限等は model が検証する。**Implemented／batch の失敗・再試行は自動テスト、実機操作は未検証**。[確認](../../Grow/Features/Map/DailyPromptModal.swift)、[保存](../../Grow/Models/GrowthWorld.swift)。

### ver7 候補ナビゲーション

World の整理確認中は背後の World の hit testing を止め、共通の候補前後ボタンに 44pt の操作領域を設ける。最新仕様では候補を一件ずつ確認・保存し、Energy 算式は維持する。

### REC-007 保存済み Evidence の管理（Phase 1B）

Island／Constellation の共通 EvidenceDisclosure と History から編集または確認後の削除を行う。編集は ID・作成日時を保持し、時間変更時のみ Energy を再計算する。分類変更は参照先を移す。削除は Skill・報酬履歴・手紙・元会話を保持し、会話の無効な Evidence ID を解除する。写真の削除は他の Evidence／会話／未確定候補からの参照を確認する。World 保存後の中断に備え journal によって再開し、異常時には更新を保護する。[共通 UI](../../Grow/Features/Map/IslandOverviewView.swift)、[操作](../../Grow/App/GrowAppState.swift)、[復旧](../../Grow/Features/Map/ReflectionChatStore.swift)。
