import SwiftUI

struct HomeMapView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]

    var body: some View {
        ZStack {
            GrowBackground()

            VStack(alignment: .leading, spacing: 18) {
                header

                SkillMapView(skills: appState.visibleMapSkills) { node in
                    path.append(.detail(node.id))
                }
                .frame(maxHeight: .infinity)
                .padding(.horizontal, -8)

                VStack(spacing: 12) {
                    GrowButton(title: "记录今天的成长", icon: "plus") {
                        path.append(.addGrowth)
                    }

                    Button {
                        path.append(.growthOverTime)
                    } label: {
                        HStack {
                            Image(systemName: "clock.arrow.circlepath")
                            Text("回看这几个月")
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
            Text("Grow")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(GrowColors.primary)
            Text("AI Product Manager")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(GrowColors.text)
            Text("把平时看不见的成长，变成可以回看的轨迹。")
                .font(.system(size: 16))
                .foregroundStyle(GrowColors.secondaryText)
        }
    }
}

#Preview("Home Skill Map") {
    GrowPreviewHost { path in
        HomeMapView(path: path)
    }
}
