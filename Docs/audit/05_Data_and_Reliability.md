# 05 データ整合性・信頼性・プライバシー

## AUDIT-DATA-001 旧名移行が実ユーザー名にも適用される

- **状態／優先度／重大度**：Confirmed（コード条件）・P1・高。[loadProfile](../../Grow/App/GrowAppState.swift#L570) は読み込んだ `name` が「あゆみ」または `Ayumi` の場合、一律に `Yuzu` に置換する。意図された旧placeholderか本人が入力した名前かの判別はない。ロード直後のメモリ上の名前の変更はコードから確認できる。復号後に再保存すれば変更が永続化され得るが、実ユーザーの既存データは閲覧・操作していない。
- **影響**：該当する名前を持つ利用者の表示と後続プロフィール更新。privacy のため実データの該当有無は不明。
- **提案／リスク／利益**：自動置換を止めるか、バージョン／明示的な migration marker と本人確認できる根拠を基にする。既に誤変換されたデータの復元を推測で行わない。移行条件を変えると旧placeholder修復が止まるリスク。本人の名前を守る利益。
- **回帰**：旧placeholder・実名の両ケース、再起動・保存後再起動、nicknameとの整合、Demo隔離。

## AUDIT-DATA-002 復号失敗と空状態の混同

- **状態／優先度／重大度**：Confirmed（分岐）／実データ損傷は未再現・P1・高。[profile／letters](../../Grow/App/GrowAppState.swift#L570)、[ReflectionChatStore.all/save](../../Grow/Features/Map/ReflectionChatView.swift#L48) は decode 失敗を既定値／空配列として扱う。後に `saveProfile`／`persistLetters`／`save` が書けば、元の読めなかった同じ key の値を置換し得る。World JSON は別途 `loadFailed` で更新を拒否する防御がある。
- **影響**：データ不整合時にエラーを通知せず、追加保存で復旧可能な情報を失う可能性。UserDefaults の成功保証やOS破損の発生率は本監査で未測定。
- **提案／リスク／利益**：未存在／復号失敗／I/O失敗を分け、元データを保護し、明示的リカバリー導線を設ける。移行の誤判定で既存ユーザーをブロックする危険。復旧可能性と診断が利益。
- **回帰**：壊れた・旧 schema・空・不足 key、保存失敗、アプリ再起動、Demo別 key、Worldの保護を維持。

## AUDIT-DATA-003 複数候補の途中保存

- **状態／優先度／重大度**：Confirmed（順次処理）・P1・中〜高。[DailyPromptModal](../../Grow/Features/Map/WorldView.swift#L2190) と [SkillExtractionView](../../Grow/Features/AddGrowth/SkillExtractionView.swift#L433) は候補ごとに `appState.confirm` を呼び、その都度 atomic JSON write。2件目以降が失敗すると成功済み候補は戻らない。`GrowthWorld.confirm` の同じ draft ID 防重は有効。
- **影響**：まとめて保存した認識と部分保存が異なる可能性。実際の失敗注入は未実施。
- **提案／リスク／利益**：要求される単位を明確化し、候補群を単一 transaction とするか、部分成功を明示して再試行状態を永続化。ID・通知・Moment順序を変える危険。混乱と重複の低減が利益。
- **回帰**：1件目成功・2件目失敗、同ID再送、複数島・新Skill・レベルアップ、画面終了／再起動。

## AUDIT-DATA-004 Demo 中の既存通知

- **状態／優先度／重大度**：Potential・P2・中。[refreshMorningReminder](../../Grow/App/GrowAppState.swift#L498) は Demo 時に早期 return し、既に通常モードで予約済みの `grow.todayOne.morning` を同分岐で取消しない。先行予約が存在する場合に展示中も配送される可能性。実際の通知を発火していない。
- **影響**：Demoで実ユーザー向けの文面が見える可能性。Exhibition は別 Bundle ID であり通常アプリとはOSコンテナが別。
- **提案／リスク／利益**：Demo移行時の予約扱いを決め、必要なら取消し／復帰時再予約。許可や本人の通知設定が失われる危険。展示時のプライバシーが利益。
- **回帰**：通常で予約→Demo→08:00→通常復帰、拒否／未許可、Exhibition別bundle。

## AUDIT-DATA-005 画面離脱と非同期結果

- **状態／優先度／重大度**：Potential・P2・中。[ReflectionChatView.requestReply](../../Grow/Features/Map/ReflectionChatView.swift#L578) は unstructured Task、`onDisappear` は主に録音停止、[persist](../../Grow/Features/Map/ReflectionChatView.swift#L708) は Demo epoch を照合する。同 epoch の離脱・再入場時の古い task の結果や保存競合を本監査では再現していない。手紙は context revision、QuickのUIにはキャンセル確認がある。
- **影響**：遅い生成完了時の古い状態書戻し、画面間競合、無駄な推論の可能性。実際の損失は未確認。
- **提案／リスク／利益**：request ID・epoch・topic／view lifecycle を単位に task を追跡し、キャンセルと最新結果のみ保存する契約をテストから導入。長い回答・retry保持を壊すリスク。競合と資源浪費の低減が利益。
- **回帰**：送信中閉じる／再入場、日変更、Demo reset、summary timeout、retry、古い返信の保存有無。

## AUDIT-DATA-006 プライバシー・エラー観測

- **状態／優先度／重大度**：Potential・P2・中。[AIExecution](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L69) の通常 Debug log はメタデータ中心で、生出力捕捉は明示的な Debug のメモリ機能。profile／chat／letter は UserDefaults、world は Application Support に保存され、通知登録は `try?` で失敗を捨てる。[scheduler](../../Grow/App/GrowAppState.swift#L621)。OS暗号化、バックアップ、クラッシュレポート、Speechの実際の処理場所はこの静的調査で断定不可。
- **影響**：機密情報の扱いと通知未登録のユーザー体験が不明確。コードからネットワーク通信なしと全SDK動作を保証できない。
- **提案／リスク／利益**：OS data protection／バックアップ設定・permission・ログ方針を実機・設定で確認し、通知登録失敗を安全なメタデータとして追跡。内容をログへ出さない。過度な通知やユーザー情報記録の危険。監査性とプライバシーの改善。
- **回帰**：通知拒否／失敗、DEBUG／Releaseログ、バックアップ／復元、写真・音声許可、データ削除とDemo分離。
