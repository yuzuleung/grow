import SwiftUI

struct SkillExtractionView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    let inputText: String
    let category: GrowthCategory
    var domainID: String?

    @State private var step: AIConfirmStep = .recommendation

    var body: some View {
        ZStack {
            GrowBackground()

            VStack(spacing: 0) {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        stepIndicator
                        recordedText
                        currentStepCard
                    }
                    .padding(.horizontal, GrowMetrics.pagePadding)
                    .padding(.top, 18)
                    .padding(.bottom, 22)
                }

                if step == .proposal {
                    bottomConfirmButton
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L10n.key("skill.extract.gentleTitle"))
                .font(.system(size: 30, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.text)

            Text(L10n.key("skill.extract.gentleSubtitle"))
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(GrowColors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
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

    private var stepIndicator: some View {
        HStack(spacing: 8) {
            ForEach(AIConfirmStep.allCases, id: \.self) { item in
                Capsule()
                    .fill(item == step ? GrowColors.seaBlue : GrowColors.seaBlue.opacity(0.18))
                    .frame(width: item == step ? 28 : 8, height: 8)
                    .animation(.spring(response: 0.25, dampingFraction: 0.8), value: step)
            }

            Text(L10n.key(step.captionKey))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(GrowColors.secondaryText)
                .padding(.leading, 4)
        }
    }

    @ViewBuilder
    private var currentStepCard: some View {
        switch step {
        case .recommendation:
            AIRecommendationStep(structure: recommendedStructure) {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                    step = .proposal
                }
            }
        case .proposal:
            AINewDomainStep(suggestion: recommendedStructure.newSuggestion)
        }
    }

    private var recommendedStructure: RecommendedGrowthStructure {
        if domainID == "domain-photography" || appState.focusDomainIDs.contains("domain-photography") {
            return RecommendedGrowthStructure(
                message: "この成長は、まず写真の島に置くのがよさそうです。",
                rows: [
                    GrowthStructureRow(title: "写真", level: 0, icon: "camera.fill"),
                    GrowthStructureRow(title: "夜景撮影", level: 1, icon: "moon.stars.fill"),
                    GrowthStructureRow(title: "ライティング練習", level: 1, icon: "lightbulb.fill")
                ],
                newSuggestion: "新しい方向として「夜景撮影」も見つかりました。一緒に追加しても、今は追加しなくても大丈夫です。"
            )
        }

        if appState.focusDomainIDs.contains("domain-health") {
            return RecommendedGrowthStructure(
                message: "この成長は、まず健康の島に置くのがよさそうです。",
                rows: [
                    GrowthStructureRow(title: "健康", level: 0, icon: "figure.run"),
                    GrowthStructureRow(title: "ランニング", level: 1, icon: "shoeprints.fill"),
                    GrowthStructureRow(title: "ペース", level: 1, icon: "speedometer")
                ],
                newSuggestion: "新しい方向として「回復」も見つかりました。一緒に追加しても、今は追加しなくても大丈夫です。"
            )
        }

        return RecommendedGrowthStructure(
            message: "この成長は、まずプロジェクトの島に置くのがよさそうです。",
            rows: [
                GrowthStructureRow(title: "バックエンド開発", level: 0, icon: "square.stack.3d.up.fill"),
                GrowthStructureRow(title: "Spring Boot", level: 1, icon: "leaf.fill"),
                GrowthStructureRow(title: "API設計", level: 1, icon: "point.3.connected.trianglepath.dotted")
            ],
            newSuggestion: "新しい方向として「データベース」も見つかりました。一緒に追加しても、今は追加しなくても大丈夫です。"
        )
    }

    private var bottomConfirmButton: some View {
        VStack(spacing: 0) {
            GrowButton(titleKey: "skill.extract.confirmToMap", icon: "leaf.fill") {
                appState.applyTodayGrowth()
                path.append(.updated)
            }
            .padding(.horizontal, GrowMetrics.pagePadding)
            .padding(.top, 12)
            .padding(.bottom, 14)
        }
        .background(Color.white.opacity(0.72).ignoresSafeArea(edges: .bottom))
    }
}

private enum AIConfirmStep: CaseIterable {
    case recommendation
    case proposal

    var captionKey: String {
        switch self {
        case .recommendation: return "skill.extract.step.recommendation"
        case .proposal: return "skill.extract.step.proposal"
        }
    }
}

private struct AIRecommendationStep: View {
    let structure: RecommendedGrowthStructure
    let onConfirm: () -> Void

    var body: some View {
        AIGentleCard(icon: "sparkles", title: "AIおすすめ分類") {
            Text(structure.message)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(GrowColors.text)
                .lineSpacing(4)

            SimpleGrowthStructure(rows: structure.rows)
                .padding(.top, 4)

            HStack(spacing: 10) {
                smallChoiceButton("skill.extract.confirmSmall", icon: "checkmark", isSelected: true, action: onConfirm)
                smallChoiceButton("skill.extract.adjustSmall", icon: "slider.horizontal.3", isSelected: false, action: {})
            }
        }
    }
}

private struct AIDuplicateStep: View {
    let onConfirm: () -> Void

    var body: some View {
        AIGentleCard(icon: "square.stack.3d.down.right", title: L10n.string("skill.extract.duplicateGentle.title")) {
            Text(L10n.key("skill.extract.duplicateGentle.body"))
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(GrowColors.text)
                .lineSpacing(4)

            HStack(spacing: 10) {
                smallChoiceButton("skill.extract.mergeSmall", icon: "arrow.triangle.merge", isSelected: true, action: onConfirm)
                smallChoiceButton("skill.extract.keepBothSmall", icon: "square.on.square", isSelected: false, action: onConfirm)
            }
        }
    }
}

private struct AINewDomainStep: View {
    let suggestion: String

    var body: some View {
        AIGentleCard(icon: "leaf.circle", title: "新しい分岐の候補") {
            Text(suggestion)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(GrowColors.text)
                .lineSpacing(4)

            HStack(spacing: 10) {
                smallChoiceButton("skill.extract.addSmall", icon: "plus", isSelected: true, action: {})
                smallChoiceButton("skill.extract.laterSmall", icon: "clock", isSelected: false, action: {})
            }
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
            Spacer(minLength: 0)
        }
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
            }

            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .growCard(radius: GrowMetrics.cardRadius, opacity: 0.74, stroke: GrowColors.lineBlue, shadowOpacity: 0.045)
    }
}

private func smallChoiceButton(_ titleKey: String, icon: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
            Text(L10n.key(titleKey))
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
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
    let newSuggestion: String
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
