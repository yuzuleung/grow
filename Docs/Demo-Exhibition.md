# Grow 展示版与素材调查

展示版使用独立 bundle identifier `com.yuzu.Grow.Exhibition`，与正式版使用不同的 iOS 沙盒。以 Release 配置编译时指定 `Config/Exhibition.xcconfig`，例如：

```sh
xcodebuild -project Grow.xcodeproj -scheme Grow -configuration Release -xcconfig Config/Exhibition.xcconfig -destination 'generic/platform=iOS' build
```

首次启动使用「育ち続ける世界」；之后继续使用已选场景与修改。展示用設定提供选择和重置场景。正式 Release 不展示这些入口。

## 等级计算调查

累计阈值为 0、100、300、700、1300、2100、3100、4300、5700、7300；每级增量依次为 100、200、400、600、800、1000、1200、1400、1600。单条无图记录不论 30 分钟或 60 分钟均为 18 Energy；首次创建 Skill 额外 8 Energy，每张照片额外 2 Energy（最多计 3 张）。

假设没有照片、第一条创建 Skill、之后都使用已有 Skill，则从零分别约需 0、6、17、39、72、117、172、239、317、406 条记录。新 Skill 和照片会改变实际数量。这是示例估算，不是使用量预测。Lv.8～10 使用 Lv.7 岛屿图片；奖励定义最高到累计 3100，不再有 Lv.8～10 专属奖励。多岛的阈值叠加是 Demo 记录数量较大的主要原因。

将正式上限改为 Lv.7 会影响 IslandEnergyState、升级进度及判断、Growth Moment、岛屿奖励、历史 Before/Now、回顾和信件。已有 Lv.8～10 用户的累计 Energy、已展示等级、历史升级与未来进度需定义迁移策略，不能只修改图片或简单截断。此次未变更正式算法。

## 图片附件缺口与素材清单

现有 GrowthEvidence 和聊天记录仅保存 `photoCount`，并不保存图片数据、文件路径或附件关联；历史页面因此也无法显示照片。岛屿及奖励插画不适合作为用户照片。需要先设计持久化附件及其迁移、删除和隔离，再加入下列有权使用的本地素材：

- `demo_landscape_01.jpg`～`demo_landscape_05.jpg`：风景与光线练习。
- `demo_film_01.jpg`～`demo_film_04.jpg`：胶片摄影与冲洗结果。
- `demo_photo_edit_01.jpg`～`demo_photo_edit_04.jpg`：照片色彩调整。
- `demo_illustration_01.jpg`～`demo_illustration_04.jpg`：插画过程或作品。
- `demo_typography_01.jpg`～`demo_typography_03.jpg`：字体及版式练习。
- `demo_design_01.jpg`～`demo_design_04.jpg`：设计草图和作品。
- `demo_notes_01.jpg`～`demo_notes_04.jpg`：阅读与学习笔记。
- `demo_running_01.jpg`～`demo_running_03.jpg`：跑步或散步场景。

文件应为无个人信息且已获授权的 JPEG，按主题归入独立 DemoAssets，逐条与记录事实匹配，不应填入无效 URL 或把 `photoCount` 当成真实附件。
