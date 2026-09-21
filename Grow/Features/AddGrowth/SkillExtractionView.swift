import SwiftUI

struct SkillExtractionView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    let inputText: String
    let category: GrowthCategory
    var domainID: String?

    var body: some View {
        GeometryReader { proxy in
            let horizontalPadding = min(GrowMetrics.pagePadding, max(18, proxy.size.width * 0.06))
            let contentWidth = max(0, proxy.size.width - horizontalPadding * 2)

            ZStack {
                GrowSeaBackground()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                            .frame(width: contentWidth, alignment: .leading)
                        recordedText
                            .frame(width: contentWidth, alignment: .leading)
                        AIRecommendationStep(
                            structure: recommendedStructure,
                            onBack: {
                                if !path.isEmpty {
                                    path.removeLast()
                                }
                            },
                            onConfirm: {
                                appState.applyTodayGrowth()
                                path.append(.updated)
                            }
                        )
                        .frame(width: contentWidth, alignment: .leading)
                    }
                    .frame(width: contentWidth, alignment: .leading)
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, max(84, proxy.safeAreaInsets.top + 28))
                    .padding(.bottom, 22)
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
        .ignoresSafeArea(.all)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.key("skill.extract.gentleTitle"))
                .font(.system(size: 30, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.text)
                .lineLimit(2)
                .minimumScaleFactor(0.82)

            Text(L10n.key("skill.extract.gentleSubtitle"))
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(GrowColors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var recordedText: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "quote.opening")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(GrowColors.primary)
                .padding(.top, 2)

            Text(verbatim: inputText)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(GrowColors.text.opacity(0.78))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white.opacity(0.56))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(GrowColors.line))
        )
    }

    private var recommendedStructure: RecommendedGrowthStructure {
        if domainID == "domain-photography" || appState.focusDomainIDs.contains("domain-photography") {
            return RecommendedGrowthStructure(
                message: "AIが、方向・スキル・記録を一度に整理しました。新しい分岐が必要な場合も、ここに含めています。",
                rows: [
                    GrowthStructureRow(title: "方向: 写真", level: 0, icon: "camera.fill"),
                    GrowthStructureRow(title: "スキル: 夜景撮影", level: 1, icon: "moon.stars.fill"),
                    GrowthStructureRow(title: "記録: ライティング練習", level: 1, icon: "lightbulb.fill")
                ]
            )
        }

        if appState.focusDomainIDs.contains("domain-health") {
            return RecommendedGrowthStructure(
                message: "AIが、方向・スキル・記録を一度に整理しました。新しい分岐が必要な場合も、ここに含めています。",
                rows: [
                    GrowthStructureRow(title: "方向: 健康", level: 0, icon: "figure.run"),
                    GrowthStructureRow(title: "スキル: ランニング", level: 1, icon: "shoeprints.fill"),
                    GrowthStructureRow(title: "記録: ペースの記録", level: 1, icon: "speedometer")
                ]
            )
        }

        return RecommendedGrowthStructure(
            message: "AIが、方向・スキル・記録を一度に整理しました。新しい分岐が必要な場合も、ここに含めています。",
            rows: [
                GrowthStructureRow(title: "方向: 仕事", level: 0, icon: "briefcase"),
                GrowthStructureRow(title: "スキル: Spring Boot", level: 1, icon: "leaf.fill"),
                GrowthStructureRow(title: "記録: API設計", level: 1, icon: "point.3.connected.trianglepath.dotted")
            ]
        )
    }

}

private struct AIRecommendationStep: View {
    let structure: RecommendedGrowthStructure
    let onBack: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        AIGentleCard(icon: "sparkles", title: "AIおすすめ分類") {
            Text(structure.message)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(GrowColors.text)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)

            SimpleGrowthStructure(rows: structure.rows)
                .padding(.top, 4)

            HStack(spacing: 10) {
                smallChoiceButton("skill.extract.confirmSmall", icon: "checkmark", isSelected: true, action: onConfirm)
                smallChoiceButton("skill.extract.adjustSmall", icon: "slider.horizontal.3", isSelected: false, action: {})
                smallChoiceButton("戻る", icon: "arrow.left", isSelected: false, isVerbatim: true, action: onBack)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct SimpleGrowthStructure: View {
    let rows: [GrowthStructureRow]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(rows) { row in
                structureRow(row.title, level: row.level, icon: row.icon)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(GrowColors.softBlue.opacity(0.58))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(GrowColors.lineBlue))
        )
    }

    private func structureRow(_ title: String, level: Int, icon: String) -> some View {
        HStack(spacing: 10) {
            Spacer()
                .frame(width: CGFloat(level) * 22)
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(GrowColors.seaBlue)
                .frame(width: 24, height: 24)
                .background(Circle().fill(Color.white.opacity(0.86)))
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(GrowColors.text)
                .lineLimit(2)
                .minimumScaleFactor(0.82)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct AIGentleCard<Content: View>: View {
    let icon: String
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(GrowColors.seaBlue)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(GrowColors.softBlue.opacity(0.72)))

                Text(title)
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .foregroundStyle(GrowColors.text)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }

            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .growCard(radius: GrowMetrics.cardRadius, opacity: 0.74, stroke: GrowColors.lineBlue, shadowOpacity: 0.045)
    }
}

private func smallChoiceButton(_ titleKey: String, icon: String, isSelected: Bool, isVerbatim: Bool = false, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
            if isVerbatim {
                Text(verbatim: titleKey)
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            } else {
                Text(L10n.key(titleKey))
                    .font(.system(size: 12, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }
        }
        .foregroundStyle(isSelected ? Color.white : GrowColors.text.opacity(0.72))
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(isSelected ? GrowColors.seaBlue : Color.white.opacity(0.70))
                .overlay(Capsule().stroke(isSelected ? Color.clear : GrowColors.line))
        )
    }
    .buttonStyle(.plain)
}

private struct RecommendedGrowthStructure {
    let message: String
    let rows: [GrowthStructureRow]
}

private struct GrowthStructureRow: Identifiable {
    let id = UUID()
    let title: String
    let level: Int
    let icon: String
}

private struct SkillExtractionView_Previews: PreviewProvider {
    static var previews: some View {
        GrowPreviewHost { path in
            SkillExtractionView(
                path: path,
                inputText: "今日は初めて Spring Boot API を書いて、REST API の設計も学びました。",
                category: .project,
                domainID: nil
            )
        }
        .previewDisplayName("AI Skill Extraction")
    }
}
