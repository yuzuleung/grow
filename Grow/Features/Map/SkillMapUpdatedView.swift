import SwiftUI

struct SkillMapUpdatedView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]

    var body: some View {
        GeometryReader { proxy in
            let horizontalPadding = min(GrowMetrics.pagePadding, max(18, proxy.size.width * 0.06))
            let contentWidth = max(0, proxy.size.width - horizontalPadding * 2)

            ZStack {
                GrowSeaBackground()

                VStack(spacing: 0) {
                    VStack(spacing: 22) {
                        Text(L10n.key("map.updated.growthPlantedTitle"))
                            .font(.system(size: 29, weight: .semibold, design: .rounded))
                            .foregroundStyle(GrowColors.text)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.82)
                            .frame(width: contentWidth, alignment: .center)

                        GrowthResultSummaryCard()
                            .frame(width: contentWidth)

                        Text("今日の経験が、写真の島に新しい成長として追加されました。")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(GrowColors.secondaryText)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 10)
                            .frame(width: contentWidth, alignment: .center)
                    }
                    .frame(width: contentWidth)
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, max(94, proxy.safeAreaInsets.top + 42))

                    Color.clear
                        .frame(height: 24)

                    WorldUpdatePreview()
                        .frame(width: contentWidth, height: 154)

                    Color.clear
                        .frame(height: 20)

                    VStack(spacing: 10) {
                        GrowButton(titleKey: "ワールドを見る", icon: "globe.asia.australia", isVerbatim: true) {
                            appState.selectedTab = .world
                            path.removeAll()
                        }

                        Button {
                            path.removeAll()
                        } label: {
                            Text(L10n.key("map.updated.recordAgain"))
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(GrowColors.text.opacity(0.68))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(width: contentWidth)
                    .padding(.horizontal, horizontalPadding)
                    .padding(.bottom, 14)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
        .ignoresSafeArea(.all)
        .navigationBarBackButtonHidden(true)
    }
}

private struct GrowthResultSummaryCard: View {
    var body: some View {
        VStack(spacing: 11) {
            GrowthResultRow(label: "Domain", value: "写真", icon: "camera")
            Divider()
                .overlay(GrowColors.line.opacity(0.8))
            GrowthResultRow(label: "Skill", value: "夜景撮影", icon: "moon.stars")
            Divider()
                .overlay(GrowColors.line.opacity(0.8))
            GrowthResultRow(label: "Growth Evidence", value: "夜景撮影でライティングを練習した", icon: "lightbulb")
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white.opacity(0.78))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(GrowColors.line))
                .shadow(color: GrowColors.shadow.opacity(0.75), radius: 14, x: 0, y: 6)
        )
    }
}

private struct GrowthResultRow: View {
    let label: String
    let value: String
    let icon: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(GrowColors.primary)
                .frame(width: 28, height: 28)
                .background(Circle().fill(GrowColors.primary.opacity(0.12)))

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(GrowColors.secondaryText)
                Text(value)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundStyle(GrowColors.text)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct WorldUpdatePreview: View {
    var body: some View {
        GeometryReader { proxy in
            BundlePNGImage(name: "growth_add_plant_island")
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color.white.opacity(0.18))
                )
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Color.white.opacity(0.72), lineWidth: 1))
                .shadow(color: GrowColors.shadow.opacity(0.72), radius: 12, x: 0, y: 5)
        }
    }
}

private struct SkillMapUpdatedView_Previews: PreviewProvider {
    static var previews: some View {
        GrowPreviewHost { path in
            SkillMapUpdatedView(path: path)
        }
        .previewDisplayName("World Updated")
    }
}
