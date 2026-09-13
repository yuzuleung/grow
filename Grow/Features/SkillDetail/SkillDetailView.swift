import SwiftUI

struct SkillDetailView: View {
    @EnvironmentObject private var appState: GrowAppState
    let skillID: String

    var body: some View {
        ZStack {
            GrowBackground()

            if let skill = appState.skill(for: skillID) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        header(skill)
                        growthBranch(skill)
                    }
                    .padding(GrowMetrics.pagePadding)
                    .padding(.top, 6)
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func header(_ skill: SkillNode) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: iconName(for: skill.cluster.id))
                    .font(.system(size: 24, weight: .regular))
                    .foregroundStyle(GrowColors.text)
                    .frame(width: 58, height: 58)
                    .background(Circle().fill(skill.cluster.color.opacity(0.16)))

                VStack(alignment: .leading, spacing: 7) {
                    Text(verbatim: skill.cluster.localizedName)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(skill.cluster.color.opacity(0.92))

                    LocalizedDataText(key: skill.title, isVerbatim: skill.isUserDefined)
                        .font(.system(size: 30, weight: .semibold, design: .rounded))
                        .foregroundStyle(GrowColors.text)
                        .lineLimit(2)
                        .minimumScaleFactor(0.82)

                    Text(verbatim: MockGrowthData.pathText(for: skill))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(GrowColors.secondaryText)
                        .lineLimit(2)
                }
            }

            HStack(spacing: 10) {
                stagePill(skill.stage, color: skill.cluster.color)
                evidencePill(skill.evidenceCount, color: GrowColors.seaBlue)
            }

            ProgressView(value: min(1, Double(skill.strength)))
                .tint(skill.cluster.color)
                .frame(width: 168)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .growCard(radius: GrowMetrics.cardRadius, opacity: 0.76, stroke: GrowColors.lineBlue, shadowOpacity: 0.045)
    }

    private func stagePill(_ stage: GrowthStage, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "leaf.fill")
                .font(.system(size: 11, weight: .semibold))
            Text(L10n.key(stage.rawValue))
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Capsule().fill(color.opacity(0.13)))
    }

    private func evidencePill(_ count: Int, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "photo.on.rectangle")
                .font(.system(size: 11, weight: .semibold))
            Text(L10n.format("world.island.evidenceCount", count))
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(Capsule().fill(color.opacity(0.12)))
    }

    private func growthBranch(_ skill: SkillNode) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(L10n.key("skill.detail.branchTitle"))
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.text)

            SkillGrowthBranch(records: appState.records(for: skill.id), color: skill.cluster.color)
        }
    }

    private func iconName(for clusterID: String) -> String {
        switch clusterID {
        case "photography": return "camera"
        case "projects", "product": return "briefcase"
        case "design": return "paintbrush"
        case "fitness": return "figure.run"
        case "english": return "text.bubble"
        case "ai": return "sparkles"
        default: return "leaf"
        }
    }
}

private struct SkillDetailView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            SkillDetailView(skillID: "swiftui")
                .environmentObject(GrowAppState())
        }
        .tint(GrowColors.primary)
        .previewDisplayName("Skill Detail")
    }
}
