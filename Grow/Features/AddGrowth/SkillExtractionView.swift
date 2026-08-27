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
                    Text("这次积累里，可能有这些技能。")
                        .font(.system(size: 29, weight: .bold))
                        .foregroundStyle(GrowColors.text)
                    Text("我先帮你归类、合并相近说法；最后仍然由你确认。")
                        .font(.system(size: 16))
                        .foregroundStyle(GrowColors.secondaryText)
                }

                Text(inputText)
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
                                note: suggestionNote(for: skill),
                                color: skill.cluster.color,
                                isSelected: appState.selectedExtractionIDs.contains(skill.id)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                DuplicateMergeMock()

                HStack(spacing: 10) {
                    TextField("添加一个新技能", text: $newSkill)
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

                GrowButton(title: "确认加入地图", icon: "checkmark") {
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

    private func suggestionNote(for skill: SkillNode) -> String {
        switch skill.id {
        case "swiftui":
            return "已有 Subskill：合并 evidence，让节点变亮。"
        case "ios-development":
            return "已有 Skill：放在 Engineering 主干下。"
        case "prototyping":
            return "与 Design 里的 Prototyping 合并，不新增重复节点。"
        case "navigation", "state-management":
            return "新 Subskill：建议放在 iOS Development 下面。"
        default:
            return "新技能：我先放在最接近的树枝上。"
        }
    }
}

#Preview("AI Skill Extraction") {
    GrowPreviewHost { path in
        SkillExtractionView(
            path: path,
            inputText: "第一次用 SwiftUI 做完了一个 iOS prototype。",
            category: .project
        )
    }
}

private struct SkillSuggestionRow: View {
    let skill: SkillNode
    let path: String
    let note: String
    let color: Color
    let isSelected: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(isSelected ? color : GrowColors.secondaryText)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(skill.title)
                        .font(.system(size: 16, weight: .semibold))
                    Text(skill.level.rawValue)
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(color)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(color.opacity(0.14)))
                }

                Text(path)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(GrowColors.text.opacity(0.78))
                    .lineLimit(2)

                Text(note)
                    .font(.system(size: 12))
                    .foregroundStyle(GrowColors.secondaryText)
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
            Text("相似技能检查")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(GrowColors.secondaryText)
            Text("如果输入里出现 “User Experience”，我会先提示：这可能和已有的「UX Design」是同一个技能。")
                .font(.system(size: 13))
                .foregroundStyle(GrowColors.text.opacity(0.78))
            HStack {
                SoftChip(title: "合并到 UX Design", isSelected: true, color: SkillCluster.design.color)
                SoftChip(title: "作为新技能保留", isSelected: false, color: SkillCluster.design.color)
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.06)))
    }
}
