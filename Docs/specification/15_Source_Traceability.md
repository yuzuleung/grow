# 15 ソース・トレーサビリティ

各 ID の目的、条件、入力／出力、保存、例外、テーマ差、検証状態はリンク先の章を参照。リンク先は現在 worktree の実体であり HEAD のみでは未追跡ファイルを再現できない。

| Requirement ID | 文書 | 主な Type／Function とコード |
|---|---|---|
| PROD-001 | [概要](01_Product_Overview.md) | [ContentView](../../Grow/App/GrowApp.swift#L38)、[confirm](../../Grow/Models/GrowthWorld.swift#L445) |
| PROD-002 | [概要](01_Product_Overview.md) | [GrowAppState.init](../../Grow/App/GrowAppState.swift#L176) |
| IA-001 / IA-002 / IA-003 | [情報構造](02_Information_Architecture.md) | [GrowRoute](../../Grow/App/GrowApp.swift#L629)、[WorldScene](../../Grow/Features/Map/WorldView.swift#L15) |
| DATA-001 / 003 / 004 | [データ](03_Data_Model.md) | [GrowthWorld](../../Grow/Models/GrowthWorld.swift#L363)、[GrowthEvidence](../../Grow/Models/GrowthWorld.swift#L242)、[Store](../../Grow/Models/GrowthWorld.swift#L1337) |
| DATA-002 | [データ](03_Data_Model.md) | [GrowProfile／SavedAILetter](../../Grow/App/GrowAppState.swift#L31)、[ReflectionChatDay](../../Grow/Features/Map/ReflectionChatView.swift#L23) |
| GROW-001 / 002 / 003 / 004 | [成長](04_Growth_System.md) | [IslandEnergyState](../../Grow/Models/GrowthWorld.swift#L125)、[IslandReward](../../Grow/Models/GrowthWorld.swift#L177)、[defaultEnergy](../../Grow/Models/GrowthWorld.swift#L312) |
| REC-001 / 002 / 003 / 004 | [記録](05_Record_Function.md) | [AddGrowthView](../../Grow/Features/AddGrowth/AddGrowthView.swift#L7)、[organizeQuick](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L626)、[SkillExtractionView](../../Grow/Features/AddGrowth/SkillExtractionView.swift#L4) |
| AI-001 / 002 / 003 / 004 / 005 / 006 | [Mimo・AI](06_Mimo_AI.md) | [AIExecution](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L1)、[MimoSessionController](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L282)、[mimoInstructions](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L1056)、[summarize](../../Grow/Features/Map/ReflectionChatView.swift#L637) |
| VIS-001 / 002 / 003 / 004 | [可視化](07_Growth_Visualization.md) | [ConstellationLayout](../../Grow/Models/ConstellationLayout.swift#L5)、[ConstellationGrowthTrail](../../Grow/Features/Map/IslandOverviewView.swift#L1220)、[GrowthMoment](../../Grow/Models/GrowthWorld.swift#L216) |
| HIST-001 / 002 / 003 | [履歴](08_Growth_History.md) | [RecordHistoryView](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L96)、[GrowthOverTimeView](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L422)、[IslandCalendarOverlay](../../Grow/Features/Map/IslandOverviewView.swift#L542) |
| LETTER-001 | [手紙](09_Letter_and_Feedback.md) | [AILettersView](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L654)、[generateLetter](../../Grow/App/GrowAppState.swift#L430) |
| FEED-001 / 002 / 003 | [Feedback](09_Letter_and_Feedback.md) | [GrowthFeedbackFeed](../../Grow/Models/GrowthWorld.swift#L719)、[MimoGreetingProvider](../../Grow/Models/MimoGreeting.swift#L242)、[GrowReminderScheduler](../../Grow/App/GrowAppState.swift#L621) |
| THEME-001 / 002 | [テーマ](10_Visual_Style_and_Theme.md) | [WorldVisualStyle](../../Grow/Models/WorldVisualStyle.swift#L3)、[GrowTheme](../../Grow/Resources/DesignTokens.swift#L3)、[設定画面](../../Grow/Features/Map/MeView.swift#L495) |
| SET-001 / 002 | [設定](11_Settings_and_Data_Management.md) | [MeView](../../Grow/Features/Map/MeView.swift#L5)、[島管理](../../Grow/Features/Map/MeView.swift#L565) |
| DEMO-001 / 002 | [Demo](12_Demo_Mode.md) | [DemoScenario](../../Grow/Models/GrowthWorld.swift#L1354)、[DemoDataSeeder](../../Grow/Models/GrowthWorld.swift#L1394)、[DemoScenarioManager](../../Grow/App/GrowAppState.swift#L779) |
| TECH-001 / 002 / 003 | [技術](13_Technical_Specification.md) | [project設定](../../Grow.xcodeproj/project.pbxproj#L541)、[tests](../../Tests/) |
| STATUS-001 / 002 | [状態](14_Implementation_Status.md) | 上記各項およびテスト結果 |


追加の画面 ID とテーマ調査は [画面仕様一覧](screens/00_Screen_Index.md)、[THEME-003](10_Visual_Style_and_Theme.md) を参照。GROW-005、REC-005/006、AI-007/008/009/010、VIS-005、LETTER-002、FEED-004/005、DEMO-003/004、TECH-004 の主根拠は各節末に記載。受入ケースとの対応は [17](17_Acceptance_Criteria.md)。
