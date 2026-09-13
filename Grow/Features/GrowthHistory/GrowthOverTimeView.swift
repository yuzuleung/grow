import SwiftUI

struct GrowthOverTimeView: View {
    @EnvironmentObject private var appState: GrowAppState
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
                    WorldBeforeAfterCard()
                    GrowingBranchesCard()
                    MonthlySummaryCard(focusDomainIDs: appState.focusDomainIDs)
                    GrowthTimelineCard()
                    SkillGrowthCards()
                    AIInsightReviewCard()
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
            Text(reviewText("growthHistory.title", fallback: "成長の振り返り"))
                .font(.system(size: 31, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.text)

            Text(reviewText("growth.review.question", fallback: "今月、自分の世界に何が育ったのかを見てみましょう。"))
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
    let focusDomainIDs: Set<String>

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            ReviewSectionTitle(title: "今月の変化", subtitle: "成長サマリー", icon: "leaf.fill", tint: GrowColors.primary)

            Text(summaryText)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(GrowColors.text)
                .lineSpacing(5)

            Text("詳しく見ると、新しい成長記録が3件、より明確になった方向が2つ、新しい分岐が1つあります。")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(GrowColors.secondaryText)
                .lineSpacing(4)
        }
        .padding(18)
        .growCard(opacity: 0.78, stroke: GrowColors.lineBlue, shadowOpacity: 0.045)
    }

    private var summaryText: String {
        if focusDomainIDs.contains("domain-photography") || focusDomainIDs.contains("domain-health") {
            return "今月は、注目している写真と健康の両方に新しい痕跡が残りました。写真の分岐はより具体的になり、ランニングも継続した記録が出てきました。"
        }
        return "今月、あなたの地図にはいくつか新しい方向が育ちました。写真とAIの分岐がより豊かになり、実際のプロジェクトでの記録も増えています。"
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
                .font(.system(size: 24, weight: .semibold, design: .rounded))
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
            ReviewSectionTitle(title: "AIインサイト", subtitle: "直近6週間の記録をもとに", icon: "sparkles", tint: GrowColors.seaBlue)

            Text("直近6週間では、写真とバックエンド開発がもっとも成長の見える方向です。\n写真の中では「ライティング」が一番伸びており、バックエンド開発にも新しい分岐が生まれ始めています。")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(GrowColors.text)
                .lineSpacing(5)
        }
        .padding(18)
        .growCard(opacity: 0.76, stroke: GrowColors.lineBlue, shadowOpacity: 0.04)
    }
}

private struct GrowingBranchesCard: View {
    private let branches = [
        ("写真", "フィルム写真", "露出", GrowColors.seaBlue),
        ("AI", "AIプロダクトデザイン", "LLM評価", Color(red: 0.56, green: 0.50, blue: 0.82)),
        ("フィットネス", "ランニング", "ペース", GrowColors.primary)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ReviewSectionTitle(title: "今月育ったもの", subtitle: "いくつかの方向が見えやすくなりました", icon: "leaf.arrow.circlepath", tint: GrowColors.primary)

            VStack(spacing: 6) {
                ForEach(Array(branches.enumerated()), id: \.offset) { item in
                    HStack(spacing: 9) {
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(item.element.3)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(item.element.3.opacity(0.13)))
                        Text("\(item.element.0) → \(item.element.1) → \(item.element.2)")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(GrowColors.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.62)
                        Spacer()
                    }
                    .padding(.horizontal, 11)
                    .padding(.vertical, 9)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.white.opacity(0.62))
                    )
                }
            }
        }
        .padding(16)
        .growCard(opacity: 0.76, stroke: GrowColors.lineBlue, shadowOpacity: 0.04)
    }
}

private struct GrowthTimelineCard: View {
    private let events = [
        TimelineEvent(date: "8/22", icon: "moon.stars.fill", title: "成長記録を追加：夜景撮影の練習", tag: "写真", badge: "記録", tint: GrowColors.seaBlue),
        TimelineEvent(date: "8/22", icon: "leaf.circle.fill", title: "写真の分岐に実践記録が1件増えました", tag: "写真", badge: "証拠", tint: GrowColors.primary),
        TimelineEvent(date: "8/18", icon: "arrow.up.circle.fill", title: "ライティングが学習記録から実践記録へ進みました", tag: "ライティング", badge: "段階の変化", tint: Color(red: 0.78, green: 0.58, blue: 0.24)),
        TimelineEvent(date: "8/15", icon: "photo.on.rectangle", title: "証拠を追加：写真を2枚アップロード", tag: "証拠", badge: "写真2枚", tint: GrowColors.seaBlue),
        TimelineEvent(date: "8/10", icon: "leaf.circle.fill", title: "新しいサブスキルを解放：構図", tag: "構図", badge: "解放", tint: GrowColors.primary),
        TimelineEvent(date: "8/03", icon: "server.rack", title: "新しいスキルを追加：バックエンド開発", tag: "バックエンド開発", badge: "新スキル", tint: GrowColors.seaBlue)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            ReviewSectionTitle(title: "成長タイムライン", subtitle: "今月、世界に起きた変化", icon: "clock.arrow.circlepath", tint: GrowColors.seaBlue)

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
        SkillGrowthItem(title: "写真", before: "学習記録", after: "実践記録が増加", icon: "camera.aperture", tint: GrowColors.seaBlue),
        SkillGrowthItem(title: "ライティング", before: "学習中", after: "実践中", icon: "lightbulb", tint: Color(red: 0.78, green: 0.58, blue: 0.24)),
        SkillGrowthItem(title: "バックエンド開発", before: "新しい方向", after: "育ち始めた", icon: "server.rack", tint: GrowColors.primary)
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ReviewSectionTitle(title: "スキルの成長", subtitle: "いくつかの方向が見えやすくなりました", icon: "leaf.arrow.circlepath", tint: GrowColors.primary)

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
                .font(.system(size: 15, weight: .semibold, design: .rounded))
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
            ReviewSectionTitle(title: "8月、あなたの世界にはこんな変化がありました", subtitle: "7月 → 8月", icon: "map", tint: GrowColors.seaBlue)

            HStack(spacing: 10) {
                WorldSnapshot(title: "前", subtitle: "島は少なめ", style: .before)
                Image(systemName: "arrow.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(GrowColors.secondaryText.opacity(0.7))
                WorldSnapshot(title: "後", subtitle: "新しい分岐が出現", style: .after)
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
        MilestoneItem(title: "写真に継続記録が残りました", icon: "camera.fill", tint: GrowColors.seaBlue),
        MilestoneItem(title: "新しいスキルを解放：バックエンド開発", icon: "server.rack", tint: GrowColors.primary),
        MilestoneItem(title: "初めて証拠を追加しました", icon: "photo.circle.fill", tint: Color(red: 0.78, green: 0.58, blue: 0.24))
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ReviewSectionTitle(title: "小さなマイルストーン", subtitle: "今月覚えておきたい変化", icon: "flag.fill", tint: GrowColors.primary)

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
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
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
