# Skill System — TO-BE

決定済みの将来仕様。Phase 1A では実装しない。

- 構造は Domain → Skill → 任意の Subskill → Evidence。Evidence は Skill または Subskill に直接所属できる。
- AI は既存分類を優先して照合し、単一の知識項目を新 Skill として扱うことを避ける。
- 手動で新規作成、名前変更、移動、階層変更、統合、削除ができる。統合では元の Evidence と成長データを維持する。削除時は記録の移動または記録を含む削除の確認を提供する。
- 最後の Evidence を削除しても Skill は維持。Skill 単独の Level とプリセット Skill Tree は設けない。
