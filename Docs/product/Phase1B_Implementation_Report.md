# Phase 1B 実装報告

## 真機フィードバック後の変更

複数候補は現在表示中の一件ずつ保存し、成功後に次の候補を表示する。候補のスキップ・編集・追加に対応し、Mimo の保留候補も保存単位で更新する。タイトルから時間や末尾表現を除去し、独立した行動の分割を促す prompt とローカル検証を追加した。候補と既存 Evidence の写真削除は共通のサムネイル操作とし、確認画面内の固定高さスクロールを廃止した。

星図の変更は第一段階の視覚調整であり、ホームの星点に大小・明度差を付け、詳細の星群分布を楕円状に変更した。実データの対応関係は維持する。実機での密度・見え方は未検証。

最終回帰：最新コードで 10 組 CLI PASS、Debug／Release／Exhibition の iOS Simulator build PASS（各構成に AppIntents metadata extraction skipped 警告あり）。`Grow-Isolated-UI` と隔離 fixture を使った iPhone 17／iOS 26.5 の全 UI 回帰は **38 tests／0 failures**（Mock E2E 28、Recovery 5、Smoke 5）。Quick Record と Mimo の一件ずつ保存・写真割当、確認画面の主要項目、候補と編集画面の写真削除、保存失敗後の再試行、データ保護、ID 冪等性、両テーマの切替を含む。結果 `/tmp/grow-phase1b-regression.xcresult`、ログ `/tmp/grow-phase1b-regression.log`。全件実行後、旧仕様を連想させる 3 テストの名前だけを変更し、同じ assertion で再実行して 3 件 PASS（`/tmp/grow-phase1b-names.xcresult`）。前回の 35 件は変更前の履歴であり、今回の件数には含めない。

Foundation Models による多行動の実際の意味解析、真機での表示、実写真 picker・音声は未検証。ローカルの分割・タイトル検査は全ての日本語表現の意味的な分離を保証しない。Mimo／Quick Record の任意の長文や小画面では、内容量に応じた画面全体のスクロールが残る。

## 対象

ver11 の Phase 1A commit `42eca5b` を基点とする未コミットの作業ツリー。Quick Record、Mimo の確認・保存、写真添付、Evidence の編集・削除を対象とする。Energy 算式と Phase 1C の Skill 管理は変更していない。真機フィードバック後、Quick Record／Mimo 整理の実行 instructions と縮約再試行 instructions は変更した。会話返信など他の Prompt は本変更の対象外。[実装](../../Grow/Features/AddGrowth/GrowthOrganizer.swift)。

## 実装

- `DailyPromptModal` を Quick Record と Mimo の共通確認として使用する。複数候補は前後切替、個別編集・スキップ、手動候補追加が可能。保存操作は表示中の一件に適用し、成功後に次の未保存候補へ進む。整理に失敗した場合も手動入力できる。入口の島は初期値で、利用者が変更可能。
- 画面は現在の一候補を `GrowthWorld.confirmBatch`／`GrowAppState.confirmBatch` に渡し、World JSON を atomic 保存する。モデルの batch API 自体は複数件をコピー上で検証する機能を維持するが、確認画面から他の候補を同時保存しない。書込み失敗時は画面の候補と入力を保持し、保存済み draft ID の再送は重複しない。
- 各 Evidence の写真は最大 8 枚。Quick Record は候補ごとに写真を選択し、Mimo では送信済み写真から候補への割当を選ぶ。JPEG 圧縮したローカルファイルを UUID で参照する。AI に画像を渡さず、写真のみの記録生成は行わない。旧 `photoCount` しかないデータは画像を捏造しない。
- ファイル作成前に pending marker を置き、World または会話の保存後に解除する。起動時には実際の Evidence・会話・保留候補の参照を調べ、未コミット写真を回収する。参照先のファイルが存在しない World の書込みは拒否する。写真と JSON は単一のファイルシステム transaction ではなく、marker と再試行による復旧方式である。
- Island／Constellation の共通 EvidenceDisclosure と履歴から編集・削除する。編集では ID と作成日時を保持し更新日時を記録、写真と分類を変更できる。時間の変更のみ Energy を再計算し、分類変更・削除は通常の集計に反映する。新規記録の演出は行わない。
- 削除前に World に journal を保存し、会話の Evidence リンク解除、Evidence の削除、参照されていない写真の削除を順次行う。中断時は次回ロードで再開する。Skill・報酬高水位・過去の手紙と会話本文は保持する。会話の既存写真や保留候補に参照される写真は削除しない。読み取れない会話を空と見なして削除せず、影響する書込みを保護する。
- 通常モード、Demo 各シナリオ、隔離 UI テストはそれぞれの World 配下に写真を保存する。テスト用の合成写真・Mock AI は Debug と隔離 Bundle の条件下のみ利用する。

## 初回実装・受入時の検証（履歴）

- CLI 10 組 PASS：既存 8 組（World、ConstellationLayout、WorldVisualStyle、MimoGreeting、AI diagnostics、ProtectedRecovery、ReflectionChatStore、GrowthSystemV2）、および RecordBatch、EvidenceDeletionRecovery。batch の検証失敗・原本保護・再試行・ID 冪等性、画像参照、journal の中断後再試行、会話リンク、参照中写真の保護、Demo 分離を含む。
- Debug／Release／Exhibition：iOS Simulator build PASS。各構成に AppIntents metadata extraction skipped の警告あり。
- Release と Exhibition の実行ファイルを `strings` で調べ、本変更の `GROW_UI_RECORD_PHOTO`・`GROW_UI_CHAT_PHOTO`・`GROW_UI_PHOTO`、および最終受入用の `GROW_UI_FAIL_WORLD_ONCE`・`GROW_UI_FAIL_CHAT_RECORD_ONCE` が含まれないことを確認した。これは指定した識別子に対する検査である。
- 最終受入では、隔離 Simulator／Mock AI／合成写真を使って手動候補の入力・保存、複数候補の書込み失敗・写真と選択保持・再試行、Mimo 会話保存失敗後の再試行・重複防止・選択候補の再表示、History の編集・削除、画像の縮小・全画面表示を追加検証した。初回の手動候補と再表示テストは同名ボタンに対するテスト selector の曖昧さにより FAIL、selector 修正後は PASS。修正途中で中止した全体実行は PASS に含めない。
- 逐条保存への変更前の UI 全件：`Grow-Isolated-UI`・iPhone 17／iOS 26.5 の一時 Simulator で **35 tests／0 failures**（Mock E2E 25、Recovery 5、Smoke 5）。結果 `/tmp/grow-1b-complete.xcresult`、ログ `/tmp/grow-1b-complete.log`。実機 AI、音声、OS 写真選択は含まれない。

## 制約と未実施

- 実機の Foundation Models、音声認識、実 PhotosPicker、実機の強制終了・ディスク障害、VoiceOver は未実施。Mock AI の成功はモデル品質の保証ではない。
- 保存済み Evidence の編集は独立した共通 `EvidenceEditor` を使用する。時間の入力 binding、モデル検証、写真の staged 保存・参照管理、画像表示と Theme を再利用し、Quick Record／Mimo の候補確認自体は共通 `DailyPromptModal` を使う。
- `UserDefaults` は OS による永続化完了を同期的に保証できない。障害の全タイミングを実機で再現したわけではなく、journal と marker の自動テストの範囲で確認した。
- World と会話は別ストアである。Evidence 保存後に会話保存が失敗した場合、保存済みであることを示して該当候補を保持し、会話への保存が完了するまで編集・選択変更を止める。再試行時には同じ Evidence ID を再使用する。単一ストアを跨ぐ完全な atomic commit は提供しない。
