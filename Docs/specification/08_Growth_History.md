# 08 履歴と成長の振り返り

## HIST-001 記録の履歴

- **目的／入口**：Home から実際に保存された足跡と Mimo 会話を時系列で見る。
- **入力／出力**：記録種別「すべて／成長の足跡／Mimoとの会話」、日付、島フィルタ。Evidence は発生日、会話は日別履歴を基にまとめる。行には経験・島・Skill・任意時間を表示し、本文や会話は選択して確認する。
- **データ／境界**：会話は Evidence と異なる。会話が存在するだけで足跡は作られない。Phase 1B 以降の写真はローカル参照から表示できるが、旧データの枚数だけから画像は復元しない。履歴で Evidence を展開すると共通の編集／削除操作を利用できる。[REC-007](05_Record_Function.md)。
- **テーマ／状態**：共通色等による適応あり、全画面外観は実機未確認。Implemented／静的確認。
- **根拠**：[RecordHistoryView](../../Grow/Features/GrowthHistory/RecordHistoryView.swift#L5)、[会話保存](../../Grow/Features/Map/ReflectionChatStore.swift#L6)。

## HIST-002 期間の成長を振り返る

範囲は今週（本日含む直近7日）、今月（月初から）、3ヶ月（今月を含む3暦月）、半年（今月を含む6暦月）、カスタム。カスタムは開始終了を並び替え、終了日の末尾を現在以下に制限。`reflectionFacts` が指定期間内／直前期間や前後の累積を算出し、Evidence、時間、Skill、島別 Level／進捗の変化を提供する。Energy は内部計算に使用し、数値は比較UIに表示しない。AI は期間に基づく「見えてきた変化」「これからの一歩」を生成するが、失敗時もローカル事実を参照できる。**Implemented／計算の一部はモデル自動テスト、画面と AI 出力は未検証**。[範囲](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L6)、[画面](../../Grow/Features/GrowthHistory/RecordHistoryView.swift#L331)、[facts](../../Grow/Models/GrowthWorld.swift#L555)。

## HIST-003 島カレンダー

島単位 Evidence を月送りと日選択で表示し、当日の発生日に一致した記録を出す。システム Calendar／タイムゾーンを使う。データ変更はしない。**Implemented／静的確認**。[IslandCalendarOverlay](../../Grow/Features/Map/IslandOverviewView.swift#L542)。
