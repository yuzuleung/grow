import SwiftUI

struct SkillExtractionView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    let inputText: String
    let category: GrowthCategory

    @State private var newSkill = ""

    var body: some View {
        ZStack {
            GrowBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(L10n.key("skill.extract.title"))
                        .font(.system(size: 29, weight: .bold))
                        .foregroundStyle(GrowColors.text)
                    Text(L10n.key("skill.extract.subtitle"))
                        .font(.system(size: 16))
                        .foregroundStyle(GrowColors.secondaryText)
                }

                Text(verbatim: inputText)
                    .font(.system(size: 16))
                    .foregroundStyle(GrowColors.text)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.07)))

                VStack(spacing: 12) {
                    ForEach(appState.extractedSkills) { skill in
                        Button {
                            appState.toggleExtraction(skill.id)
                        } label: {
                            SkillSuggestionRow(
                                skill: skill,
                                path: MockGrowthData.pathText(for: skill),
                                status: suggestionStatus(for: skill),
                                color: skill.cluster.color,
                                isSelected: appState.selectedExtractionIDs.contains(skill.id)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                DuplicateMergeMock()

                HStack(spacing: 10) {
                    TextField(L10n.string("skill.extract.addPlaceholder"), text: $newSkill)
                        .textInputAutocapitalization(.words)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 13)
                        .foregroundStyle(GrowColors.text)
                        .background(Capsule().fill(Color.white.opacity(0.08)))

                    Button {
                        appState.addCustomSkill(named: newSkill)
                        newSkill = ""
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 17, weight: .bold))
                            .frame(width: 46, height: 46)
                            .foregroundStyle(Color(red: 0.05, green: 0.08, blue: 0.06))
                            .background(Circle().fill(GrowColors.primary))
                    }
                    .buttonStyle(.plain)
                }

                GrowButton(titleKey: "skill.extract.confirm", icon: "checkmark") {
                    appState.applyTodayGrowth()
                    path.append(.updated)
                }
            }
            .padding(22)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func suggestionStatus(for skill: SkillNode) -> String {
        switch skill.id {
        case "film-photography":
            return "skill.extract.status.mergeExistingSkill"
        case "exposure":
            return "skill.extract.status.updateExistingSubskill"
        case "night-photography", "metering":
            return "skill.extract.status.newSubskill"
        default:
            return "skill.extract.status.suggestedPlace"
        }
    }
}

#Preview("AI Skill Extraction") {
    GrowPreviewHost { path in
        SkillExtractionView(
            path: path,
            inputText: "今天第一次用胶片机拍夜景，也记录了测光和构图。",
            category: .project
        )
    }
}

private struct SkillSuggestionRow: View {
    let skill: SkillNode
    let path: String
    let status: String
    let color: Color
    let isSelected: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(isSelected ? color : GrowColors.secondaryText)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    LocalizedDataText(key: skill.title, isVerbatim: skill.isUserDefined)
                        .font(.system(size: 17, weight: .semibold))
                    Text(L10n.key(status))
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(color)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(color.opacity(0.14)))
                }

                Text(verbatim: path)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(GrowColors.text.opacity(0.78))
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(isSelected ? GrowColors.text : GrowColors.secondaryText)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? color.opacity(0.18) : Color.white.opacity(0.06))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(isSelected ? color.opacity(0.55) : Color.white.opacity(0.10)))
        )
    }
}

private struct DuplicateMergeMock: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L10n.key("skill.extract.duplicateTitle"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(GrowColors.secondaryText)
            Text(L10n.format("skill.extract.duplicateMessage", L10n.string("skill.nightPhoto"), L10n.string("skill.nightPhotography")))
                .font(.system(size: 14))
                .foregroundStyle(GrowColors.text.opacity(0.78))
            HStack {
                SoftChip(titleKey: "skill.mergeToNightPhotography", isSelected: true, color: SkillCluster.photography.color)
                SoftChip(titleKey: "skill.keepNew", isSelected: false, color: SkillCluster.photography.color)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.06)))
    }
}
