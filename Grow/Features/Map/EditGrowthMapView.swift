import SwiftUI

struct EditGrowthMapView: View {
    @EnvironmentObject private var appState: GrowAppState
    @State private var newDomain = L10n.string("domain.cooking")
    @State private var renamedSkill = L10n.string("skill.filmPhotography")
    @State private var selectedMoveTarget = "domain.photography"

    var body: some View {
        ZStack {
            GrowBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    addDomainSection
                    editSkillSection
                    mergeSection
                    deleteSection
                }
                .padding(22)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("成長マップを編集")
                .font(.system(size: 31, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.text)
            Text("領域、スキル、所属関係、ホームでの優先表示を管理します。")
                .font(.system(size: 16))
                .foregroundStyle(GrowColors.secondaryText)
        }
    }

    private var addDomainSection: some View {
        EditSection(titleKey: "map.edit.addDomain", icon: "plus.circle") {
            HStack(spacing: 10) {
                TextField(L10n.string("map.edit.domainPlaceholder"), text: $newDomain)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .foregroundStyle(GrowColors.text)
                    .background(Capsule().fill(Color.white.opacity(0.08)))
                Button(L10n.string("common.add")) {}
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color.black.opacity(0.78))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .background(Capsule().fill(GrowColors.primary))
            }
            Text(L10n.key("map.edit.addDomainHelper"))
                .font(.system(size: 12))
                .foregroundStyle(GrowColors.secondaryText)
        }
    }

    private var editSkillSection: some View {
        EditSection(titleKey: "map.edit.moveSkill", icon: "arrow.triangle.branch") {
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.key("skill.filmPhotography"))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(SkillCluster.photography.color)
                TextField(L10n.string("map.edit.skillNamePlaceholder"), text: $renamedSkill)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .foregroundStyle(GrowColors.text)
                    .background(Capsule().fill(Color.white.opacity(0.08)))

                HStack {
                    Text(L10n.key("map.edit.moveTo"))
                        .foregroundStyle(GrowColors.secondaryText)
                    Spacer()
                    Picker(L10n.string("map.edit.moveTo"), selection: $selectedMoveTarget) {
                        Text(L10n.key("domain.photography")).tag("domain.photography")
                        Text(L10n.key("domain.design")).tag("domain.design")
                        Text(L10n.key("domain.personalProject")).tag("domain.personalProject")
                    }
                    .pickerStyle(.menu)
                    .tint(GrowColors.primary)
                }
                .font(.system(size: 14, weight: .medium))
            }
        }
    }

    private var mergeSection: some View {
        EditSection(titleKey: "map.edit.mergeSkill", icon: "arrow.triangle.merge") {
            Text(L10n.format("map.edit.mergeMessage", L10n.string("skill.nightPhoto"), L10n.string("skill.nightPhotography")))
                .font(.system(size: 14))
                .foregroundStyle(GrowColors.text.opacity(0.82))
            HStack {
                SoftChip(titleKey: "skill.merge", isSelected: true, color: SkillCluster.photography.color)
                SoftChip(titleKey: "skill.keepBoth", isSelected: false, color: SkillCluster.photography.color)
            }
        }
    }

    private var deleteSection: some View {
        EditSection(titleKey: "map.edit.deleteSkill", icon: "trash") {
            Text(L10n.key("map.edit.deleteHelper"))
                .font(.system(size: 14))
                .foregroundStyle(GrowColors.secondaryText)
            Button(L10n.string("map.edit.deleteButton")) {}
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Color(red: 1.0, green: 0.62, blue: 0.56))
                .padding(.vertical, 10)
        }
    }
}

private struct EditSection<Content: View>: View {
    let titleKey: String
    let icon: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .foregroundStyle(GrowColors.primary)
                Text(L10n.key(titleKey))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(GrowColors.text)
            }
            content
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.065)))
    }
}

private struct EditGrowthMapView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            EditGrowthMapView()
                .environmentObject(GrowAppState())
        }
        .previewDisplayName("Edit Growth Map")
    }
}
