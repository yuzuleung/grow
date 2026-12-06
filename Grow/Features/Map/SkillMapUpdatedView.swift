import SwiftUI

struct SkillMapUpdatedView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]

    private var evidence: GrowthEvidence? {
        appState.world.evidence.first { $0.id == appState.lastEvidenceID }
    }

    private var skill: GrowthSkill? {
        evidence.flatMap { appState.world.skill(id: $0.skillId) }
    }

    private var domain: GrowthDomain? {
        skill.flatMap { appState.world.domain(id: $0.domainId) }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 25) {
                if let evidence, let skill, let domain {
                    let energy = appState.world.energyState(for: domain.id)
                    let didLevelUp = energy.crossedLevel(byAdding: evidence.energyValue)

                    VStack(spacing: 6) {
                        Text(feedbackTitle(energy: energy, didLevelUp: didLevelUp, skill: skill))
                            .font(.system(size: 27, weight: .semibold, design: .rounded))
                            .multilineTextAlignment(.center)
                        Text(didLevelUp ? "この島は Level \(energy.level) になりました。" : "Energy が少し増えました。")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(GrowColors.secondaryText)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 14)

                    ResultIslandScene(
                        domain: domain,
                        energy: energy,
                        didLevelUp: didLevelUp
                    )

                    VStack(alignment: .leading, spacing: 9) {
                        GrowthEnergyBar(state: energy)
                    }

                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "quote.opening")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(GrowColors.seaBlue)
                            .padding(.top, 2)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: skill.name)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(GrowColors.seaBlue)
                            Text(verbatim: evidence.text)
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 8)
                }

                VStack(spacing: 10) {
                    GrowButton(titleKey: "phase1.result.world", icon: "globe.asia.australia") {
                        path.removeAll()
                    }
                    Button(L10n.string("map.updated.recordAgain")) {
                        path.removeAll()
                        path.append(.addGrowth())
                    }
                    .frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            .padding(22)
            .frame(maxWidth: .infinity)
        }
        .foregroundStyle(GrowColors.text)
        .background { GrowSeaBackground() }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func feedbackTitle(energy: IslandEnergyState, didLevelUp: Bool, skill: GrowthSkill) -> String {
        if didLevelUp {
            return "Level \(energy.level) になりました"
        }
        return "「\(skill.name)」を記録しました"
    }
}

private struct ResultIslandScene: View {
    let domain: GrowthDomain
    let energy: IslandEnergyState
    let didLevelUp: Bool
    @State private var appeared = false

    var body: some View {
        ZStack {
            BundlePNGImage(name: domain.islandStyle.imageName)
                .scaledToFit()
                .frame(height: 210)
                .accessibilityHidden(true)

            if didLevelUp {
                Text("Lv. \(energy.level)")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(GrowColors.seaBlue)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .background(GrowColors.adaptiveWhite.opacity(0.76), in: Capsule())
                    .offset(x: 72, y: -66)
                    .scaleEffect(appeared ? 1 : 0.7)
                    .opacity(appeared ? 1 : 0)
            }
        }
        .frame(maxWidth: .infinity)
        .shadow(color: GrowColors.primary.opacity(appeared ? 0.28 : 0.08), radius: appeared ? 18 : 6, y: 8)
        .onAppear {
            withAnimation(.spring(response: 0.65, dampingFraction: 0.66).delay(0.12)) {
                appeared = true
            }
        }
    }
}

#Preview("Growth recorded") {
    GrowPreviewHost { path in
        SkillMapUpdatedView(path: path)
    }
}
