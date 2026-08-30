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
                        recordedText
                        stepIndicator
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
                .font(.system(size: 30, weight: .semibold, design: .serif))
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
            AIRecommendationStep {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                    step = .duplicate
                }
            }
        case .duplicate:
            AIDuplicateStep {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                    step = .proposal
                }
            }
        case .proposal:
            AINewDomainStep()
        }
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
    case duplicate
    case proposal

    var captionKey: String {
        switch self {
        case .recommendation: return "skill.extract.step.recommendation"
        case .duplicate: return "skill.extract.step.duplicate"
        case .proposal: return "skill.extract.step.proposal"
        }
    }
}

private struct AIRecommendationStep: View {
    let onConfirm: () -> Void

    var body: some View {
        AIGentleCard(icon: "sparkles", titleKey: "skill.extract.recommendation.title") {
            Text(L10n.key("skill.extract.recommendation.body"))
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(GrowColors.text)
                .lineSpacing(4)

            SimpleGrowthStructure()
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
        AIGentleCard(icon: "square.stack.3d.down.right", titleKey: "skill.extract.duplicateGentle.title") {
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
    var body: some View {
        AIGentleCard(icon: "leaf.circle", titleKey: "skill.extract.newDomainGentle.title") {
            Text(L10n.key("skill.extract.newDomainGentle.body"))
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
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            structureRow("skill.backendDevelopment", level: 0, icon: "square.stack.3d.up.fill")
            structureRow("skill.springBoot", level: 1, icon: "leaf.fill")
            structureRow("skill.apiDesign", level: 1, icon: "point.3.connected.trianglepath.dotted")
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(GrowColors.softBlue.opacity(0.58))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(GrowColors.lineBlue))
        )
    }

    private func structureRow(_ titleKey: String, level: Int, icon: String) -> some View {
        HStack(spacing: 10) {
            Spacer()
                .frame(width: CGFloat(level) * 22)
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(GrowColors.seaBlue)
                .frame(width: 24, height: 24)
                .background(Circle().fill(Color.white.opacity(0.86)))
            Text(L10n.key(titleKey))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(GrowColors.text)
            Spacer(minLength: 0)
        }
    }
}

private struct AIGentleCard<Content: View>: View {
    let icon: String
    let titleKey: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(GrowColors.seaBlue)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(GrowColors.softBlue.opacity(0.72)))

                Text(L10n.key(titleKey))
                    .font(.system(size: 19, weight: .semibold, design: .serif))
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

private struct SkillExtractionView_Previews: PreviewProvider {
    static var previews: some View {
        GrowPreviewHost { path in
            SkillExtractionView(
                path: path,
                inputText: "今天第一次写了一个 Spring Boot API，也学习了 REST API 的设计。",
                category: .project,
                domainID: nil
            )
        }
        .previewDisplayName("AI Skill Extraction")
    }
}
