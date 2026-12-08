# 02 共通コンポーネント・重複

## AUDIT-COMP-001 候補確認と保存フローの重複

- **状態／優先度／重大度**：Confirmed・P2・中。[DailyPromptModal](../../Grow/Features/Map/WorldView.swift#L1481) と [SkillExtractionView](../../Grow/Features/AddGrowth/SkillExtractionView.swift#L4) に編集・候補・保存状態が別々にあり、[ReflectionSummaryReview](../../Grow/Features/Map/ReflectionChatView.swift#L820) にも別の確認フローがある。`isNewSkillProposal`、`GrowthWorld.confirm`、音声 controller は既に共通。
- **影響**：検証、既定島の取り扱い、エラー時の差異が生じ得る。たとえば入口島への `defaultingToIsland` の適用は実行経路で異なる。すべてを同一のUIにすべきという意味ではない。
- **提案／リスク／利益**：有効な到達経路を確認し、同じ候補編集・validation・保存結果の小さな presenter/service を共有し、画面は個別に残す。既定島、新Skill確認、pendingDraft、成功時の挙動変更に注意。回帰の重複削減が利益。
- **回帰**：AC-003〜008／022、手動／AI失敗、複数候補・部分失敗、島／World入口、Mimo。

## AUDIT-COMP-002 島と星の合理的な差

- **状態／優先度／重大度**：Confirmed・P3・低。[IslandSkillOverview](../../Grow/Features/Map/IslandOverviewView.swift#L1111) は Skill 一覧と selection を共有し、[EvidenceDisclosure](../../Grow/Features/Map/IslandOverviewView.swift#L1304) を両軌跡が再利用。島の footstep と星の anchor／line は異なる描画を使う。
- **影響**：本文・日付・選択は共有される一方、描画のテーマ差は自然。星の点／線の連動には layout 計測が必要。
- **提案／リスク／利益**：本文や入力操作だけを共通とし、星域と島画像を無理に統合しない。抽象化すると配置・アニメーション破綻の危険。現在の共有を維持するのが低リスク。
- **回帰**：AC-011／013／021、展開中の高さ変化、VoiceOver、両テーマ。

## AUDIT-COMP-003 UI基盤の適用範囲

- **状態／優先度／重大度**：Potential・P2・中。[GrowButton](../../Grow/Components/GrowButton.swift#L1)、[GrowCardBackground](../../Grow/Resources/DesignTokens.swift#L92)、[VoiceRecordingContent](../../Grow/Features/AddGrowth/AddGrowthView.swift#L456) はあるが各画面に個別 capsule、focus、余白や色が存在する。
- **影響**：星テーマの白背景／白文字などの不整合を局所修正し続ける可能性。固定値全てが問題というわけではない。
- **提案／リスク／利益**：頻繁に再使用する入力・モーダル・主副ボタンの semantic token と theme API を少数導入し、既存画面を段階的に移行。画面ごとの可読性・タップ面積変更を避ける。アクセシビリティと色の一貫性が利益。
- **回帰**：AC-003／016／021、Dynamic Type、写真・音声・キーボード、両スタイル。

Home、History、Calendar、Letter、Mimo は同じ業務データ・theme を共有するが、各表示の情報とライフサイクルは異なる。共通化の候補は検証済みの表示要素や処理であり、画面や星座・島を一つの万能 View にすることは推奨しない。[calendar](../../Grow/Features/Map/IslandOverviewView.swift#L542)、[history](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L96)、[letter](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L654)、[chat](../../Grow/Features/Map/ReflectionChatView.swift#L89)。
