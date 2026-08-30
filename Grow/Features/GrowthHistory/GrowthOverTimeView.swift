import SwiftUI

struct GrowthOverTimeView: View {
    @State private var selectedMonth = 2
    private let months = [
        ReviewMonth(titleKey: "month.june", fallbackTitle: "6月"),
        ReviewMonth(titleKey: "month.july", fallbackTitle: "7月"),
        ReviewMonth(titleKey: "month.august", fallbackTitle: "8月")
    ]

    var body: some View {
        ZStack {
            GrowBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    monthPicker
                    MonthlySummaryCard()
                    AIInsightReviewCard()
                    GrowthTimelineCard()
                    SkillGrowthCards()
                    WorldBeforeAfterCard()
                    MilestoneCards()
                }
                .padding(.horizontal, GrowMetrics.pagePadding)
                .padding(.top, 18)
                .padding(.bottom, 118)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(reviewText("growthHistory.title", fallback: "成长回看"))
                .font(.system(size: 31, weight: .semibold, design: .serif))
                .foregroundStyle(GrowColors.text)

            Text(reviewText("growth.review.question", fallback: "看看这个月，我的世界长出了什么。"))
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(GrowColors.secondaryText)
        }
    }

    private var monthPicker: some View {
        Picker("", selection: $selectedMonth) {
            ForEach(months.indices, id: \.self) { index in
                Text(months[index].title).tag(index)
            }
        }
        .pickerStyle(.segmented)
        .tint(GrowColors.seaBlue)
    }
}

private struct MonthlySummaryCard: View {
    private let rows = [
        ("3", "条新的成长记录", "leaf.fill", GrowColors.primary),
        ("2", "个技能有明显进展", "chart.line.uptrend.xyaxis", GrowColors.seaBlue),
        ("1", "个新技能出现", "sparkle", Color(red: 0.76, green: 0.55, blue: 0.20))
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ReviewSectionTitle(title: "8月", subtitle: "本月成长摘要", icon: "calendar", tint: GrowColors.primary)

            HStack(spacing: 10) {
                ForEach(Array(rows.enumerated()), id: \.offset) { item in
                    SummaryCountTile(count: item.element.0, title: item.element.1, icon: item.element.2, tint: item.element.3)
                }
            }
        }
        .padding(18)
        .growCard(opacity: 0.78, stroke: GrowColors.lineBlue, shadowOpacity: 0.045)
    }
}

private struct SummaryCountTile: View {
    let count: String
    let title: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 28, height: 28)
                .background(Circle().fill(tint.opacity(0.13)))

            Text(count)
                .font(.system(size: 24, weight: .semibold, design: .serif))
                .foregroundStyle(GrowColors.text)

            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(GrowColors.secondaryText)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 116, alignment: .topLeading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white.opacity(0.58))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(GrowColors.line))
        )
    }
}

private struct AIInsightReviewCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            ReviewSectionTitle(title: "AI 洞察", subtitle: "基于最近 6 周的记录", icon: "sparkles", tint: GrowColors.seaBlue)

            Text("最近 6 周，摄影和后端开发是成长最明显的两个方向。\n摄影中的「布光」增长最快，后端开发也开始形成新的分支。")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(GrowColors.text)
                .lineSpacing(5)
        }
        .padding(18)
        .growCard(opacity: 0.76, stroke: GrowColors.lineBlue, shadowOpacity: 0.04)
    }
}

private struct GrowthTimelineCard: View {
    private let events = [
        TimelineEvent(date: "8/22", icon: "moon.stars.fill", title: "新增成长记录：夜景摄影练习", tag: "摄影", badge: "Record", tint: GrowColors.seaBlue),
        TimelineEvent(date: "8/22", icon: "plus.forwardslash.minus", title: "摄影 +12 XP", tag: "摄影", badge: "+12 XP", tint: GrowColors.primary),
        TimelineEvent(date: "8/18", icon: "arrow.up.circle.fill", title: "布光升级到 Lv.2", tag: "布光", badge: "Level Up", tint: Color(red: 0.78, green: 0.58, blue: 0.24)),
        TimelineEvent(date: "8/15", icon: "photo.on.rectangle", title: "新增证据：上传 2 张照片", tag: "Evidence", badge: "2 Photos", tint: GrowColors.seaBlue),
        TimelineEvent(date: "8/10", icon: "leaf.circle.fill", title: "解锁新子技能：构图", tag: "构图", badge: "Unlock", tint: GrowColors.primary),
        TimelineEvent(date: "8/03", icon: "server.rack", title: "新增技能：后端开发", tag: "后端开发", badge: "New Skill", tint: GrowColors.seaBlue)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            ReviewSectionTitle(title: "成长时间线", subtitle: "这个月世界发生的变化", icon: "clock.arrow.circlepath", tint: GrowColors.seaBlue)

            VStack(spacing: 0) {
                ForEach(Array(events.enumerated()), id: \.element.id) { item in
                    TimelineEventRow(event: item.element, isLast: item.offset == events.count - 1)
                }
            }
        }
        .padding(18)
        .growCard(opacity: 0.76, stroke: GrowColors.lineBlue, shadowOpacity: 0.04)
    }
}

private struct TimelineEventRow: View {
    let event: TimelineEvent
    let isLast: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Circle()
                    .fill(event.tint.opacity(0.18))
                    .frame(width: 34, height: 34)
                    .overlay(
                        Image(systemName: event.icon)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(event.tint)
                    )
                if !isLast {
                    Rectangle()
                        .fill(event.tint.opacity(0.18))
                        .frame(width: 1.5, height: 34)
                }
            }

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    Text(event.date)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(event.tint)
                    Text(event.tag)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(GrowColors.text.opacity(0.78))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(GrowColors.softBlue.opacity(0.62)))
                    if let badge = event.badge {
                        Text(badge)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(event.tint)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(event.tint.opacity(0.12)))
                    }
                }

                Text(event.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(GrowColors.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.bottom, isLast ? 0 : 14)

            Spacer(minLength: 0)
        }
    }
}

private struct SkillGrowthCards: View {
    private let items = [
        SkillGrowthItem(title: "摄影", before: "68%", after: "75%", icon: "camera.aperture", tint: GrowColors.seaBlue),
        SkillGrowthItem(title: "布光", before: "Lv.1", after: "Lv.2", icon: "lightbulb", tint: Color(red: 0.78, green: 0.58, blue: 0.24)),
        SkillGrowthItem(title: "后端开发", before: "新技能", after: "growing", icon: "server.rack", tint: GrowColors.primary)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ReviewSectionTitle(title: "技能生长", subtitle: "几个方向开始变清晰", icon: "leaf.arrow.circlepath", tint: GrowColors.primary)

            HStack(spacing: 10) {
                ForEach(items) { item in
                    SkillGrowthTile(item: item)
                }
            }
        }
    }
}

private struct SkillGrowthTile: View {
    let item: SkillGrowthItem

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: item.icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(item.tint)
                .frame(width: 34, height: 34)
                .background(Circle().fill(item.tint.opacity(0.13)))

            Text(item.title)
                .font(.system(size: 15, weight: .semibold, design: .serif))
                .foregroundStyle(GrowColors.text)

            HStack(spacing: 5) {
                Text(item.before)
                    .foregroundStyle(GrowColors.secondaryText)
                Image(systemName: "arrow.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(item.tint)
                Text(item.after)
                    .foregroundStyle(GrowColors.text)
            }
            .font(.system(size: 12, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.72)
        }
        .frame(maxWidth: .infinity, minHeight: 124, alignment: .topLeading)
        .padding(14)
        .growCard(radius: 22, opacity: 0.74, stroke: item.tint.opacity(0.16), shadowOpacity: 0.038)
    }
}

private struct WorldBeforeAfterCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ReviewSectionTitle(title: "世界前后对比", subtitle: "一眼看见世界真的长大了", icon: "map", tint: GrowColors.seaBlue)

            HStack(spacing: 10) {
                WorldSnapshot(title: "Before", subtitle: "较少岛屿", style: .before)
                Image(systemName: "arrow.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(GrowColors.secondaryText.opacity(0.7))
                WorldSnapshot(title: "After", subtitle: "新分支出现", style: .after)
            }
        }
        .padding(18)
        .growCard(opacity: 0.76, stroke: GrowColors.lineBlue, shadowOpacity: 0.045)
    }
}

private struct WorldSnapshot: View {
    enum Style {
        case before
        case after
    }

    let title: String
    let subtitle: String
    let style: Style

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(GrowColors.text)

            ZStack {
                BundlePNGImage(name: "growth_home_sea_bg")
                    .scaledToFill()
                    .frame(height: 112)
                    .clipped()
                    .opacity(0.88)

                if style == .before {
                    miniIsland("growth_island_mind", width: 48, x: 0.35, y: 0.36)
                    miniIsland("growth_island_career", width: 56, x: 0.56, y: 0.62)
                } else {
                    miniIsland("growth_island_mind", width: 44, x: 0.30, y: 0.28)
                    miniIsland("growth_island_photography", width: 54, x: 0.68, y: 0.34)
                    miniIsland("growth_island_career", width: 58, x: 0.36, y: 0.66)
                    miniIsland("growth_island_creativity", width: 48, x: 0.70, y: 0.72)
                    branchGlow
                }
            }
            .frame(height: 112)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.62), lineWidth: 1))

            Text(subtitle)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(GrowColors.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func miniIsland(_ name: String, width: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        GeometryReader { proxy in
            BundlePNGImage(name: name)
                .scaledToFit()
                .frame(width: width)
                .position(x: proxy.size.width * x, y: proxy.size.height * y)
        }
    }

    private var branchGlow: some View {
        Image(systemName: "leaf.fill")
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(GrowColors.primary)
            .padding(7)
            .background(Circle().fill(Color.white.opacity(0.78)))
            .shadow(color: GrowColors.primary.opacity(0.36), radius: 12, x: 0, y: 0)
            .offset(x: 34, y: -8)
    }
}

private struct MilestoneCards: View {
    private let items = [
        MilestoneItem(title: "摄影达到 Lv.3", icon: "camera.fill", tint: GrowColors.seaBlue),
        MilestoneItem(title: "解锁新技能：后端开发", icon: "server.rack", tint: GrowColors.primary),
        MilestoneItem(title: "第一次添加 Evidence", icon: "photo.circle.fill", tint: Color(red: 0.78, green: 0.58, blue: 0.24))
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ReviewSectionTitle(title: "小里程碑", subtitle: "这个月值得记住的变化", icon: "flag.fill", tint: GrowColors.primary)

            HStack(spacing: 10) {
                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: 10) {
                        Image(systemName: item.icon)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(item.tint)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(item.tint.opacity(0.13)))
                        Text(item.title)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(GrowColors.text)
                            .lineLimit(2)
                            .minimumScaleFactor(0.76)
                    }
                    .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
                    .padding(12)
                    .growCard(radius: 20, opacity: 0.72, stroke: item.tint.opacity(0.15), shadowOpacity: 0.035)
                }
            }
        }
    }
}

private struct ReviewSectionTitle: View {
    let title: String
    let subtitle: String
    let icon: String
    let tint: Color

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(Circle().fill(tint.opacity(0.13)))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 19, weight: .semibold, design: .serif))
                    .foregroundStyle(GrowColors.text)
                Text(subtitle)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(GrowColors.secondaryText)
            }
        }
    }
}

private struct ReviewMonth {
    let titleKey: String
    let fallbackTitle: String

    var title: String {
        reviewText(titleKey, fallback: fallbackTitle)
    }
}

private struct TimelineEvent: Identifiable {
    let id = UUID()
    let date: String
    let icon: String
    let title: String
    let tag: String
    let badge: String?
    let tint: Color
}

private struct SkillGrowthItem: Identifiable {
    let id = UUID()
    let title: String
    let before: String
    let after: String
    let icon: String
    let tint: Color
}

private struct MilestoneItem: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let tint: Color
}

private func reviewText(_ key: String, fallback: String) -> String {
    let value = L10n.string(key)
    return value == key ? fallback : value
}

private struct GrowthOverTimeView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            GrowthOverTimeView()
        }
        .environment(\.locale, GrowLocale.presentation)
        .previewDisplayName("Growth Review")
    }
}
