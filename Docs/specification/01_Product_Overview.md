# 01 サービス概要

## PROD-001 個人の成長記録

- **目的・入力／出力**：個人が行動をテキスト、音声、写真選択や Mimo との会話から振り返り、確認した経験を島と Skill に紐づく足跡として保存し、世界・履歴・手紙等で見る。
- **起点／正常系**：初回はニックネーム・目的、Starter Island 選択を経て World に入り、World または島詳細から記録する。既存データがある場合は初回島選択を抑止する。
- **データ／境界**：AI の提案は確認前の下書きであり、保存操作で初めて Evidence が作られる。写真そのものは Evidence に保存しない（[03](03_Data_Model.md)）。
- **スタイル**：同じ成長データを島と星の外観で表示。切替は成長データのコピーではない。
- **状態**：Implemented／静的確認。実ユーザーの一連の操作は未検証。
- **根拠**：[GrowApp.ContentView](../../Grow/App/GrowApp.swift#L38)、[GrowAppState.completeStarterOnboarding](../../Grow/App/GrowAppState.swift#L262)、[GrowthWorld.confirm](../../Grow/Models/GrowthWorld.swift#L445)。

## PROD-002 実行モード

通常は本番ローカルデータを使う。DEBUG は Demo 切替と AI 診断を提供し、`EXHIBITION` 条件では Demo を初回に選ぶコードがある。現行 project の構成は Debug／Release のみだが、別の `Config/Exhibition.xcconfig` が `EXHIBITION` と専用 Bundle ID を提供する。切替時は対象 namespace を読み直す。**Implemented／静的確認、実ビルド未検証**。[初期化](../../Grow/App/GrowAppState.swift#L176)、[設定](../../Grow/Features/Map/MeView.swift#L110)、[project](../../Grow.xcodeproj/project.pbxproj#L479)。
