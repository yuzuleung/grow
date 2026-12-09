# 11 設定・データ管理

## SET-001 プロフィール・設定

自分と設定からプロフィール編集（名前、自己紹介、年齢、性別、興味、職業、アバター）、島管理、好み、通知、AI出力言語、世界のスタイル、アプリ情報に入る。設定変更は `GrowAppState` を通じ `UserDefaults` に保存し、通知設定や今日の意図の変更は reminder 再準備を行う。UI の locale は Japanese presentation、AI出力言語は別設定。アバターは小さく加工して保存する。**Implemented／静的確認、各設定画面の操作は未検証**。[MeView](../../Grow/Features/Map/MeView.swift#L5)、[profile editor](../../Grow/Features/Map/MeView.swift#L395)、[保存](../../Grow/App/GrowAppState.swift#L289)。

## SET-002 島の管理・データ境界

島の追加・名称等の編集、削除確認がある。島の削除は配下 Skill と Evidence を削除するため破壊的である。既定上限8、重複名は検証する。World Store 読み込みエラー時は `loadFailed` とエラー表示を設定し、更新を拒否して空データによる上書きを避ける。Demo 切替・Reset は別 namespace の world／profile／conversation／letters を対象とする。**Implemented／world 整合性の自動テスト Verified、実データ削除操作は未実施**。[管理](../../Grow/Features/Map/MeView.swift#L565)、[削除](../../Grow/Models/GrowthWorld.swift#L434)、[安全な更新](../../Grow/App/GrowAppState.swift#L489)。

### 保護データの再読み込み（SET-002）

Profile・Letter・Chat の読取異常時、元値を変更せず対象の保存を保護し、再読み込みを提示する。Profile または Letter に未保存の変更がある場合は「キャンセル」「変更を破棄して再読み込み」で確認する。確認後も、対象データが欠落・破損している等でいずれかの読取が失敗すれば、既存のメモリ内容と保護状態を維持する。全対象を読めた場合に限り Profile／Letter を更新し、Chat は画面を開き直して読む。`UserDefaults.set` はディスクへの同期保存成功を返さないため、永続化の絶対保証や自動復元は行わない。[ProtectedDefaults](../../Grow/Models/GrowthWorld.swift)、[再読み込み](../../Grow/App/GrowAppState.swift)、[確認](../../Grow/App/GrowApp.swift)。検証と未実施項目は [Phase 1C](../audit/08_Phase1_Data_Protection.md) を参照。
