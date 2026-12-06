# 17 受入条件・実施手順

**実施状態**：本フォローアップで UI／Simulator／実機AI は全件 Not run。以下は検証用手順であり PASS を意味しない。通常データを使わず、隔離されたテスト環境または Demo を用い、保存・削除を行う試験は対象を確認する。モデルが使える端末と通知許可が必要なものは実機で行う。

| Case ID | Requirement / Screen | 正常・異常・境界の手順と期待 | 状態 |
|---|---|---|---|
| AC-001 | PROD-001, SCR-001/002 | 空のテスト環境で初回入力、未入力、推薦、島上限、保存失敗を確認する。 | Not run |
| AC-002 | IA-001, SCR-003/004/005 | World→Home／Mimo／手紙／各島、戻る、履歴→振り返り。各テーマで全入口を操作。 | Not run |
| AC-003 | REC-001/005, SCR-007/009/010 | 文字・音声・写真0〜8枚、拒否／失敗／取消、画像のみを試し、保存値と写真枚数の仕様を確認。画像推論や再表示は期待しない。 | Not run |
| AC-004 | REC-002/004, SCR-008 | 今日・昨日・一昨日・先週曜日、時間半、複数行動、曖昧入力で質問・候補・日付と時間を確認。 | Not run |
| AC-005 | REC-003/005, SCR-008/014 | 同義Skill、一意／複数一致、新Skill、同draft再送、別draftの同内容。保存前の編集とエラーを確認。 | Not run |
| AC-006 | REC-005, SCR-007/014 | 島詳細から明らかに別島の内容を整理し、表示中の初期島、AI提案、手動変更を記録する。現在のコードは入口島を既定にする。 | Not run |
| AC-007 | AI-002/007, SCR-013/015 | 挨拶→具体的行動→詳細→翌日計画→記憶質問。成功／モデル不可／再試行後の重複送信有無、日付履歴を確認。 | Not run |
| AC-008 | AI-003, SCR-014 | 新topicをまとめて保存、次topicをまとめ、旧topicが混入しないこと。モデルエラー・60秒timeout・戻る／再試行。 | Not run |
| AC-009 | AI-007, SCR-013 | 80文字未満、80〜299文字の終端あり／なし、300文字以上の返答で続きを確認。続きを押したpersonメッセージの保存も確認。 | Not run |
| AC-010 | GROW-001/003, SCR-005/011/012 | 写真なし既存Skill、初回Skill、写真数0/1/3/8、0/100/300等の閾値前後を確認。時間有無はEnergyに影響しない。 | Not run |
| AC-011 | VIS-001/002/005, SCR-003/005 | 空・少数・多量・カスタム島・7〜8島、増分前後の星IDとbucket、星点中心連線、開閉中のレイアウトを両テーマで確認。 | Not run |
| AC-012 | VIS-005, SCR-005 | 3か月未満／以上の島、後日保存した過去行動で Before／Now を確認。Skill増加後のanchor変化も観察。 | Not run |
| AC-013 | HIST-001/003, SCR-006/016/017 | 日付・島・種別・空条件、日跨ぎ、既存の会話リンクの有無を確認。本文を開閉し完全表示を確認。 | Not run |
| AC-014 | HIST-002, SCR-018 | 週・月・3ヶ月・半年・カスタム、境界日と実施日／保存日の違い、AI不可時の事実表示を確認。 | Not run |
| AC-015 | LETTER-001, SCR-019/020 | 未読0／複数、現在は古い順で開くこと、順次閉じる、readAt、同一日の重複、対象なし、AI不可、過去期間と島指定を確認。 | Not run |
| AC-016 | THEME-001/003, SCR-023 | 島→星→島を繰返し、再起動して最後の選択を確認。データと全 Screen／Modal の背景・文字・画像・操作を比較。 | Not run |
| AC-017 | FEED-002/004, SCR-003/007 | 端末時間を月初末・月金・土日昼夜に変え、表示候補と島名別案内を確認。7日超再訪・Demo分離も確認。 | Not run |
| AC-018 | FEED-003, SCR-026/029 | 通知許可／拒否、8時配送、foreground／background更新、AI不可時の一般文、午後の問いを実機で確認。 | Not run |
| AC-019 | DEMO-001/003, SCR-028 | 6 scenario の初期値・切替・Reset。健康 Lv4→5、陶芸未登録、未整理会話、長期・時間有無を確認。 | Not run |
| AC-020 | DEMO-002, SCR-028 | Exhibition xcconfig の build、初回／再起動、Release の入口と本番データ分離を確認。 | Not run |
| AC-021 | TECH-002, 全 Screen | 小型／大型iPhone、縦向き、文字サイズ、VoiceOver、Reduce Motion、キーボード、写真権限、長時間スクロールを両テーマで確認。 | Not run |

各 Screen の構成・空状態・条件付き要素は [画面仕様一覧](screens/00_Screen_Index.md) を参照。実施後は OS／端末／build snapshot／時刻／データ条件、結果と evidence を別途記録し、静的確認と混同しない。

追加境界：REC-006／SCR-008 で2候補以上を生成し、候補ごとの除外 UI の有無を確認する。保存の2件目にテスト用エラーを与え、1件目が残るか再試行が同IDで重複しないか確かめる（Not run）。

## Screen ID 別の受入ケース

| Screen ID | ケース |
|---|---|
| [SCR-001](screens/SCR-001.md) | AC-001 |
| [SCR-002](screens/SCR-002.md) | AC-001 |
| [SCR-003](screens/SCR-003.md) | AC-002, AC-011, AC-017 |
| [SCR-004](screens/SCR-004.md) | AC-002 |
| [SCR-005](screens/SCR-005.md) | AC-002, AC-010, AC-011, AC-012 |
| [SCR-006](screens/SCR-006.md) | AC-013 |
| [SCR-007](screens/SCR-007.md) | AC-003, AC-006, AC-017 |
| [SCR-008](screens/SCR-008.md) | AC-004, AC-005, AC-006 |
| [SCR-009](screens/SCR-009.md) | AC-003 |
| [SCR-010](screens/SCR-010.md) | AC-003 |
| [SCR-011](screens/SCR-011.md) | AC-010 |
| [SCR-012](screens/SCR-012.md) | AC-010 |
| [SCR-013](screens/SCR-013.md) | AC-007, AC-009 |
| [SCR-014](screens/SCR-014.md) | AC-005, AC-006, AC-008 |
| [SCR-015](screens/SCR-015.md) | AC-007 |
| [SCR-016](screens/SCR-016.md) | AC-013, AC-014 |
| [SCR-017](screens/SCR-017.md) | AC-013 |
| [SCR-018](screens/SCR-018.md) | AC-014 |
| [SCR-019](screens/SCR-019.md) | AC-015 |
| [SCR-020](screens/SCR-020.md) | AC-015 |
| [SCR-021](screens/SCR-021.md) | AC-021 |
| [SCR-022](screens/SCR-022.md) | AC-021 |
| [SCR-023](screens/SCR-023.md) | AC-016 |
| [SCR-024](screens/SCR-024.md) | AC-001, AC-021 |
| [SCR-025](screens/SCR-025.md) | AC-001, AC-021 |
| [SCR-026](screens/SCR-026.md) | AC-018 |
| [SCR-027](screens/SCR-027.md) | AC-021 |
| [SCR-028](screens/SCR-028.md) | AC-019, AC-020 |
| [SCR-029](screens/SCR-029.md) | AC-018 |
| [SCR-030](screens/SCR-030.md) | AC-003, AC-018, AC-021 |
