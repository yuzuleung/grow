# 10 Visual Style・Theme

## THEME-001 選択と保存

`WorldVisualStyle` は `island`／`constellation`、未知・未設定値は island。`grow.worldVisualStyle.v1` を `@AppStorage` に保存し `ContentView` が `GrowTheme` を environment に渡す。Constellation では dark color scheme を設定。設定ページは選択時に launch argument override を除去し、保存値を更新する。Demo namespace ではなく共通選択のためシナリオ変更で成長データを複製しない。**Implemented／resolve・保存・namespace 隔離のモデルテスト Verified、画面操作／再起動未検証**。[定義](../../Grow/Models/WorldVisualStyle.swift#L3)、[ルート](../../Grow/App/GrowApp.swift#L38)、[選択](../../Grow/Features/Map/MeView.swift#L495)。

```mermaid
stateDiagram-v2
  [*] --> Island: 未設定・不正値
  Island --> Constellation: 設定で選択
  Constellation --> Island: 設定で選択
  Island --> Island: App再起動
  Constellation --> Constellation: App再起動
```

## THEME-002 共通テーマと適用範囲

`GrowTheme` は background／surface／text／secondaryText／accent／border および既存の共通色を定義し、各 View が environment から取得する。設定値の読み出しと注入は `ContentView` に集約し、設定画面は同じ保存キーを更新する。`GrowSeaBackground` 等で星の背景に分岐する。World・島詳細は明確なスタイル分岐を持つ。Mimo、記録確認、Home、履歴、手紙、設定等には共通色の使用と個別の色／画像置換が混在する。全画面で海・灯台等が完全に除去されたことや、OS sheet の全表示色が統一されたことは静的確認だけでは証明できない。

| 領域 | 実装の確認 | 実画面検証 |
|---|---|---|
| World／島詳細 | 独立した描画分岐 | 未実施 |
| 共通 background／colors／button | トークン導入 | 未実施 |
| Quick Record／Mimo／History／Letter／Settings／Home | 個別の色・素材分岐あり、旧コンポーネントも存在 | 網羅確認未実施 |
| system picker／permission dialog | OS 表示 | 未実施 |

**Partial／静的確認**。[tokens](../../Grow/Resources/DesignTokens.swift#L3)、[画像のテーマ分岐](../../Grow/Features/Map/HomeMapView.swift)、[star World](../../Grow/Features/Map/ConstellationWorldView.swift#L42)、[shared evidence](../../Grow/Features/Map/IslandOverviewView.swift#L1304)。

## THEME-003 画面・Modal 別の静的適用調査

以下の「部分」はトークンや条件分岐の存在を示し、画面全体の視認性や海素材の完全除外を保証しない。検証状態はすべて Not verified。

| Screen ID | 対象 | 静的な差異・残存 | 状態 |
|---|---|---|---|
| [SCR-001](screens/SCR-001.md) | 初回パーソナライズ | GrowSeaBackground と共通色。星テーマの全面検証なし。 | 部分／共通 |
| [SCR-002](screens/SCR-002.md) | 初回の島選択 | 共通背景・候補タイル。両テーマ実描画未確認。 | 部分／共通 |
| [SCR-003](screens/SCR-003.md) | World | Island は海とGIF、Constellation は独立背景・星図。同じ入力とデータ。 | 独立分岐 |
| [SCR-004](screens/SCR-004.md) | Home | 島は部屋の画像、星は共通背景と線画 SF Symbols。 | 独立分岐 |
| [SCR-005](screens/SCR-005.md) | 島詳細 | 島は水彩島と足跡、星は深青背景・星域・折線。共通 EvidenceDisclosure。 | 独立分岐 |
| [SCR-006](screens/SCR-006.md) | 島カレンダー | 共通 overlay と GrowTheme／tint の部分対応。白系装飾あり。 | 部分／共通 |
| [SCR-007](screens/SCR-007.md) | 島の記録入力 | DailyPromptModal は共通背景にテーマ分岐あり、部分適配。 | 部分／共通 |
| [SCR-008](screens/SCR-008.md) | Quick Record 整理・確認 | DailyPromptModal 共通、部分的な背景・色分岐。全面実証なし。 | 部分／共通 |
| [SCR-009](screens/SCR-009.md) | 音声入力状態 | VoiceRecordingContent と共通色。OS権限画面はOS依存。 | 部分／共通 |
| [SCR-010](screens/SCR-010.md) | 写真選択 | system PhotosPicker。両スタイルの外観はOS依存。 | OS依存 |
| [SCR-011](screens/SCR-011.md) | Growth Moment | 共通 overlay、Constellation は theme.surface 等に分岐。絵・動作は未実機確認。 | 部分／共通 |
| [SCR-012](screens/SCR-012.md) | 島の報酬 | 共通の報酬画面。画像の星テーマ代替は BundlePNGImage 依存。 | 部分／共通 |
| [SCR-013](screens/SCR-013.md) | Mimo 会話 | GrowSeaBackground／GrowTheme がテーマ分岐。bubble等の固定色も残る。 | 部分／共通 |
| [SCR-014](screens/SCR-014.md) | Mimo 振り返り確認 | 共通 sheet とテーマ色を利用、OS presentation と個別色は未実証。 | 部分／共通 |
| [SCR-015](screens/SCR-015.md) | Mimo 過去会話 | SCR-013 と同じ表示。 | 部分／共通 |
| [SCR-016](screens/SCR-016.md) | 記録の履歴 | 共通背景・色、一部白色 capsule が残る。 | 部分／共通 |
| [SCR-017](screens/SCR-017.md) | 履歴の会話詳細 | 共通色とテキスト。星テーマ全体未検証。 | 部分／共通 |
| [SCR-018](screens/SCR-018.md) | 成長を振り返る | 共通テーマ色を使用するが、白系 capsule 等が残る。 | 部分／共通 |
| [SCR-019](screens/SCR-019.md) | AIからの手紙 | 共通背景・文字、手紙紙面はテーマ分岐あり。 | 部分／共通 |
| [SCR-020](screens/SCR-020.md) | 手紙の表示 | LetterPopupCard／LetterPaper が共通 theme を参照。 | 部分／共通 |
| [SCR-021](screens/SCR-021.md) | 自分と設定 | GrowSeaBackground／GrowTheme 共通、白系 border など残存。 | 部分／共通 |
| [SCR-022](screens/SCR-022.md) | プロフィール編集 | 共通入力・背景。星テーマ個別検証なし。 | 部分／共通 |
| [SCR-023](screens/SCR-023.md) | 世界のスタイル | 各 preview は対象スタイルを局所描画。選択画面自体は現テーマ。 | 独立分岐 |
| [SCR-024](screens/SCR-024.md) | 島の管理 | 共通色・背景。sheetの外観は未実証。 | 部分／共通 |
| [SCR-025](screens/SCR-025.md) | 島の編集・削除確認 | 共通 modal と system confirmation dialog。 | 部分／共通 |
| [SCR-026](screens/SCR-026.md) | 通知設定 | 共通背景／色と system controls。 | 部分／共通 |
| [SCR-027](screens/SCR-027.md) | AI言語・パーソナライズ・情報 | 共通色・入力と system controls。 | 部分／共通 |
| [SCR-028](screens/SCR-028.md) | Demo・AI Debug | 設定共通色／system List。Release 通常入口なし。 | 部分／共通 |
| [SCR-029](screens/SCR-029.md) | 初回／日次 Prompt | 共通 modal、固定色と背景画像分岐が混在。 | 部分／共通 |
| [SCR-030](screens/SCR-030.md) | 共通エラー・権限 dialog | アプリalertはtint、system dialogはOSが決定。 | OS依存 |

## 2026-12-07 テーマ回帰

独立 Bundle ID・Demo で島→星→島を操作し、星選択後のアプリ再起動で選択の維持、6島の Level と進捗の一致を Simulator の表示で確認した。星詳細の Evidence 一件展開と日暦を確認。期間振り返り・手紙種別の未選択 capsule を 当時の共通テーマ色に変更し、成長 Moment の星テーマ主ボタン文字を白にした。両テーマの全ページ・全Modal、キーボード、VoiceOver、各画面サイズは未実行。対象外の見た目を変更したとは扱わない。[期間選択](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L505)、[手紙種別](../../Grow/Features/GrowthHistory/GrowthOverTimeView.swift#L1265)、[GrowthMoment](../../Grow/Features/Map/WorldView.swift#L1188)。
