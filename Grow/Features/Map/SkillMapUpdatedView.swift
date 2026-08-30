import SwiftUI

struct SkillMapUpdatedView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    @State private var selectedSkillID: String?

    private let highlights: Set<String> = ["domain-photography", "film-photography", "exposure", "night-photography", "metering"]
    private var activeHighlights: Set<String> {
        if let selectedSkillID {
            return highlights.union([selectedSkillID])
        }
        return highlights
    }

    var body: some View {
        ZStack {
            GrowBackground()

            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.key("map.updated.title"))
                        .font(.system(size: 31, weight: .bold))
                        .foregroundStyle(GrowColors.text)
                    Text(L10n.key("map.updated.subtitle"))
                        .font(.system(size: 16))
                        .foregroundStyle(GrowColors.secondaryText)
                }

                SkillMapView(
                    skills: appState.skills,
                    highlightedIDs: activeHighlights,
                    animated: true
                ) { node in
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                        selectedSkillID = node.id
                    }
                }
                .frame(maxHeight: .infinity)
                .padding(.horizontal, -8)

                VStack(spacing: 12) {
                    if let selectedSkill = selectedSkill {
                        GrowButton(titleKey: L10n.format("skill.detail.viewButton", selectedSkill.localizedTitle), icon: "point.topleft.down.curvedto.point.bottomright.up", isVerbatim: true) {
                            path.append(.detail(selectedSkill.id))
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    GrowButton(titleKey: "map.backToGrowthMap", icon: "map") {
                        path.removeAll()
                    }

                    Button {
                        path.append(.growthOverTime)
                    } label: {
                        HStack {
                            Image(systemName: "calendar")
                            Text(L10n.key("growth.history.threeMonths"))
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(GrowColors.text)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 14)
                        .background(Capsule().fill(Color.white.opacity(0.07)))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(22)
        }
        .navigationBarBackButtonHidden(true)
    }

    private var selectedSkill: SkillNode? {
        guard let selectedSkillID else {
            return nil
        }
        return appState.skill(for: selectedSkillID)
    }
}

#Preview("Skill Map Updated") {
    GrowPreviewHost { path in
        SkillMapUpdatedView(path: path)
    }
}
