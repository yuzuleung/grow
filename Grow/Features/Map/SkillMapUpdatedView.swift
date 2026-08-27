import SwiftUI

struct SkillMapUpdatedView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    @State private var selectedSkillID: String?

    private let highlights: Set<String> = ["swiftui", "ios-development", "prototyping", "state-management", "navigation"]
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
                    Text("今天，又长出了一点。")
                        .font(.system(size: 31, weight: .bold))
                        .foregroundStyle(GrowColors.text)
                    Text("SwiftUI 变亮了，并和 iOS Development、Prototyping 连在了一起。")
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
                        GrowButton(title: "查看 \(selectedSkill.title) 的成长轨迹", icon: "point.topleft.down.curvedto.point.bottomright.up") {
                            path.append(.detail(selectedSkill.id))
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    GrowButton(title: "回到 Skill Map", icon: "map") {
                        path.removeAll()
                    }

                    Button {
                        path.append(.growthOverTime)
                    } label: {
                        HStack {
                            Image(systemName: "calendar")
                            Text("看 3 个月变化")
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
