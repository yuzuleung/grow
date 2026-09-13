import SwiftUI

struct AddGrowthView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    var domainID: String?

    @State private var selectedPrompt: AddPrompt?
    @State private var note = ""

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let cardWidth = max(0, size.width - GrowMetrics.pagePadding * 2)
            let heroHeight = min(size.height * 0.38, 350)

            ZStack {
                addBackground

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        heroSection(width: size.width, height: heroHeight)

                        VStack(spacing: 16) {
                            growthQuestionCard(width: cardWidth)
                            bottomPlantArea(width: size.width)
                        }
                        .padding(.top, 18)
                        .padding(.bottom, 0)
                    }
                    .frame(width: size.width)
                }
                .scrollContentBackground(.hidden)
                .frame(width: size.width, height: size.height)
            }
            .frame(width: size.width, height: size.height)
            .clipped()
        }
        .ignoresSafeArea(.container, edges: [.top, .bottom])
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func heroSection(width: CGFloat, height: CGFloat) -> some View {
        ZStack(alignment: .top) {
            BundlePNGImage(name: "growth_add_hero_cat")
                .scaledToFill()
                .frame(width: width, height: height)
                .clipped()

            HStack(spacing: 18) {
                backButton
                Text(L10n.key("add.mock.title"))
                    .font(.system(size: 27, weight: .semibold, design: .rounded))
                    .foregroundStyle(addBlue)
                    .shadow(color: Color.white.opacity(0.72), radius: 8, x: 0, y: 2)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
                Spacer()
            }
            .padding(.horizontal, GrowMetrics.pagePadding)
            .padding(.top, 76)

            Text(L10n.key("add.mock.heroSpeech"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(addBlue)
                .lineSpacing(4)
                .padding(.horizontal, 18)
                .padding(.vertical, 13)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white.opacity(0.70))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(Color(red: 0.91, green: 0.84, blue: 0.72).opacity(0.68), lineWidth: 1)
                        )
                        .shadow(color: GrowColors.shadow, radius: 10, x: 0, y: 5)
                )
                .frame(width: min(242, width * 0.58), alignment: .leading)
                .offset(x: -width * 0.17, y: height * 0.44)
        }
        .frame(width: width, height: height)
    }

    private var backButton: some View {
        Button {
            if domainID == nil {
                appState.selectedTab = .home
            } else {
                dismiss()
            }
        } label: {
            Image(systemName: "chevron.left")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(addBlue)
                .frame(width: 50, height: 50)
                .background(Circle().fill(Color.white.opacity(0.92)))
                .shadow(color: Color.black.opacity(0.07), radius: 10, x: 0, y: 5)
        }
        .buttonStyle(.plain)
    }

    private func growthQuestionCard(width: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 12) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 21, weight: .regular))
                    .foregroundStyle(GrowColors.primary)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(Color(red: 0.96, green: 0.93, blue: 0.86)))

                Text(L10n.key("add.mock.question"))
                    .font(.system(size: 23, weight: .semibold, design: .rounded))
                    .foregroundStyle(addBlue)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
            }

            Text("まずは、今日あったことを短く書いてみましょう。")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(addMuted)
                .padding(.leading, 2)
            captureInput

            VStack(alignment: .leading, spacing: 10) {
                Text("任意：どのあたりに属しそうか Grow に伝える")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(addMuted)
                    .padding(.leading, 2)
                promptGrid(width: max(0, width - 32))
            }

            HStack(alignment: .center, spacing: 9) {
                BundlePNGImage(name: "growth_add_ai_assistant")
                    .scaledToFit()
                    .frame(width: 25, height: 25)

                Text(L10n.key("add.aiGentleHint"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(addMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.80))
                .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(addLine))
                .shadow(color: GrowColors.shadow, radius: 16, x: 0, y: 7)
        )
        .frame(width: width)
    }

    private func promptGrid(width: CGFloat) -> some View {
        let chipWidth = (width - 24) / 4

        return VStack(spacing: 10) {
            HStack(spacing: 8) {
                ForEach(AddPrompt.firstRow) { prompt in
                    promptChip(prompt)
                        .frame(width: chipWidth)
                }
            }
            HStack(spacing: 8) {
                ForEach(AddPrompt.secondRow) { prompt in
                    promptChip(prompt)
                        .frame(width: chipWidth)
                }
            }
        }
    }

    private func promptChip(_ prompt: AddPrompt) -> some View {
        Button {
            selectedPrompt = prompt
        } label: {
            VStack(spacing: 5) {
                Image(systemName: prompt.icon)
                .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(prompt.tint)
                Text(L10n.key(prompt.titleKey))
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(prompt.textColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.62)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
            .background(
                Capsule()
                    .fill(selectedPrompt == prompt ? prompt.tint.opacity(0.12) : Color.white.opacity(0.54))
                    .overlay(Capsule().stroke(selectedPrompt == prompt ? prompt.tint.opacity(0.30) : addLine, lineWidth: 1))
            )
        }
        .buttonStyle(.plain)
    }

    private var captureInput: some View {
        HStack(spacing: 10) {
            Image(systemName: "pencil")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(addMuted)

            TextField("例：初めてフィルムカメラで夜景を撮ってみた。", text: $note)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(GrowColors.text)

            Button {} label: {
                Image(systemName: "mic.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(addMuted)
            }
            .buttonStyle(.plain)

            Button {} label: {
                Image(systemName: "photo")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(addMuted)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white.opacity(0.78))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(addLine))
        )
    }

    private func bottomPlantArea(width: CGFloat) -> some View {
        ZStack(alignment: .top) {
            BundlePNGImage(name: "growth_add_plant_island")
                .scaledToFill()
                .frame(width: width, height: 330)
                .clipped()

            VStack(spacing: 8) {
                Button {
                    path.append(.extraction(note.isEmpty ? L10n.string("add.mock.defaultGrowth") : note, selectedPrompt?.category ?? .other, domainID))
                } label: {
                    HStack(spacing: 9) {
                        Text("整理して")
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 46)
                    .padding(.vertical, 16)
                    .background(
                        Capsule()
                            .fill(GrowColors.primary)
                        .shadow(color: GrowColors.primary.opacity(0.24), radius: 12, x: 0, y: 6)
                    )
                }
                .buttonStyle(.plain)

                Text(L10n.key("add.mock.bottomHint"))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(addMuted)
            }
            .padding(.top, 24)
        }
        .frame(width: width, height: 330)
    }

    private var addBackground: some View {
        LinearGradient(
            colors: [
                GrowColors.mist,
                Color.white,
                GrowColors.background
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    private var addBlue: Color { GrowColors.text }
    private var addMuted: Color { GrowColors.secondaryText }
    private var addLine: Color { Color(red: 0.74, green: 0.69, blue: 0.61).opacity(0.26) }
}

private enum AddPrompt: Identifiable {
    case ai
    case frontend
    case backend
    case uiux
    case photography
    case fitness
    case writing
    case drawing

    static let firstRow: [AddPrompt] = [.ai, .frontend, .backend, .uiux]
    static let secondRow: [AddPrompt] = [.photography, .fitness, .writing, .drawing]

    var id: String { titleKey }

    var titleKey: String {
        switch self {
        case .ai: return "add.topic.ai"
        case .frontend: return "add.topic.frontend"
        case .backend: return "add.topic.backend"
        case .uiux: return "add.topic.uiux"
        case .photography: return "add.topic.photography"
        case .fitness: return "add.topic.fitness"
        case .writing: return "add.topic.writing"
        case .drawing: return "add.topic.drawing"
        }
    }

    var icon: String {
        switch self {
        case .ai: return "sparkles"
        case .frontend: return "curlybraces"
        case .backend: return "server.rack"
        case .uiux: return "square.on.circle"
        case .photography: return "camera"
        case .fitness: return "figure.run"
        case .writing: return "text.book.closed"
        case .drawing: return "paintbrush"
        }
    }

    var tint: Color {
        switch self {
        case .ai: return Color(red: 0.54, green: 0.48, blue: 0.70)
        case .frontend, .backend: return GrowColors.seaBlue
        case .uiux, .drawing: return Color(red: 0.85, green: 0.62, blue: 0.22)
        case .photography: return Color(red: 0.08, green: 0.29, blue: 0.43)
        case .fitness: return GrowColors.primary
        case .writing: return Color(red: 0.64, green: 0.43, blue: 0.23)
        }
    }

    var textColor: Color { tint.opacity(0.92) }

    var category: GrowthCategory {
        switch self {
        case .backend, .frontend, .uiux, .photography, .drawing:
            return .project
        case .fitness:
            return .work
        case .ai, .writing:
            return .learning
        }
    }
}

private struct AddGrowthView_Previews: PreviewProvider {
    static var previews: some View {
        GrowPreviewHost { path in
            AddGrowthView(path: path, domainID: "domain-photography")
        }
        .previewDisplayName("Add Growth")
    }
}
