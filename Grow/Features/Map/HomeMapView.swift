import SwiftUI
import UIKit

struct HomeMapView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var selectedTab: GrowTab
    @Binding var path: [GrowRoute]
    @State private var showsDailyPrompt = false

    var body: some View {
        GeometryReader { proxy in
            let size = CGSize(width: UIScreen.main.bounds.width, height: UIScreen.main.bounds.height)

            ZStack {
                BundlePNGImage(name: "growth_home_sea_bg")
                    .scaledToFill()
                    .frame(width: UIScreen.main.bounds.width, height: UIScreen.main.bounds.height)
                    .position(x: size.width / 2, y: size.height / 2)
                    .clipped()
                    .ignoresSafeArea(.all)

                SeaRoutePath()
                    .stroke(style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [5, 8]))
                    .foregroundStyle(Color.white.opacity(0.78))
                    .frame(width: size.width, height: size.height)

                island(
                    image: "growth_island_mind",
                    title: "home.island.mind",
                    level: 12,
                    domainID: "domain-mind",
                    imageWidth: size.width * 0.40,
                    labelWidth: size.width * 0.20,
                    imagePosition: CGPoint(x: size.width * 0.28, y: size.height * 0.245),
                    labelPosition: CGPoint(x: size.width * 0.39, y: size.height * 0.320)
                )

                island(
                    image: "growth_island_health",
                    title: "home.island.health",
                    level: 8,
                    domainID: "domain-health",
                    imageWidth: size.width * 0.34,
                    labelWidth: size.width * 0.23,
                    imagePosition: CGPoint(x: size.width * 0.75, y: size.height * 0.285),
                    labelPosition: CGPoint(x: size.width * 0.70, y: size.height * 0.370)
                )

                island(
                    image: "growth_island_career",
                    title: "home.island.career",
                    level: 10,
                    domainID: "domain-projects",
                    imageWidth: size.width * 0.42,
                    labelWidth: size.width * 0.23,
                    imagePosition: CGPoint(x: size.width * 0.30, y: size.height * 0.475),
                    labelPosition: CGPoint(x: size.width * 0.34, y: size.height * 0.565)
                )

                island(
                    image: "growth_island_photography",
                    title: "home.island.photography",
                    level: 7,
                    domainID: "domain-photography",
                    imageWidth: size.width * 0.36,
                    labelWidth: size.width * 0.29,
                    imagePosition: CGPoint(x: size.width * 0.73, y: size.height * 0.545),
                    labelPosition: CGPoint(x: size.width * 0.73, y: size.height * 0.640)
                )

                island(
                    image: "growth_island_creativity",
                    title: "home.island.creativity",
                    level: 6,
                    domainID: "domain-design",
                    imageWidth: size.width * 0.38,
                    labelWidth: size.width * 0.25,
                    imagePosition: CGPoint(x: size.width * 0.42, y: size.height * 0.690),
                    labelPosition: CGPoint(x: size.width * 0.46, y: size.height * 0.765)
                )

                Button {
                    selectedTab = .me
                } label: {
                    BundlePNGImage(name: "growth_mascot_cat")
                        .scaledToFit()
                        .frame(width: size.width * 0.22)
                }
                .buttonStyle(.plain)
                .position(x: size.width * 0.80, y: size.height * 0.855)

                CatSpeechBubble()
                    .frame(width: size.width * 0.56)
                    .position(x: size.width * 0.34, y: size.height * 0.870)
                    .opacity(0.72)
            }
            .frame(width: size.width, height: size.height)
            .ignoresSafeArea(.all)

            if showsDailyPrompt {
                DailyOpenPromptModal(
                    directions: appState.recommendedRecordDirections
                ) { note in
                    appState.markDailyOpenPromptSeen()
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                        showsDailyPrompt = false
                    }
                    DispatchQueue.main.async {
                        path.append(.extraction(note, .other, nil))
                    }
                } onSkip: {
                    appState.markDailyOpenPromptSeen()
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) {
                        showsDailyPrompt = false
                    }
                }
                .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
        }
        .navigationBarBackButtonHidden(true)
        .onAppear {
            if appState.shouldShowDailyOpenPrompt {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.88).delay(0.25)) {
                    showsDailyPrompt = true
                }
            }
        }
    }

    private func island(
        image: String,
        title: String,
        level: Int,
        domainID: String,
        imageWidth: CGFloat,
        labelWidth: CGFloat,
        imagePosition: CGPoint,
        labelPosition: CGPoint
    ) -> some View {
        ZStack {
            Button {
                path.append(.island(domainID))
            } label: {
                BundlePNGImage(name: image)
                    .scaledToFit()
                    .frame(width: imageWidth)
                    .shadow(color: isFocused(domainID) ? GrowColors.primary.opacity(0.24) : Color.clear, radius: 18, x: 0, y: 0)
                    .scaleEffect(isFocused(domainID) ? 1.035 : 1.0)
            }
            .buttonStyle(.plain)
            .position(imagePosition)

            Button {
                path.append(.island(domainID))
            } label: {
                IslandLabel(titleKey: title, level: level)
                    .frame(width: labelWidth)
                    .overlay(alignment: .topTrailing) {
                        if isFocused(domainID) {
                            Image(systemName: "leaf.fill")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(GrowColors.primary)
                                .padding(5)
                                .background(Circle().fill(Color.white.opacity(0.86)))
                                .offset(x: 7, y: -7)
                        }
                    }
            }
            .buttonStyle(.plain)
            .position(labelPosition)
        }
    }

    private func isFocused(_ domainID: String) -> Bool {
        appState.focusDomainIDs.contains(domainID)
    }
}

private struct DailyOpenPromptModal: View {
    @State private var note = ""
    @State private var selectedDirectionID: String?
    let directions: [RecordDirectionSuggestion]
    let onSubmit: (String) -> Void
    let onSkip: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.18)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("今日はどんな一日だった？")
                        .font(.system(size: 23, weight: .semibold, design: .rounded))
                        .foregroundStyle(GrowColors.text)
                    Text("小さなことでも、うまくまとまっていなくても大丈夫。")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(GrowColors.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }

                DirectionChipRow(directions: directions, selectedID: $selectedDirectionID)

                Button {
                    onSubmit(submissionText(prefix: "音声で記録した内容"))
                } label: {
                    Label("話して記録", systemImage: "mic.fill")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 17)
                        .background(Capsule().fill(GrowColors.primary))
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 10) {
                    ZStack(alignment: .leading) {
                        if note.isEmpty {
                            Text("少しだけ文字で残す")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(GrowColors.secondaryText.opacity(0.62))
                                .padding(.leading, 14)
                        }
                        TextField("", text: $note)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(GrowColors.text)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .onSubmit {
                                onSubmit(submissionText())
                            }
                    }
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(GrowColors.softBlue.opacity(0.28))
                    )

                    HStack {
                        secondaryInputButton(icon: "photo", title: "画像を追加")
                        Spacer()
                        Button(action: onSkip) {
                            Text("今日は記録しない")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(GrowColors.secondaryText)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: 340)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(GrowColors.warmWhite)
                    .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Color.white.opacity(0.86), lineWidth: 1))
                    .shadow(color: Color.black.opacity(0.12), radius: 22, x: 0, y: 12)
            )
            .padding(.horizontal, 24)
        }
    }

    private func secondaryInputButton(icon: String, title: String) -> some View {
        Button {
            onSubmit(submissionText(prefix: "画像を含む記録"))
        } label: {
            Label(title, systemImage: icon)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(GrowColors.text.opacity(0.72))
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(Capsule().fill(Color.white.opacity(0.68)))
        }
        .buttonStyle(.plain)
    }

    private func submissionText(prefix: String? = nil) -> String {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let direction = directions.first(where: { $0.id == selectedDirectionID })?.title
        var parts: [String] = []
        if let direction {
            parts.append("方向: \(direction)")
        }
        if let prefix, trimmed.isEmpty {
            parts.append(prefix)
        } else if !trimmed.isEmpty {
            parts.append(trimmed)
        } else {
            parts.append("今日はうまくまとまっていないけれど、少し記録しておきたい。")
        }
        return parts.joined(separator: "\n")
    }
}

private struct DirectionChipRow: View {
    let directions: [RecordDirectionSuggestion]
    @Binding var selectedID: String?

    var body: some View {
        HStack(spacing: 8) {
            ForEach(directions) { direction in
                Button {
                    selectedID = selectedID == direction.id ? nil : direction.id
                } label: {
                    Label(direction.title, systemImage: direction.icon)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(selectedID == direction.id ? GrowColors.text : GrowColors.secondaryText)
                        .labelStyle(.titleAndIcon)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(selectedID == direction.id ? GrowColors.primary.opacity(0.18) : GrowColors.softBlue.opacity(0.36))
                        )
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct HomeTopBar: View {
    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(Color.white.opacity(0.92))
                .frame(width: 44, height: 44)
                .overlay(
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(GrowColors.primary.opacity(0.86))
                )

            HStack(spacing: 6) {
                Text(L10n.key("home.top.world"))
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(GrowColors.text)
                Image(systemName: "chevron.down")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(GrowColors.secondaryText)
            }

            Spacer()

            HStack(spacing: 8) {
                Image(systemName: "leaf")
                    .foregroundStyle(GrowColors.primary)
                Image(systemName: "leaf.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(GrowColors.primary)
                Text("220")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(GrowColors.text.opacity(0.80))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background(Capsule().fill(Color.white.opacity(0.90)))
            .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
        }
    }
}

private struct IslandLabel: View {
    let titleKey: String
    let level: Int

    var body: some View {
        VStack(spacing: 2) {
            Text(L10n.key(titleKey))
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(GrowColors.text)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
            Text("成長 Lv.\(level)")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(GrowColors.secondaryText)
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.white.opacity(0.84))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.white.opacity(0.62), lineWidth: 1))
                .shadow(color: Color.black.opacity(0.055), radius: 9, x: 0, y: 4)
        )
    }
}

private struct CatSpeechBubble: View {
    var body: some View {
        Text(L10n.format("home.cat.welcome", "Yuzu"))
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(GrowColors.text.opacity(0.82))
            .lineLimit(2)
            .minimumScaleFactor(0.82)
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 18)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.66))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.52), lineWidth: 1))
                    .shadow(color: Color.black.opacity(0.045), radius: 10, x: 0, y: 5)
            )
    }
}

private struct SeaRoutePath: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.width * 0.47, y: rect.height * 0.26))
        path.addCurve(
            to: CGPoint(x: rect.width * 0.62, y: rect.height * 0.43),
            control1: CGPoint(x: rect.width * 0.59, y: rect.height * 0.29),
            control2: CGPoint(x: rect.width * 0.65, y: rect.height * 0.34)
        )
        path.addCurve(
            to: CGPoint(x: rect.width * 0.47, y: rect.height * 0.58),
            control1: CGPoint(x: rect.width * 0.58, y: rect.height * 0.51),
            control2: CGPoint(x: rect.width * 0.45, y: rect.height * 0.50)
        )
        path.addCurve(
            to: CGPoint(x: rect.width * 0.56, y: rect.height * 0.74),
            control1: CGPoint(x: rect.width * 0.50, y: rect.height * 0.66),
            control2: CGPoint(x: rect.width * 0.66, y: rect.height * 0.66)
        )
        return path
    }
}

struct BundlePNGImage: View {
    let name: String

    var body: some View {
        if let image {
            Image(uiImage: image)
                .resizable()
        } else {
            Color.clear
        }
    }

    private var image: UIImage? {
        if let url = Bundle.main.url(forResource: name, withExtension: "png") {
            return UIImage(contentsOfFile: url.path)
        }
        if let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Images") {
            return UIImage(contentsOfFile: url.path)
        }
        return nil
    }
}

private struct HomeMapView_Previews: PreviewProvider {
    static var previews: some View {
        GrowPreviewHost { path in
            HomeMapView(selectedTab: .constant(.home), path: path)
        }
        .environment(\.locale, Locale(identifier: "ja"))
        .previewDisplayName("Home - Reference")
    }
}
