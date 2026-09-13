import SwiftUI

struct SkillMapUpdatedView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    @State private var glow = false
    @State private var branchProgress: CGFloat = 0
    @State private var newNodeVisible = false

    var body: some View {
        ZStack {
            GrowBackground()

            VStack(spacing: 18) {
                Spacer(minLength: 12)

                VStack(spacing: 10) {
                    Text(L10n.key("map.updated.growthPlantedTitle"))
                        .font(.system(size: 29, weight: .semibold, design: .rounded))
                        .foregroundStyle(GrowColors.text)
                        .multilineTextAlignment(.center)

                    SimpleAddedPath()

                    Text("あなたの写真の島が、少し豊かになりました。")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(GrowColors.secondaryText)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 24)

                WorldUpdatePreview(glow: glow, branchProgress: branchProgress, newNodeVisible: newNodeVisible)
                    .frame(height: 320)
                    .padding(.horizontal, GrowMetrics.pagePadding)

                Spacer(minLength: 4)

                VStack(spacing: 10) {
                    GrowButton(titleKey: "map.updated.viewWorld", icon: "globe.asia.australia") {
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
                            .padding(.vertical, 13)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, GrowMetrics.pagePadding)
                .padding(.bottom, 18)
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            branchProgress = 0
            newNodeVisible = false
            withAnimation(.easeInOut(duration: 1.3).repeatForever(autoreverses: true)) {
                glow = true
            }
            withAnimation(.easeOut(duration: 0.85).delay(0.25)) {
                branchProgress = 1
            }
            withAnimation(.spring(response: 0.55, dampingFraction: 0.72).delay(0.95)) {
                newNodeVisible = true
            }
        }
    }
}

private struct SimpleAddedPath: View {
    var body: some View {
        VStack(spacing: 7) {
            Text("写真")
            Text("↓")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(GrowColors.primary.opacity(0.70))
            Text("夜景撮影")
            Text("↓")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(GrowColors.primary.opacity(0.70))
            Text("ライティング練習")
        }
        .font(.system(size: 16, weight: .semibold))
        .foregroundStyle(GrowColors.text)
        .padding(.horizontal, 22)
        .padding(.vertical, 15)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white.opacity(0.68))
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(GrowColors.line))
        )
    }
}

private struct WorldUpdatePreview: View {
    let glow: Bool
    let branchProgress: CGFloat
    let newNodeVisible: Bool

    var body: some View {
        ZStack {
            BundlePNGImage(name: "growth_add_plant_island")
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 30, style: .continuous)
                        .fill(Color.white.opacity(0.12))
                )
                .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(Color.white.opacity(0.72), lineWidth: 1))
                .shadow(color: GrowColors.shadow, radius: 18, x: 0, y: 8)

            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(glow ? 0.80 : 0.48))
                        .frame(width: glow ? 122 : 104, height: glow ? 122 : 104)
                        .blur(radius: 16)

                    Image(systemName: "sparkle")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(Color(red: 0.88, green: 0.64, blue: 0.24))
                        .offset(x: 52, y: -42)
                        .opacity(glow ? 1 : 0.45)

                    Image(systemName: "leaf.fill")
                        .font(.system(size: 30, weight: .semibold))
                        .foregroundStyle(GrowColors.primary)
                        .scaleEffect(glow ? 1.12 : 0.92)

                    GrowthBranchSprout(progress: branchProgress)
                        .stroke(GrowColors.primary.opacity(0.72), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .frame(width: 118, height: 72)
                        .offset(y: 32)

                    Image(systemName: "circle.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(GrowColors.primary)
                        .scaleEffect(newNodeVisible ? 1 : 0.7)
                        .opacity(newNodeVisible ? 1 : 0)
                        .shadow(color: GrowColors.primary.opacity(newNodeVisible ? 0.38 : 0), radius: 14, x: 0, y: 0)
                        .offset(x: 46, y: 56)
                }
                .frame(height: 126)

                Text("写真の島に、新しいライティング練習が育ちました。")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(GrowColors.text.opacity(0.76))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 22)
            }
        }
    }
}

private struct GrowthBranchSprout: Shape {
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let endX = rect.midX + rect.width * 0.38 * progress
        let endY = rect.midY + rect.height * 0.34 * progress
        path.move(to: CGPoint(x: rect.midX, y: rect.midY))
        path.addCurve(
            to: CGPoint(x: endX, y: endY),
            control1: CGPoint(x: rect.midX + rect.width * 0.18 * progress, y: rect.midY),
            control2: CGPoint(x: rect.midX + rect.width * 0.20 * progress, y: rect.midY + rect.height * 0.34 * progress)
        )
        return path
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
