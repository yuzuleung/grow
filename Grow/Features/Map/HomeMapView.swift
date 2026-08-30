import SwiftUI

struct HomeMapView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    @State private var goalLensActive = false

    private let goalLensIDs: Set<String> = ["domain-product", "domain-ai", "domain-design", "product-management", "research", "ai-product-design", "prompt-design", "ux-design", "visual-prototyping"]

    var body: some View {
        ZStack {
            GrowBackground()

            VStack(alignment: .leading, spacing: 18) {
                header

                SkillMapView(skills: appState.visibleMapSkills, highlightedIDs: goalLensActive ? goalLensIDs : []) { node in
                    path.append(.detail(node.id))
                }
                .frame(maxHeight: .infinity)
                .padding(.horizontal, -8)

                VStack(spacing: 12) {
                    GrowButton(titleKey: "growth.add", icon: "plus") {
                        path.append(.addGrowth)
                    }

                    Button {
                        path.append(.growthOverTime)
                    } label: {
                        HStack {
                            Image(systemName: "clock.arrow.circlepath")
                            Text(L10n.key("growth.history"))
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
            .padding(.horizontal, 22)
            .padding(.top, 18)
            .padding(.bottom, 18)
        }
        .navigationBarBackButtonHidden(true)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.key("app.name"))
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(GrowColors.primary)
                    Text(L10n.format("home.greeting", "Yuzu"))
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(GrowColors.text)
                }
                Spacer()
                Button {
                    path.append(.editGrowthMap)
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(GrowColors.text)
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(Color.white.opacity(0.08)))
                }
                .buttonStyle(.plain)
            }
            Text(L10n.key("home.subtitle"))
                .font(.system(size: 16))
                .foregroundStyle(GrowColors.secondaryText)

            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    goalLensActive.toggle()
                }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "scope")
                    Text(L10n.key("goal.aiProductManager"))
                    if goalLensActive {
                        Image(systemName: "checkmark")
                    }
                }
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(goalLensActive ? GrowColors.primary : GrowColors.secondaryText)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Capsule().fill(Color.white.opacity(goalLensActive ? 0.10 : 0.06)))
            .buttonStyle(.plain)
        }
    }
}

#Preview("Home Skill Map") {
    GrowPreviewHost { path in
        HomeMapView(path: path)
    }
}

#Preview("Home - Japanese") {
    GrowPreviewHost { path in
        HomeMapView(path: path)
    }
    .environment(\.locale, Locale(identifier: "ja"))
}

#Preview("Home - Chinese") {
    GrowPreviewHost { path in
        HomeMapView(path: path)
    }
    .environment(\.locale, Locale(identifier: "zh-Hans"))
}

#Preview("Home - English") {
    GrowPreviewHost { path in
        HomeMapView(path: path)
    }
    .environment(\.locale, Locale(identifier: "en"))
}
