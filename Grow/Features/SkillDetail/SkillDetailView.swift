import SwiftUI

struct SkillDetailView: View {
    @EnvironmentObject private var appState: GrowAppState
    let skillID: String

    var body: some View {
        ZStack {
            GrowBackground()

            if let skill = appState.skill(for: skillID) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        header(skill)
                        stageView(skill.stage, color: skill.cluster.color)
                        growthBranch(skill)
                    }
                    .padding(22)
                }
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func header(_ skill: SkillNode) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: skill.cluster.localizedName)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(skill.cluster.color)
            LocalizedDataText(key: skill.title, isVerbatim: skill.isUserDefined)
                .font(.system(size: 38, weight: .bold))
                .foregroundStyle(GrowColors.text)
            Text(verbatim: MockGrowthData.pathText(for: skill))
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(skill.cluster.color.opacity(0.92))
            Text(L10n.key("skill.detail.subtitle"))
                .font(.system(size: 16))
                .foregroundStyle(GrowColors.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 10)
    }

    private func stageView(_ current: GrowthStage, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L10n.key("skill.detail.stageTitle"))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(GrowColors.secondaryText)

            VStack(alignment: .leading, spacing: 12) {
                ForEach(GrowthStage.allCases, id: \.self) { stage in
                    HStack(spacing: 12) {
                        Circle()
                            .fill(stageOrder(stage) <= stageOrder(current) ? color : Color.white.opacity(0.12))
                            .frame(width: 12, height: 12)
                        Text(L10n.key(stage.rawValue))
                            .font(.system(size: 16, weight: stage == current ? .semibold : .regular))
                            .foregroundStyle(stageOrder(stage) <= stageOrder(current) ? GrowColors.text : GrowColors.secondaryText)
                    }
                }
            }
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.07)))
    }

    private func growthBranch(_ skill: SkillNode) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(L10n.key("skill.detail.branchTitle"))
                .font(.system(size: 21, weight: .bold))
                .foregroundStyle(GrowColors.text)

            SkillGrowthBranch(records: appState.records(for: skill.id), color: skill.cluster.color)
        }
    }

    private func stageOrder(_ stage: GrowthStage) -> Int {
        GrowthStage.allCases.firstIndex(of: stage) ?? 0
    }
}

#Preview("Skill Detail") {
    NavigationStack {
        SkillDetailView(skillID: "swiftui")
            .environmentObject(GrowAppState())
    }
    .tint(GrowColors.primary)
}
