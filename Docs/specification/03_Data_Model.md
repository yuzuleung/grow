# 03 データモデル・永続化

## DATA-001 World、Island、Skill、Evidence

```mermaid
erDiagram
  GrowthWorld ||--o{ GrowthDomain : domains
  GrowthWorld ||--o{ GrowthSkill : skills
  GrowthWorld ||--o{ GrowthEvidence : evidence
  GrowthDomain ||--o{ GrowthSkill : domainId
  GrowthSkill o|--o{ GrowthSkill : parentSkillId
  GrowthSkill ||--o{ GrowthEvidence : skillId
  ReflectionChatDay ||--o{ ReflectionChatMessage : messages
  ReflectionChatMessage o|--o| GrowthEvidence : evidenceID
```

| 型 | 永続フィールド・意味 |
|---|---|
| `GrowthWorld` | `domains`, `skills`, `evidence` の配列。整合性検証後 JSON 保存。 |
| `GrowthDomain` | `id: String`、`name: String`、`islandStyle: IslandStyle`、`createdAt: Date`、`order: Int`。 |
| `GrowthSkill` | `id`, `domainId`, `name: String`、`parentSkillId: String?`。Subskill は別テーブルではなく同型の親参照。 |
| `GrowthEvidence` | `id`, `skillId`, `title`, `text: String`、`date: Date`（`occurredAt` 別名）、`createdAt: Date`、`durationMinutes: Int?`、`photoCount: Int`、任意 `attachmentIDs: [String]`・`legacyPhotoCount: Int`・`updatedAt: Date`、`energyValue: Int`。旧データの欠落 title は空、createdAt は date、photoCount は 0、energyValue は既存 Skill として計算。 |
| `GrowthDraft` | `id`、任意 `domainId`、`domainName`、`islandStyle`、`experienceTitle`、`skillName`、任意 `skillId`、`evidenceText`、`photoCount`、任意 `occurredAt`・`durationMinutes`・`pendingPhotos`・`pendingPhotoIndices`・`attachmentIDs`。確認前の編集可能な提案。 |
| Milestone／reward | Energy の閾値横断から導出。World に `energySchemaVersion`、島別 `historicalLevels`／`rewardFloors` を保持。旧通知高水位の UserDefaults キーは移行後も保持し、表示側は v2 キーを使う。 |

**正常系**：draft ID を Evidence ID として使い、既存 ID は再作成しない。確認画面では現在の一候補を検証し World を atomic 保存する。島削除は紐づく Skill／Evidence を削除する。島の上限は8。通常の `load()` は既定で Skill を自動統合しない。**境界**：写真はモード別 World に隣接するローカル JPEG と UUID 参照で保存し、旧 `photoCount` だけから写真を復元しない。Mimo、編集・削除も共通の添付管理を使用する。未確定ファイルには marker を付け、削除は World 内 journal で再開可能にする。**Implemented／隔離自動テスト PASS、実機未検証**。[モデル](../../Grow/Models/GrowthWorld.swift)、[保存と復旧](../../Grow/App/GrowAppState.swift)。

## DATA-002 プロフィール・会話・手紙

`GrowProfile` は `name`（既定 Yuzu）、任意 nickname、purposes 配列、任意 createdAt／avatarData、bio、任意 age／gender／interests／occupation、defaultIslandStyle（generic）、dailyPromptEnabled（true）、任意 todayOneGoal、aiOutputLanguage（automatic）。アバターは端末内の Data。`SavedAILetter` は id・scopeRawValue・任意 domainID／outputLanguageRawValue・期間開始終了・createdAt・opening／changes／remember／nextStep・usedAI・任意 readAt。

`ReflectionChatMessage` は id、role（person／mimo／savedRecord）、text、photoCount、createdAt、任意 evidenceID／attachmentIDs。`ReflectionChatDay` は日付キー、messages、任意 summary、updatedAt、任意 pendingDrafts／pendingUsedAI／pendingReplyID。summary の各フィールドは [ReflectionSummary](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L214) を参照。チャット自体と Evidence は別保存で、savedRecord の evidenceID が結びつける。

本番 World は Application Support の `Grow/world-v1.json` に atomic JSON 書込み。プロフィール・会話・手紙・外観設定等は `UserDefaults`。Demo はシナリオ別パスとキー。**Implemented／静的確認**。[Profile と Letter](../../Grow/App/GrowAppState.swift#L31)、[会話](../../Grow/Features/Map/ReflectionChatStore.swift#L6)、[namespace](../../Grow/Models/GrowthWorld.swift#L1559)。

### DATA-003 スキーマ詳細と時点

`ReflectionSummary` は `id: String`、`createdAt: Date`、`happened`、`insight`、`growthEvidence`、`relatedIsland`、`relatedSkill`、`nextStep: String`、`usedAI: Bool`、任意 `stableSkill: String`、`occurredAt: Date`、`durationMinutes: Int`、`proposedDomainID: String`、`proposedSkillID: String`。`id` と `createdAt` は作成時に生成される。[定義](../../Grow/Features/AddGrowth/GrowthOrganizer.swift#L214)。

`reflectionFacts` は、行動件数を `date` の期間で選ぶ一方、指定時点で存在した Evidence と Energy は `createdAt` を基準とする。新 Skill は期間前に Evidence がなく期間内の保存がある Skill として導出。これにより昨日の行動を今日保存した場合、行動日と増加を知り得た時点は異なる。**Implemented／静的確認**。[計算](../../Grow/Models/GrowthWorld.swift#L555)。

### DATA-004 派生データ

`GrowthReflectionFacts` は期間開始／終了、期間内・直前のEvidence数、活動日数、活発な領域、新しい成長方向、島別変化、時系列 trail、記録された合計分と時間のある記録数、Level Up、Milestone を保持する派生値。`GrowthReflectionDomainChange` は島 ID／名称／style、前後 Level・Energy、期間 Evidence 数、新Skill、最新 Evidence を保持。`GrowthSpotSnapshot` は Skill／Domain ID、名称、Evidence 数、最新本文と日付を持ち、0／1／2～3／4件以上で seed／sprout／leafy／blooming を導出する。いずれも独立した正本テーブルではない。**Implemented／計算の一部自動テスト Verified**。[構造](../../Grow/Models/GrowthWorld.swift#L61)、[facts](../../Grow/Models/GrowthWorld.swift#L666)。

### ver7 作業中の保護（2026-12-08）

Profile／Letter／Chat の UserDefaults 読み込み失敗時、対象の既存値への保存を拒否し、警告する実装を追加。存在しないキーと不正な値を区別する。復元専用 UI と実機復旧確認は未実装・未実施。詳細は [作業記録](../audit/08_Phase1_Data_Protection.md)。

2026-12-08 追補：UserDefaults adapter の保存成否は同期的に保証されない。読み出し失敗時には書込みをロックし、明示的な再読み込みで確認する。Chat はその後に画面を開き直す。上記挙動は UI・実機では未検証。[検証・未完了項目](../audit/08_Phase1_Data_Protection.md)。

2026-12-08 収尾：保護中の Profile／Letter に未保存変更がある場合、再読み込みとデータコンテキスト切替を拒否する。保持はメモリ内であり、終了をまたぐ永続保持・利用者が選択して復元する UI は未実装。UI・実機検証は未完了。[監査記録](../audit/08_Phase1_Data_Protection.md)。
