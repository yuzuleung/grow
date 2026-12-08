# 04 性能・軽量化

## 実測と未測定

`du -sk` による作業ツリー `Grow/Resources/Images` は 81,336 KiB、`Assets.xcassets` は 3,228 KiB。今回 Debug Simulator のビルド成果物 `Grow.app` は 120,512 KiB（ファイルシステム割当量、`du -sk`）、その `Grow.debug.dylib` は 39,144 KiB、`kraft_letter_paper.png` は 4,284 KiB。実測したのはローカルの非署名 Debug Simulator 成果物であり、Release archive、App Store 配信サイズ、圧縮サイズ、起動時間、RAM、FPS、電力ではない。起動・描画・入力遅延の数値は取得していない。

## AUDIT-PERF-001 配列の繰返し検索

- **状態／優先度／重大度**：Potential・P2・中。[growthSpots](../../Grow/Models/GrowthWorld.swift#L377) は skill ごとに evidence を filter/sort、[IslandSkillOverview](../../Grow/Features/Map/IslandOverviewView.swift#L1122) は sort comparator 内でも filter/max を繰返す。[ConstellationLayout.groups](../../Grow/Models/ConstellationLayout.swift#L43) は domain ごとの抽出と skill ごとの全 evidence filter を行う。
- **影響**：データが大きい時に view 再計算・スクロール・AIコンテキスト作成のコストが増える可能性。遅延実測なし。
- **提案／リスク／利益**：world revision ごとの索引（skillID／domainID・日付）や集約 snapshot を測定後に導入。更新忘れ・古いデータ・並び順変更に注意。走査とソート回数の削減が見込まれる。
- **回帰**：AC-011〜014／019、日付順・同時刻・大量追加・削除・時点比較。Instruments で前後比較。

## AUDIT-PERF-002 画像の decode・描画

- **状態／優先度／重大度**：Potential・P2・中。`MimoGIFPlayer.configure` は全 frame を読み、[VisibleIslandImageCache](../../Grow/Features/Map/WorldView.swift#L981) は最初の level 画像に対して主 actor で RGBA 全画素を走査し静的 dictionary に保持。[GIF](../../Grow/Features/Map/WorldView.swift#L752)。
- **影響**：初回表示の処理時間やメモリ上昇の可能性。停止・Reduce Motion の制御は存在し、実害とピーク値は未測定。
- **提案／リスク／利益**：端末で Time Profiler／Allocations を先に測り、必要時に事前クロップ・間引き・bounded cache を検討。見かけのサイズ・フレーム速度・再生停止条件を壊すリスク。起動・メモリ改善が期待できる。
- **回帰**：全島画像・高Lv6島・GIF開始停止・背景復帰・Reduce Motion、複数画面サイズ。

## AUDIT-PERF-003 同期永続化・データ集約

- **状態／優先度／重大度**：Potential・P2・中。[GrowAppState.update](../../Grow/App/GrowAppState.swift#L489) は main actor 上で world を複製・検証し JSON atomic write、[ReflectionChatStore.save](../../Grow/Features/Map/ReflectionChatView.swift#L48) は全日を読み直し再encode。各操作のサイズと時間は未測定。
- **影響**：大量履歴や連続入力時に UI 停滞の可能性。1件当たり atomic write と idempotency は保護として重要。
- **提案／リスク／利益**：データ件数別に signpost と Instruments を用い、必要なら直列書込み・差分保存や cache を検討。順序・クラッシュ復旧・データ整合の退行リスクが高い。実測の遅延／I/O低減が利益。
- **回帰**：AC-005／008／013／019、連続保存・失敗注入・再起動・Demo分離。

## AUDIT-PERF-004 Task・パッケージ

- **状態／優先度／重大度**：Potential・P2・低〜中。World の10秒 greeting と30秒 feedback、`ensureTodayLetters` の appear／active 呼出し、背景 AI がある。[World](../../Grow/Features/Map/WorldView.swift#L166)、[letter task dedup](../../Grow/App/GrowAppState.swift#L430)、[scheduler](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L176)。task key・cancellation・優先queueは既存の対策。
- **影響**：冗長な入力計算、起動／復帰時の競合や電力使用はあり得るが未測定。付属資源の実使用率は未確定。
- **提案／リスク／利益**：task数、queue時間、開始／終了、archive中の resource を測定し、必要分だけ統合・除外する。既存の未読・通知・promptタイミング変更に注意。遅延・容量改善を評価できる。
- **回帰**：AC-015／018／021、バックグラウンド移行・取消・再起動、Release実機。
