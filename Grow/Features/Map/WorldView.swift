import PhotosUI
import SwiftUI
import UIKit

struct WorldView: View {
    @Binding var path: [GrowRoute]
    var body: some View { WorldScene(path: $path) }
}

struct WorldScene: View {
    @EnvironmentObject private var appState: GrowAppState
    @Environment(\.scenePhase) private var scenePhase
    @Binding var path: [GrowRoute]
    @State private var showsNewIsland = false
    @State private var showsFirstPrompt = false
    @State private var showsDailyPrompt = false
    @State private var pendingEnergyDomainID: String?
    @State private var pendingEnergyStartProgress = 0.0
    @State private var replayEnergyDomainID: String?
    @State private var replayEnergyStartProgress = 0.0
    @State private var energyReplayRevision = 0
    @State private var showsMimoChat = false
    @State private var worldInsight: HomeGrowthInsight?
    @State private var isLoadingWorldInsight = true

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                GrowSeaBackground()
                worldCanvas(width: proxy.size.width, height: proxy.size.height)
                worldUtilityBar
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
                    .frame(maxHeight: .infinity, alignment: .top)

                worldInbox
                    .padding(.trailing, 18)
                    .padding(.bottom, 0)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)

                if showsFirstPrompt || showsDailyPrompt {
                    Color.black.opacity(0.12)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if showsFirstPrompt {
                                appState.markFirstOpenPromptSeen()
                                showsFirstPrompt = false
                            } else {
                                appState.markDailyOpenPromptSeen()
                                showsDailyPrompt = false
                            }
                        }
                        .transition(.opacity)
                    if showsFirstPrompt {
                        FirstPromptModal(
                            isPresented: $showsFirstPrompt,
                            suggestion: appState.morningSuggestion,
                            onDismiss: appState.markFirstOpenPromptSeen
                        )
                        .padding(.horizontal, 24)
                        .transition(.scale(scale: 0.96).combined(with: .opacity))
                    } else {
                        DailyPromptModal(
                            isPresented: $showsDailyPrompt,
                            onRecordSaved: { domainID, startProgress in
                                pendingEnergyDomainID = domainID
                                pendingEnergyStartProgress = startProgress
                            }
                        )
                        .padding(.horizontal, 24)
                        .transition(.scale(scale: 0.96).combined(with: .opacity))
                    }
                }
            }
            .animation(.easeInOut(duration: 0.2), value: showsFirstPrompt)
            .animation(.easeInOut(duration: 0.2), value: showsDailyPrompt)
        }
        .foregroundStyle(GrowColors.text)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showsNewIsland) { IslandEditor() }
        .fullScreenCover(isPresented: $showsMimoChat) {
            ReflectionChatView()
                .environmentObject(appState)
        }
        .onAppear {
            presentOpenPromptIfNeeded()
            Task { await appState.ensureTodayLetters() }
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            presentOpenPromptIfNeeded()
            Task { await appState.ensureTodayLetters() }
        }
        .onChange(of: showsDailyPrompt) { _, isPresented in
            guard !isPresented, let domainID = pendingEnergyDomainID else { return }
            replayEnergyDomainID = domainID
            replayEnergyStartProgress = pendingEnergyStartProgress
            energyReplayRevision += 1
            pendingEnergyDomainID = nil
        }
        .task(id: "\(appState.world.evidence.count)-\(appState.world.skills.count)") {
            isLoadingWorldInsight = true
            worldInsight = await GrowthOrganizer.reflectHome(
                world: appState.world,
                outputLanguagePreference: appState.profile.aiOutputLanguage
            )
            isLoadingWorldInsight = false
        }
    }

    private func presentOpenPromptIfNeeded() {
        guard !showsFirstPrompt && !showsDailyPrompt else { return }
        // Let the world appear first: the reminder belongs to the world, not
        // to a launch screen.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            guard !showsFirstPrompt && !showsDailyPrompt else { return }
            if appState.shouldShowFirstOpenPrompt {
                showsFirstPrompt = true
            } else if appState.shouldShowDailyOpenPrompt {
                showsDailyPrompt = true
            }
        }
    }

    private var worldUtilityBar: some View {
        HStack(spacing: 10) {
            Button {
                showsDailyPrompt = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(GrowColors.text.opacity(0.82))
                    .frame(width: 40, height: 40)
                    .background(Color.white.opacity(0.58), in: Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.74)))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("記録を追加")

            worldTopFeedback
                .frame(maxWidth: .infinity)

            Button {
                showsMimoChat = true
            } label: {
                Image(systemName: "sparkles")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(GrowColors.seaBlue)
                    .frame(width: 40, height: 40)
                    .background(Color.white.opacity(0.70), in: Circle())
                    .overlay(Circle().stroke(Color.white.opacity(0.84), lineWidth: 1))
                .shadow(color: GrowColors.seaBlue.opacity(0.10), radius: 7, y: 3)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Mimoと話す")
            .accessibilityHint("AIとの振り返り会話を開きます")
        }
    }

    private var worldTopFeedback: some View {
        let aiFeedback = worldInsight?.usedAI == true
            ? [worldInsight?.recentState, worldInsight?.letter].compactMap { $0 }.filter { !$0.isEmpty }
            : []
        let lines = HomeAchievementFeed.lines(
            world: appState.world,
            aiFeedback: aiFeedback,
            todayOneGoal: appState.profile.todayOneGoal
        )

        return Group {
            if isLoadingWorldInsight {
                ProgressView()
                    .controlSize(.mini)
                    .tint(GrowColors.seaBlue.opacity(0.72))
            } else {
                HomeDynamicFeedback(lines: lines)
            }
        }
        .frame(maxWidth: 290)
        .allowsHitTesting(false)
    }

    private var worldInbox: some View {
        let unreadCount = appState.unreadLetterCount
        return Button {
            path.append(.aiLetters())
        } label: {
            AILetterInboxControl(
                unreadCount: unreadCount,
                bubbleText: "新しい手紙が\(unreadCount)通あります"
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("AIからの手紙")
        .accessibilityHint("世界とすべての島に届いた手紙を開きます")
        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: unreadCount)
    }

    private func worldCanvas(width: CGFloat, height: CGFloat) -> some View {
        let canvas = CGSize(width: width, height: height)
        let count = appState.world.orderedDomains.count
        let hasAddNode = count < GrowthWorld.islandLimit
        let peripheralCount = count + (hasAddNode ? 1 : 0)
        let islandWidth = WorldMapLayout.islandWidth(for: width, count: peripheralCount)
        let homeWidth = WorldMapLayout.homeWidth(for: width, count: peripheralCount)
        let center = WorldMapLayout.homePoint(in: canvas, homeWidth: homeWidth)
        let points = WorldMapLayout.peripheralPoints(
            count: peripheralCount,
            in: canvas,
            nodeWidth: islandWidth
        )
        let highlightedDomainID = appState.lastEvidenceID
            .flatMap { id in appState.world.evidence.first(where: { $0.id == id }) }
            .flatMap { item in appState.world.skill(id: item.skillId)?.domainId }

        return ZStack {
            WorldTideRoutes(canvasSize: canvas)
            WorldSeaDetails(canvasSize: canvas)

            WorldHomeIslandNode(width: homeWidth) {
                path.append(.home)
            }
            .position(center)

            ForEach(Array(appState.world.orderedDomains.enumerated()), id: \.element.id) { index, domain in
                WorldDomainIslandNode(
                    domain: domain,
                    width: islandWidth,
                    spots: appState.world.growthSpots(for: domain.id),
                    energy: appState.world.energyState(for: domain.id),
                    highlighted: highlightedDomainID == domain.id,
                    energyCelebrationToken: replayEnergyDomainID == domain.id ? energyReplayRevision : nil,
                    energyAnimationStartProgress: replayEnergyDomainID == domain.id ? replayEnergyStartProgress : nil
                ) {
                    path.append(.island(domain.id))
                }
                .position(points[index])
            }

            if hasAddNode, points.indices.contains(count) {
                WorldAddIslandNode {
                    showsNewIsland = true
                }
                .position(points[count])
            }
        }
        .frame(width: width, height: height)
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: count)
    }
}

/// A single, fixed-size mailbox affordance. The optional bubble lives inside
/// the same 52pt vertical coordinate space as the envelope, so both World and
/// Island views keep their visual centres aligned without per-screen offsets.
struct AILetterInboxControl: View {
    let unreadCount: Int
    let bubbleText: String

    var body: some View {
        HStack(alignment: .center, spacing: 4) {
            if unreadCount > 0 {
                Text(verbatim: bubbleText)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(GrowColors.text.opacity(0.82))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 8)
                    .background(Color.white.opacity(0.58), in: Capsule())
                    .frame(height: 52, alignment: .center)
                    .transition(.opacity.combined(with: .scale(scale: 0.94, anchor: .trailing)))
            }

            ZStack(alignment: .topTrailing) {
                Image(systemName: "envelope.fill")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundStyle(GrowColors.seaBlue)
                    .frame(width: 52, height: 52)
                if unreadCount > 0 {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                        .offset(x: -3, y: 7)
                }
            }
            .frame(width: 52, height: 52)
        }
        .fixedSize()
    }
}

private enum WorldMapLayout {
    static func homeWidth(for width: CGFloat, count: Int) -> CGFloat {
        let base = min(184, max(132, width * 0.43))
        return count >= 8 ? base * 0.90 : base
    }

    static func islandWidth(for width: CGFloat, count: Int) -> CGFloat {
        let base = min(118, max(76, width * 0.26))
        switch count {
        case 8...: return base * 0.76
        case 6...7: return base * 0.86
        case 4...5: return base * 0.94
        default: return base
        }
    }

    static func homePoint(in canvas: CGSize, homeWidth: CGFloat) -> CGPoint {
        CGPoint(x: canvas.width / 2, y: max(homeWidth * 0.76, canvas.height * 0.52))
    }

    static func peripheralPoints(count: Int, in canvas: CGSize, nodeWidth: CGFloat) -> [CGPoint] {
        guard count > 0 else { return [] }
        let half = nodeWidth / 2
        let horizontalRadius = max(82, canvas.width / 2 - half - 16)
        let verticalRadius = max(140, canvas.height / 2 - half - 92)
        let center = CGPoint(x: canvas.width / 2, y: max(nodeWidth * 1.1, canvas.height * 0.52))
        let basePhase: CGFloat = -CGFloat.pi / 2
        let phase: CGFloat = count % 2 == 0 ? basePhase : basePhase + CGFloat.pi / 9

        return (0..<count).map { index in
            let angle: CGFloat = phase + (CGFloat(index) / CGFloat(count)) * (CGFloat.pi * 2)
            let raw = CGPoint(
                x: center.x + cos(angle) * horizontalRadius,
                y: center.y + sin(angle) * verticalRadius
            )
            // Names travel with the node. Clamping the center keeps both the
            // image and its two-line name within the visible world.
            return CGPoint(
                x: min(max(raw.x, half + 8), canvas.width - half - 8),
                y: min(max(raw.y, half + 42), canvas.height - half - 42)
            )
        }
    }
}

private struct WorldTideRoutes: View {
    let canvasSize: CGSize

    var body: some View {
        Path { path in
            let width = canvasSize.width
            let height = canvasSize.height
            path.move(to: CGPoint(x: width * 0.08, y: height * 0.26))
            path.addCurve(
                to: CGPoint(x: width * 0.92, y: height * 0.34),
                control1: CGPoint(x: width * 0.28, y: height * 0.05),
                control2: CGPoint(x: width * 0.72, y: height * 0.10)
            )
            path.addCurve(
                to: CGPoint(x: width * 0.82, y: height * 0.77),
                control1: CGPoint(x: width * 0.98, y: height * 0.48),
                control2: CGPoint(x: width * 0.94, y: height * 0.67)
            )
            path.addCurve(
                to: CGPoint(x: width * 0.16, y: height * 0.80),
                control1: CGPoint(x: width * 0.60, y: height * 0.90),
                control2: CGPoint(x: width * 0.34, y: height * 0.91)
            )
        }
        .stroke(Color.white.opacity(0.24), style: StrokeStyle(lineWidth: 1, dash: [2, 12]))
        .frame(width: canvasSize.width, height: canvasSize.height)
        .allowsHitTesting(false)
    }
}

private struct WorldSeaDetails: View {
    let canvasSize: CGSize

    private let details: [(CGFloat, CGFloat, CGFloat)] = [
        (0.11, 0.10, 5), (0.82, 0.12, 4), (0.34, 0.22, 3),
        (0.68, 0.43, 5), (0.23, 0.66, 4), (0.88, 0.72, 3),
        (0.40, 0.89, 4), (0.12, 0.91, 3)
    ]

    var body: some View {
        ZStack {
            ForEach(Array(details.enumerated()), id: \.offset) { _, detail in
                Circle()
                    .fill(Color.white.opacity(0.42))
                    .frame(width: detail.2, height: detail.2)
                    .position(x: canvasSize.width * detail.0, y: canvasSize.height * detail.1)
            }
        }
        .frame(width: canvasSize.width, height: canvasSize.height)
        .allowsHitTesting(false)
    }
}

private struct WorldHomeIslandNode: View {
    let width: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                BundlePNGImage(name: IslandStyle.home.imageName)
                    .scaledToFit()
                    .frame(width: width, height: width)
                    .shadow(color: GrowColors.primary.opacity(0.18), radius: 14, y: 8)
                Text("Home")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(GrowColors.text)
            }
            .frame(width: width)
        }
        .buttonStyle(WorldIslandButtonStyle())
        .accessibilityLabel("Home")
    }
}

private struct WorldDomainIslandNode: View {
    let domain: GrowthDomain
    let width: CGFloat
    let spots: [GrowthSpotSnapshot]
    let energy: IslandEnergyState
    let highlighted: Bool
    let energyCelebrationToken: Int?
    let energyAnimationStartProgress: Double?
    let action: () -> Void
    @State private var glowing = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                ZStack {
                    BundlePNGImage(name: energy.islandImageName)
                        .scaledToFit()
                        .frame(width: width, height: width)
                        .shadow(color: GrowColors.seaBlue.opacity(0.11), radius: 10, y: 5)
                }
                .shadow(
                    color: highlighted && glowing ? GrowColors.primary.opacity(0.48) : .clear,
                    radius: highlighted && glowing ? 15 : 0
                )
                HStack(spacing: 5) {
                    GrowthEnergyRing(
                        state: energy,
                        compact: true,
                        energyCelebrationToken: energyCelebrationToken,
                        startingProgress: energyAnimationStartProgress
                    )
                    Text("Lv. \(energy.level)")
                        .font(.system(size: max(10, min(12, width * 0.10)), weight: .bold, design: .rounded))
                        .foregroundStyle(GrowColors.text.opacity(0.68))
                }
                Text(verbatim: domain.name)
                    .font(.system(size: max(11, min(14, width * 0.12)), weight: .semibold, design: .rounded))
                    .foregroundStyle(GrowColors.text)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.72)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: width)
        }
        .buttonStyle(WorldIslandButtonStyle())
        .accessibilityLabel(domain.name)
        .onAppear {
            guard highlighted else { return }
            withAnimation(.easeInOut(duration: 0.8).repeatCount(3, autoreverses: true)) {
                glowing = true
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.78), value: energy.lifetimeEnergy)
    }
}

private struct WorldAddIslandNode: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.20))
                    Circle()
                        .stroke(Color.white.opacity(0.78), style: StrokeStyle(lineWidth: 1.5, dash: [3, 5]))
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(GrowColors.text.opacity(0.76))
                }
                .frame(width: 58, height: 58)

                Text("＋ Island")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(GrowColors.text.opacity(0.74))
                    .lineLimit(1)
            }
            .frame(width: 82)
        }
        .buttonStyle(WorldIslandButtonStyle())
        .accessibilityLabel("＋ Island")
    }
}

private struct WorldIslandButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.82 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

struct GrowthSpotPlant: View {
    let stage: GrowthSpotStage
    var size: CGFloat = 58
    var highlighted = false
    @State private var pulse = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Ellipse()
                .fill(GrowColors.text.opacity(0.10))
                .frame(width: size * 0.68, height: size * 0.16)

            if stage == .seed {
                Circle()
                    .fill(GrowColors.sand)
                    .frame(width: size * 0.24, height: size * 0.24)
                    .offset(y: -size * 0.06)
            } else {
                Capsule()
                    .fill(GrowColors.primary.opacity(0.90))
                    .frame(width: max(2, size * 0.075), height: size * 0.48)
                    .offset(y: -size * 0.10)

                leaf(width: size * 0.28, height: size * 0.16)
                    .rotationEffect(.degrees(-32))
                    .offset(x: -size * 0.13, y: -size * 0.27)

                if stage.rawValue >= GrowthSpotStage.leafy.rawValue {
                    leaf(width: size * 0.34, height: size * 0.18)
                        .rotationEffect(.degrees(32))
                        .offset(x: size * 0.15, y: -size * 0.36)
                    leaf(width: size * 0.25, height: size * 0.14)
                        .rotationEffect(.degrees(-24))
                        .offset(x: -size * 0.12, y: -size * 0.47)
                }

                if stage == .blooming {
                    flower
                        .offset(y: -size * 0.60)
                }
            }
        }
        .frame(width: size, height: size)
        .scaleEffect(highlighted && pulse ? 1.08 : 1)
        .shadow(
            color: highlighted && pulse ? GrowColors.primary.opacity(0.48) : GrowColors.primary.opacity(0.12),
            radius: highlighted && pulse ? size * 0.24 : size * 0.07
        )
        .onAppear {
            guard highlighted else { return }
            withAnimation(.easeInOut(duration: 0.75).repeatCount(3, autoreverses: true)) {
                pulse = true
            }
        }
        .accessibilityHidden(true)
    }

    private func leaf(width: CGFloat, height: CGFloat) -> some View {
        Ellipse()
            .fill(GrowColors.primary)
            .frame(width: width, height: height)
    }

    private var flower: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { index in
                Circle()
                    .fill(index.isMultiple(of: 2) ? GrowColors.blush : GrowColors.sand)
                    .frame(width: size * 0.20, height: size * 0.20)
                    .offset(y: -size * 0.105)
                    .rotationEffect(.degrees(Double(index) * 72))
            }
            Circle()
                .fill(Color.white.opacity(0.92))
                .frame(width: size * 0.13, height: size * 0.13)
        }
        .frame(width: size * 0.44, height: size * 0.44)
    }
}

struct GrowthEnergyRing: View {
    let state: IslandEnergyState
    var compact = false
    var energyCelebrationToken: Int? = nil
    var startingProgress: Double? = nil
    @State private var displayedProgress: Double?
    @State private var isEnergizing = false

    private var visibleProgress: Double {
        displayedProgress ?? state.progress
    }

    var body: some View {
        let diameter: CGFloat = compact ? 20 : 36
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.62), lineWidth: compact ? 2 : 3)
            Circle()
                .trim(from: 0, to: max(0.025, visibleProgress))
                .stroke(
                    GrowColors.sand,
                    style: StrokeStyle(lineWidth: compact ? 2 : 3, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            Image(systemName: "sparkles")
                .font(.system(size: compact ? 8 : 13, weight: .semibold))
                .foregroundStyle(GrowColors.text.opacity(0.70))
        }
        .frame(width: diameter, height: diameter)
        .scaleEffect(isEnergizing ? 1.16 : 1)
        .shadow(
            color: isEnergizing ? GrowColors.sand.opacity(0.54) : .clear,
            radius: isEnergizing ? 8 : 0
        )
        .onAppear {
            displayedProgress = state.progress
        }
        .onChange(of: energyCelebrationToken) { _, token in
            guard token != nil else { return }

            // Replay only once the confirmation card has gone away. This lets
            // the person actually see which island received the new energy.
            displayedProgress = startingProgress ?? 0
            withAnimation(.easeOut(duration: 0.86)) {
                displayedProgress = state.progress
                isEnergizing = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.92) {
                withAnimation(.easeOut(duration: 0.22)) {
                    isEnergizing = false
                }
            }
        }
        .accessibilityLabel("Energy")
        .accessibilityValue("\(Int(visibleProgress * 100))パーセント")
    }
}

struct GrowthEnergyBar: View {
    let state: IslandEnergyState
    /// Completion cards pass a real pre-save value so the newly earned part
    /// of the bar is easy to notice rather than appearing as a static result.
    var animatesOnAppear = false
    var startingProgress: Double? = nil
    @State private var displayedProgress: Double = 0

    private var visibleProgress: Double {
        animatesOnAppear ? displayedProgress : state.progress
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 7) {
                Text("Energy")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                Spacer(minLength: 8)
                Text(state.nextLevelThreshold == nil ? "Lv. 10" : "次のLv. \(state.level + 1)")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.secondaryText)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.54))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [GrowColors.energyStart, GrowColors.sand],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: proxy.size.width * visibleProgress)
                }
            }
            .frame(height: 7)
        }
        .onAppear {
            guard animatesOnAppear else { return }
            displayedProgress = startingProgress ?? 0
            withAnimation(.easeOut(duration: 0.95).delay(0.20)) {
                displayedProgress = state.progress
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(
            state.nextLevelThreshold == nil
                ? "Level 10、Energy \(state.lifetimeEnergy)"
                : "\(Int(visibleProgress * 100))パーセント、次の Level \(state.level + 1)"
        )
    }
}

struct IslandDecorationOverlay: View {
    let decorations: [IslandDecoration]
    var compact = false

    private let positions: [(CGFloat, CGFloat)] = [
        (0.28, 0.48), (0.70, 0.46), (0.40, 0.30), (0.61, 0.31)
    ]

    var body: some View {
        GeometryReader { proxy in
            ForEach(Array(decorations.prefix(positions.count).enumerated()), id: \.element.id) { index, decoration in
                Image(systemName: decoration.symbol)
                    .font(.system(size: compact ? max(8, proxy.size.width * 0.09) : max(16, proxy.size.width * 0.075), weight: .semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(decorationColor(decoration))
                    .shadow(color: decorationColor(decoration).opacity(0.28), radius: compact ? 3 : 7)
                    .position(
                        x: proxy.size.width * positions[index].0,
                        y: proxy.size.height * positions[index].1
                    )
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func decorationColor(_ decoration: IslandDecoration) -> Color {
        switch decoration {
        case .flower: return GrowColors.blush
        case .lantern: return GrowColors.sand
        case .tree: return GrowColors.primary
        case .cottage: return GrowColors.text.opacity(0.78)
        }
    }
}

private struct WorldGrowthSpotCluster: View {
    let spots: [GrowthSpotSnapshot]
    private let positions: [(CGFloat, CGFloat)] = [
        (0.38, 0.42), (0.58, 0.39), (0.47, 0.28), (0.68, 0.50)
    ]

    var body: some View {
        GeometryReader { proxy in
            ForEach(Array(spots.prefix(positions.count).enumerated()), id: \.element.id) { index, spot in
                GrowthSpotPlant(stage: spot.stage, size: max(13, proxy.size.width * 0.15))
                    .position(
                        x: proxy.size.width * positions[index].0,
                        y: proxy.size.height * positions[index].1
                    )
            }
        }
        .allowsHitTesting(false)
    }
}

/// The first encounter of the day is intentionally only a gentle intention.
/// Recording stays a separate, later choice so opening Grow never begins with
/// a form.
struct FirstPromptModal: View {
    @Binding var isPresented: Bool
    let suggestion: MorningSuggestion
    let onDismiss: () -> Void

    private var isMorning: Bool { Calendar.current.component(.hour, from: .now) < 12 }

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: isMorning ? "sunrise.fill" : "sparkles")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(GrowColors.seaBlue)
                .padding(.top, 4)

            VStack(spacing: 9) {
                Text(isMorning ? "おはよう！" : "こんにちは！")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text(verbatim: isMorning ? suggestion.popup : suggestion.afternoonChat)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(GrowColors.text.opacity(0.80))
            }

            Button {
                onDismiss()
                isPresented = false
            } label: {
                Text("わかった")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(GrowColors.primary, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(26)
        .frame(maxWidth: 420)
        .background(Color.white.opacity(0.86), in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(Color.white.opacity(0.88), lineWidth: 1.2))
        .shadow(color: GrowColors.primary.opacity(0.16), radius: 24, y: 12)
    }
}

struct DailyPromptModal: View {
    private enum Stage {
        case capture
        case organizing
        case candidate
        case guidance
        case saved
    }

    private enum EditableField: Hashable {
        case island
        case experience
        case skill
        case detail
    }

    @EnvironmentObject private var appState: GrowAppState
    @Binding var isPresented: Bool
    let preferredDomainID: String?
    let marksDailyPromptSeen: Bool
    let onRecordSaved: ((String, Double) -> Void)?
    @State private var text = ""
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var photoData: [Data] = []
    @StateObject private var speechController = AddGrowthSpeechController()
    @State private var isVoiceCaptureActive = false
    @State private var stage: Stage = .capture
    @State private var draft = GrowthDraft(evidenceText: "")
    @State private var candidates: [OrganizedGrowthCandidate] = []
    @State private var candidateIndex = 0
    @State private var selectedCandidateIDs: Set<String> = []
    @State private var followUpQuestion = ""
    @State private var nonGrowthReflection = ""
    @State private var nonGrowthNextStep = ""
    @State private var usedFallback = false
    @State private var editingField: EditableField?
    @State private var isCreatingNewIsland = false
    @State private var errorMessage: String?
    @State private var savedEnergyStartProgress: Double?
    @State private var showsReflectionChat = false

    init(
        isPresented: Binding<Bool>,
        preferredDomainID: String? = nil,
        marksDailyPromptSeen: Bool = true,
        onRecordSaved: ((String, Double) -> Void)? = nil
    ) {
        _isPresented = isPresented
        self.preferredDomainID = preferredDomainID
        self.marksDailyPromptSeen = marksDailyPromptSeen
        self.onRecordSaved = onRecordSaved
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if stage == .capture {
                HStack(spacing: 0) {
                    Color.clear
                        .frame(width: 28, height: 28)

                    Text("今日はどんな一日だった？")
                        .font(.system(size: 21, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                        .minimumScaleFactor(0.80)
                        .frame(maxWidth: .infinity)

                    Color.clear
                        .frame(width: 28, height: 28)
                }
            }

            switch stage {
            case .capture:
                VStack(spacing: 14) {
                    // Keep the photo control attached to the lower-right of
                    // voice capture without placing either hit target on top
                    // of the other.
                    HStack(alignment: .bottom, spacing: 10) {
                        Button {
                            recordVoiceDirectly()
                        } label: {
                            Image(systemName: speechController.isRecording ? "stop.fill" : "mic.fill")
                                .font(.system(size: 38, weight: .medium))
                                .foregroundStyle(speechController.isRecording ? Color.red : GrowColors.seaBlue)
                                .frame(width: 132, height: 132)
                                .background(
                                    Circle()
                                        .fill(GrowColors.softBlue.opacity(0.96))
                                        .overlay(Circle().stroke(speechController.isRecording ? Color.red.opacity(0.66) : GrowColors.seaBlue.opacity(0.34), lineWidth: speechController.isRecording ? 3 : 1.5))
                                        .overlay(
                                            Circle()
                                                .fill(GrowColors.seaBlue.opacity(0.10))
                                                .padding(9)
                                        )
                                )
                                .shadow(color: GrowColors.seaBlue.opacity(0.16), radius: 16, y: 8)
                        }
                        .buttonStyle(.plain)
                        .disabled(speechController.isPreparing || speechController.isTranscribing)
                        .accessibilityLabel(speechController.isRecording ? "録音を止める" : "声で記録")

                        PhotosPicker(selection: $selectedPhotos, maxSelectionCount: 8, matching: .images) {
                            promptSecondaryLabel(icon: "photo")
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(photoData.isEmpty ? "写真を追加" : "写真 \(photoData.count)枚を追加")
                        .padding(.bottom, -10)
                    }
                    .frame(height: 142)

                    if speechController.isRecording || speechController.isPreparing || speechController.isTranscribing,
                       let status = speechController.statusMessage {
                        Text(verbatim: status)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(speechController.isRecording ? Color.red.opacity(0.82) : GrowColors.secondaryText)
                    }

                    ZStack(alignment: .topLeading) {
                        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text("文字を入力…")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(GrowColors.secondaryText.opacity(0.72))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 16)
                                .allowsHitTesting(false)
                        }
                        TextEditor(text: $text)
                            .frame(height: 70)
                            .padding(8)
                            .scrollContentBackground(.hidden)
                    }
                    .background(Color.white.opacity(0.62), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.72)))
                    .accessibilityLabel("記録の内容")

                    if !photoData.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                        ForEach(Array(photoData.enumerated()), id: \.offset) { index, data in
                            if let image = UIImage(data: data) {
                                ZStack(alignment: .topTrailing) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 50, height: 50)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                                    Button {
                                        photoData.remove(at: index)
                                    } label: {
                                        Image(systemName: "minus.circle.fill")
                                            .font(.system(size: 17, weight: .semibold))
                                            .foregroundStyle(GrowColors.text.opacity(0.76))
                                            .background(Color.white, in: Circle())
                                    }
                                    .buttonStyle(.plain)
                                    .offset(x: 6, y: -6)
                                    .accessibilityLabel("写真を削除")
                                }
                            }
                        }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .frame(maxWidth: .infinity)

                Button(action: organize) {
                    Text("AIに整理")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(GrowColors.seaBlue, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && photoData.isEmpty)

                Button {
                    showsReflectionChat = true
                } label: {
                    Label("Mimoと話す", systemImage: "sparkles")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(GrowColors.seaBlue)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(Color.white.opacity(0.84), in: Capsule())
                        .overlay(Capsule().stroke(GrowColors.seaBlue.opacity(0.18)))
                }
                .buttonStyle(.plain)

                Button("あとで") { dismissLater() }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(GrowColors.secondaryText)
                    .frame(maxWidth: .infinity)

            case .organizing:
                VStack(spacing: 16) {
                    ProgressView()
                    Text("AIが記録を整理しています…")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(GrowColors.secondaryText)
                }
                .frame(maxWidth: .infinity, minHeight: 160)

            case .candidate:
                candidateCard

            case .guidance:
                guidanceCard

            case .saved:
                VStack(spacing: 12) {
                    if let savedDomain {
                        BundlePNGImage(name: savedDomain.islandStyle.imageName)
                            .scaledToFit()
                            .frame(height: 154)
                            .shadow(color: GrowColors.primary.opacity(0.24), radius: 17, y: 8)
                    }
                    Text("「\(draft.experienceTitle.isEmpty ? draft.skillName : draft.experienceTitle)」が、この島の新しい力になりました。")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(GrowColors.secondaryText)
                        .multilineTextAlignment(.center)

                    if let savedEnergy {
                        GrowthEnergyBar(
                            state: savedEnergy,
                            animatesOnAppear: true,
                            startingProgress: savedEnergyStartProgress
                        )
                            .padding(.horizontal, 12)
                    }

                    Button(action: dismissLater) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 42, height: 42)
                            .background(GrowColors.primary, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("世界に戻る")
                }
                .frame(maxWidth: .infinity, minHeight: 250)
            }
        }
        .padding(22)
        .frame(maxWidth: 360)
        .background {
            BundlePNGImage(name: "growth_home_sea_bg")
                .scaledToFill()
                .overlay(Color.white.opacity(0.25))
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Color.white.opacity(0.92), lineWidth: 1))
        .shadow(color: GrowColors.shadow.opacity(1.5), radius: 28, y: 14)
        .onChange(of: selectedPhotos) { _, items in
            Task {
                var loaded: [Data] = []
                for item in items {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        loaded.append(data)
                    }
                }
                await MainActor.run {
                    photoData = loaded
                    if !loaded.isEmpty, text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        text = L10n.string("phase1.photo.note")
                    }
                }
            }
        }
        .onChange(of: speechController.transcript) { _, transcript in
            let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
            guard isVoiceCaptureActive, !trimmed.isEmpty else { return }
            // Keep the recognized words in the always-visible editor so the
            // person can confirm or amend them before AI organization.
            isVoiceCaptureActive = false
            text = trimmed
        }
        .onDisappear { speechController.cancelRecording() }
        .fullScreenCover(isPresented: $showsReflectionChat) {
            ReflectionChatView(preferredDomainID: preferredDomainID)
                .environmentObject(appState)
        }
    }

    private func recordVoiceDirectly() {
        if speechController.isRecording {
            speechController.stopRecording()
            return
        }
        isVoiceCaptureActive = true
        speechController.toggleRecording()
    }

    private func promptSecondaryLabel(icon: String) -> some View {
        Image(systemName: icon)
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(GrowColors.text.opacity(0.76))
            .frame(width: 50, height: 50)
            .background(Color.white.opacity(0.58), in: Circle())
            .overlay(Circle().stroke(Color.white.opacity(0.78)))
    }

    private var savedDomain: GrowthDomain? {
        if let domainID = draft.domainId, let domain = appState.world.domain(id: domainID) {
            return domain
        }
        return appState.world.orderedDomains.first {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines)
                .localizedCaseInsensitiveCompare(draft.domainName.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
        }
    }

    private var savedEnergy: IslandEnergyState? {
        savedDomain.map { appState.world.energyState(for: $0.id) }
    }

    private var candidateCard: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                candidateNavigation
                candidateRow(.island, label: "島", value: draft.domainName)
                candidateRow(.experience, label: "経験", value: draft.experienceTitle)
                candidateRow(.skill, label: "Skill", value: draft.skillName)
                candidateRow(.detail, label: "詳細", value: draft.evidenceText)
                if let notice = currentCandidate?.newIslandNotice {
                    proposalNotice(notice, icon: "plus.circle.fill")
                }
                if let notice = currentCandidate?.newSkillNotice {
                    proposalNotice(notice, icon: "sparkles")
                }
                Toggle("この候補を残す", isOn: currentSelection)
                    .tint(GrowColors.seaBlue)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                if let errorMessage {
                    Text(verbatim: errorMessage)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.red)
                }
                Button(action: saveSelectedDrafts) {
                    Text(selectedCandidateIDs.count > 1 ? "選んだ経験を残す" : "この経験を残す")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(GrowColors.primary, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(selectedCandidateIDs.isEmpty)

                HStack {
                    Button {
                        editingField = nil
                        stage = .capture
                    } label: {
                        Label("前のページへ戻る", systemImage: "arrow.left")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(GrowColors.secondaryText.opacity(0.76))
                    }
                    .buttonStyle(.plain)
                    Spacer(minLength: 0)
                }
            }
        }
        .frame(maxHeight: 430)
    }

    @ViewBuilder
    private func candidateRow(_ field: EditableField, label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(verbatim: label)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(GrowColors.secondaryText)
                Spacer()
                Button {
                    editingField = editingField == field ? nil : field
                } label: {
                    Image(systemName: editingField == field ? "checkmark.circle.fill" : "pencil.circle.fill")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(GrowColors.seaBlue)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(label)を編集")
            }

            if editingField == field {
                switch field {
                case .island:
                    islandPicker
                case .experience:
                    TextField("経験", text: $draft.experienceTitle, axis: .vertical)
                        .lineLimit(1...3)
                case .skill:
                    TextField("Skill", text: $draft.skillName, axis: .vertical)
                        .lineLimit(1...3)
                case .detail:
                    TextEditor(text: $draft.evidenceText)
                        .frame(minHeight: 78)
                        .scrollContentBackground(.hidden)
                }
            } else {
                Text(verbatim: value)
                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.60), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(GrowColors.line))
    }

    private var islandPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Menu {
                ForEach(appState.world.orderedDomains) { domain in
                    Button(domain.name) {
                        draft.domainId = domain.id
                        draft.domainName = domain.name
                        draft.islandStyle = domain.islandStyle
                        isCreatingNewIsland = false
                    }
                }
                if appState.world.domains.count < GrowthWorld.islandLimit {
                    Divider()
                    Button("＋ 新しい島をつくる") {
                        draft.domainId = nil
                        isCreatingNewIsland = true
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    Text(verbatim: draft.domainId.flatMap { appState.world.domain(id: $0)?.name } ?? draft.domainName)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(GrowColors.text)
                .padding(12)
                .background(Color.white.opacity(0.74), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            if isCreatingNewIsland {
                TextField("新しい島の名前", text: $draft.domainName)
                    .lineLimit(1...2)
                    .padding(12)
                    .background(Color.white.opacity(0.74), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .onChange(of: draft.domainName) { _, name in
                        draft.islandStyle = .suggested(for: name)
                    }
            }
        }
    }

    private var currentCandidate: OrganizedGrowthCandidate? {
        guard candidates.indices.contains(candidateIndex) else { return nil }
        return candidates[candidateIndex]
    }

    private var currentSelection: Binding<Bool> {
        Binding(
            get: { currentCandidate.map { selectedCandidateIDs.contains($0.id) } ?? false },
            set: { selected in
                guard let candidate = currentCandidate else { return }
                if selected { selectedCandidateIDs.insert(candidate.id) }
                else { selectedCandidateIDs.remove(candidate.id) }
            }
        )
    }

    private var candidateNavigation: some View {
        Group {
            if candidates.count > 1 {
                HStack {
                    Button { moveCandidate(by: -1) } label: { Image(systemName: "chevron.left") }
                        .disabled(candidateIndex == 0)
                    Spacer()
                    Text("\(candidateIndex + 1) / \(candidates.count)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(GrowColors.secondaryText)
                    Spacer()
                    Button { moveCandidate(by: 1) } label: { Image(systemName: "chevron.right") }
                        .disabled(candidateIndex == candidates.count - 1)
                }
                .foregroundStyle(GrowColors.seaBlue)
            }
        }
    }

    private var guidanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(followUpQuestion.isEmpty ? "今は記録にする内容を決めなくても大丈夫です。" : followUpQuestion)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
            if !nonGrowthReflection.isEmpty {
                Text(nonGrowthReflection)
                    .foregroundStyle(GrowColors.secondaryText)
            }
            if !nonGrowthNextStep.isEmpty {
                Text(nonGrowthNextStep)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.seaBlue)
            }
            Button("あとで") { dismissLater() }
                .foregroundStyle(GrowColors.secondaryText)
        }
        .frame(maxWidth: .infinity, minHeight: 180, alignment: .leading)
    }

    private func proposalNotice(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundStyle(GrowColors.seaBlue)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func moveCandidate(by amount: Int) {
        syncCurrentCandidate()
        let next = candidateIndex + amount
        guard candidates.indices.contains(next) else { return }
        candidateIndex = next
        draft = candidates[next].draft
        editingField = nil
    }

    private func syncCurrentCandidate() {
        guard candidates.indices.contains(candidateIndex) else { return }
        candidates[candidateIndex].draft = draft
    }

    private func organize() {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty || !photoData.isEmpty else { return }
        stage = .organizing
        Task {
            let result = await GrowthOrganizer.organize(
                text: input.isEmpty ? L10n.string("phase1.photo.note") : input,
                domainID: preferredDomainID,
                world: appState.world,
                outputLanguagePreference: appState.profile.aiOutputLanguage
            )
            guard !Task.isCancelled else { return }
            candidates = result.candidates.map { candidate in
                var candidate = candidate
                candidate.draft.photoCount = photoData.count
                return candidate
            }
            candidateIndex = 0
            selectedCandidateIDs = Set(candidates.prefix(1).map(\.id))
            if let first = candidates.first { draft = first.draft }
            followUpQuestion = result.followUpQuestion
            nonGrowthReflection = result.reflection
            nonGrowthNextStep = result.nextStep
            usedFallback = result.isFallback
            stage = candidates.isEmpty ? .guidance : .candidate
        }
    }

    private func saveSelectedDrafts() {
        syncCurrentCandidate()
        let drafts = candidates.filter { selectedCandidateIDs.contains($0.id) }.map(\.draft)
        guard let displayedDraft = drafts.last else { return }
        do {
            let existingDomainID = displayedDraft.domainId ?? appState.world.orderedDomains.first {
                $0.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    .localizedCaseInsensitiveCompare(displayedDraft.domainName.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
            }?.id
            let energyBeforeSave = existingDomainID.map { appState.world.energyState(for: $0) }
            for candidateDraft in drafts { try appState.confirm(candidateDraft) }
            draft = displayedDraft
            if let finalEnergy = savedEnergy {
                // New islands do not have a previous bar. For them, the
                // earned segment begins at the start of this contribution.
                if let energyBeforeSave, finalEnergy.progress >= energyBeforeSave.progress {
                    savedEnergyStartProgress = energyBeforeSave.progress
                } else {
                    // A completed cycle begins a fresh Level. Fill the new
                    // bar forward instead of animating backwards.
                    savedEnergyStartProgress = finalEnergy.progressBeforeAdding(
                        GrowthEvidence.defaultEnergy(
                            photoCount: displayedDraft.photoCount,
                            isNewSkill: true
                        )
                    )
                }
                if let domainID = savedDomain?.id {
                    onRecordSaved?(domainID, savedEnergyStartProgress ?? 0)
                }
            }
            errorMessage = nil
            stage = .saved
        } catch {
            errorMessage = growthErrorMessage(error)
        }
    }

    private func dismissLater() {
        if marksDailyPromptSeen { appState.markDailyOpenPromptSeen() }
        isPresented = false
    }
}

struct HomeIslandDetailView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    @State private var insight: HomeGrowthInsight?
    @State private var isLoadingInsight = true
    @State private var showsMimoChat = false

    var body: some View {
        HomeRoomScene(
            // The Home sentence is authored by the on-device model when it is
            // available. A local sentence is intentionally reserved for a
            // failed/unavailable response, not shown ahead of the AI result.
            aiFeedback: insight?.usedAI == true
                ? [insight?.recentState, insight?.letter].compactMap { $0 }.filter { !$0.isEmpty }
                : [],
            world: appState.world,
            todayOneGoal: appState.profile.todayOneGoal,
            isLoadingFeedback: isLoadingInsight,
            unreadLetterCount: appState.unreadLetterCount,
            onHistory: { path.append(.history) },
            onLetter: { path.append(.aiLetters()) },
            onChat: { showsMimoChat = true },
            onSettings: { path.append(.me) }
        )
        .foregroundStyle(GrowColors.text)
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .task(id: "\(appState.world.evidence.count)-\(appState.world.skills.count)") {
            isLoadingInsight = true
            insight = await GrowthOrganizer.reflectHome(
                world: appState.world,
                outputLanguagePreference: appState.profile.aiOutputLanguage
            )
            isLoadingInsight = false
        }
        .fullScreenCover(isPresented: $showsMimoChat) {
            ReflectionChatView()
                .environmentObject(appState)
        }
    }
}

/// Home is a quiet base inside the world. The four illustrated possessions are
/// the navigation — there is no enclosing panel or app-style icon grid.
private struct HomeRoomScene: View {
    let aiFeedback: [String]
    let world: GrowthWorld
    let todayOneGoal: String?
    let isLoadingFeedback: Bool
    let unreadLetterCount: Int
    let onHistory: () -> Void
    let onLetter: () -> Void
    let onChat: () -> Void
    let onSettings: () -> Void
    @State private var celebrateMilestone = false

    private var feedbackLines: [String] {
        HomeAchievementFeed.lines(
            world: world,
            aiFeedback: aiFeedback,
            todayOneGoal: todayOneGoal
        )
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                HomeBackground()

                if isLoadingFeedback {
                    ProgressView()
                        .controlSize(.mini)
                        .tint(GrowColors.seaBlue.opacity(0.72))
                        .position(x: proxy.size.width * 0.50, y: feedbackY(in: proxy.size))
                } else if !feedbackLines.isEmpty {
                    HomeDynamicFeedback(lines: feedbackLines)
                        .frame(maxWidth: min(proxy.size.width - 44, 345))
                        .position(x: proxy.size.width * 0.50, y: feedbackY(in: proxy.size))
                }

                if celebrateMilestone {
                    HomeMilestoneSparkles()
                        .position(x: proxy.size.width * 0.50, y: feedbackY(in: proxy.size) + 34)
                        .allowsHitTesting(false)
                }

                Button(action: onHistory) {
                    HomeEntryItem(
                        imageName: "growth_homeDiary",
                        title: "記録の履歴",
                        size: entrySize(in: proxy.size)
                    )
                }
                .buttonStyle(HomeEntryButtonStyle())
                .position(x: proxy.size.width * 0.27, y: proxy.size.height * 0.37)
                .accessibilityLabel("記録の履歴")

                Button(action: onLetter) {
                    HomeEntryItem(
                        imageName: "growth_homeLetter",
                        title: "AIからの手紙",
                        size: entrySize(in: proxy.size),
                        unreadCount: unreadLetterCount
                    )
                }
                .buttonStyle(HomeEntryButtonStyle())
                .position(x: proxy.size.width * 0.73, y: proxy.size.height * 0.35)
                .accessibilityLabel("AIからの手紙")

                Button(action: onChat) {
                    HomeEntryItem(
                        imageName: "growth_homeLamp",
                        title: "AIと話す",
                        size: entrySize(in: proxy.size),
                        hasConversationGlow: true
                    )
                }
                .buttonStyle(HomeEntryButtonStyle())
                .position(x: proxy.size.width * 0.28, y: proxy.size.height * 0.68)
                .accessibilityLabel("AIと話す")

                Button(action: onSettings) {
                    HomeEntryItem(
                        imageName: "growth_homeChest",
                        title: "自分と設定",
                        size: entrySize(in: proxy.size)
                    )
                }
                .buttonStyle(HomeEntryButtonStyle())
                .position(x: proxy.size.width * 0.72, y: proxy.size.height * 0.70)
                .accessibilityLabel("自分と設定")
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .onAppear {
            guard HomeAchievementFeed.hasRecentLevelUp(in: world) else { return }
            withAnimation(.easeOut(duration: 0.22)) { celebrateMilestone = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                withAnimation(.easeOut(duration: 0.30)) { celebrateMilestone = false }
            }
        }
    }

    private func entrySize(in size: CGSize) -> CGFloat {
        min(156, max(108, size.width * 0.33))
    }

    private func feedbackY(in size: CGSize) -> CGFloat {
        // Keep the sentence below the navigation title instead of under it.
        max(112, min(138, size.height * 0.17))
    }
}

private struct HomeBackground: View {
    var body: some View {
        GeometryReader { proxy in
            BundlePNGImage(name: "growth_homeSeaBg")
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
                .overlay(Color.white.opacity(0.05))
                .ignoresSafeArea()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

private struct HomeDynamicFeedback: View {
    let lines: [String]

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let index = Int(context.date.timeIntervalSinceReferenceDate / 30) % max(lines.count, 1)
            Text(verbatim: lines[index])
                .id(index)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(GrowColors.text.opacity(0.80))
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 17)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.42), in: Capsule())
                .overlay(Capsule().stroke(Color.white.opacity(0.38), lineWidth: 1))
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.55), value: index)
        }
    }
}

private enum HomeAchievementFeed {
    static func lines(world: GrowthWorld, aiFeedback: [String], todayOneGoal: String?) -> [String] {
        let uniqueAIResponses = aiFeedback.reduce(into: [String]()) { unique, line in
            if !unique.contains(line) { unique.append(line) }
        }
        if !uniqueAIResponses.isEmpty {
            return Array(uniqueAIResponses.prefix(6))
        }

        return ["人生に無駄な道はない。あなたが歩んだ一歩一歩は、すべて意味がある。"]
    }

    static func hasRecentLevelUp(in world: GrowthWorld) -> Bool {
        recentLevelUp(in: world) != nil
    }

    private static func recentLevelUp(in world: GrowthWorld) -> (name: String, level: Int)? {
        let cutoff = Date().addingTimeInterval(-60 * 60 * 24)
        for domain in world.orderedDomains {
            let domainEvidence = world.evidence(for: domain.id)
            guard let latest = domainEvidence.first, latest.date >= cutoff else { continue }
            let state = world.energyState(for: domain.id)
            if state.crossedLevel(byAdding: latest.energyValue) {
                return (domain.name, state.level)
            }
        }
        return nil
    }

    private static func displayTitle(for item: GrowthEvidence, world: GrowthWorld) -> String {
        if !item.title.isEmpty { return item.title }
        return world.skill(id: item.skillId)?.name ?? "新しい経験"
    }
}

private struct HomeMilestoneSparkles: View {
    var body: some View {
        HStack(spacing: 26) {
            ForEach(0..<7, id: \.self) { index in
                Image(systemName: index.isMultiple(of: 2) ? "sparkle" : "star.fill")
                    .font(.system(size: index.isMultiple(of: 2) ? 11 : 7, weight: .bold))
                    .foregroundStyle(index.isMultiple(of: 2) ? GrowColors.sand : GrowColors.seaBlue.opacity(0.72))
                    .offset(y: index.isMultiple(of: 2) ? -7 : 5)
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.86)))
    }
}

private struct HomeEntryItem: View {
    let imageName: String
    let title: String
    let size: CGFloat
    var unreadCount: Int = 0
    var hasConversationGlow = false

    var body: some View {
        VStack(spacing: 5) {
            ZStack {
                if hasConversationGlow {
                    Circle()
                        .fill(GrowColors.softBlue.opacity(0.52))
                        .frame(width: size * 0.72, height: size * 0.72)
                        .blur(radius: 14)
                }
                BundlePNGImage(name: imageName)
                    .scaledToFit()
                    .frame(width: size, height: size)
                    .shadow(color: GrowColors.seaBlue.opacity(0.16), radius: 11, y: 7)

                if unreadCount > 0 {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 11, height: 11)
                        .overlay(Circle().stroke(Color.white, lineWidth: 1.6))
                        .frame(width: size, height: size, alignment: .topTrailing)
                        .padding(.top, size * 0.14)
                        .padding(.trailing, size * 0.12)
                }
            }
            .frame(width: size, height: size)

            Text(title)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(GrowColors.text.opacity(0.84))
                .lineLimit(1)
        }
        .frame(width: max(116, size + 8))
    }
}

private struct HomeEntryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

struct HomeChatView: View {
    @EnvironmentObject private var appState: GrowAppState
    @State private var message = ""
    @State private var messages: [HomeChatMessage] = []
    @State private var isReplying = false
    @State private var hasLoadedMessages = false

    private let messagesKey = "grow.homeChat.messages.v1"

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text("AIと話す")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Text("今、考えていることを自由に置いてください。")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 22)
            .padding(.top, 18)
            .padding(.bottom, 12)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 12) {
                        if messages.isEmpty {
                            HomeChatBubble(
                                message: .init(
                                    role: .assistant,
                                    text: "気になっていることや、今日のことをそのまま話してみてください。",
                                    date: .now
                                )
                            )
                            .id("welcome")
                        }

                        ForEach(messages) { chatMessage in
                            HomeChatBubble(message: chatMessage)
                                .id(chatMessage.id)
                        }

                        if isReplying {
                            HStack(spacing: 7) {
                                Image(systemName: "sparkles")
                                    .foregroundStyle(GrowColors.seaBlue)
                                Text("考えています…")
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .foregroundStyle(GrowColors.secondaryText)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Color.white.opacity(0.62), in: Capsule())
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .id("thinking")
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.vertical, 10)
                }
                .onAppear {
                    scrollToLatest(using: proxy)
                }
                .onChange(of: messages.count) {
                    scrollToLatest(using: proxy)
                }
                .onChange(of: isReplying) {
                    scrollToLatest(using: proxy)
                }
            }

            HStack(alignment: .bottom, spacing: 10) {
                TextField("AIに話しかける", text: $message, axis: .vertical)
                    .lineLimit(1...5)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color.white.opacity(0.82), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .submitLabel(.send)
                    .onSubmit(send)

                Button(action: send) {
                    Image(systemName: isReplying ? "sparkles" : "arrow.up")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .background(GrowColors.seaBlue, in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(isReplying || message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(isReplying || message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.48 : 1)
            }
            .padding(.horizontal, 22)
            .padding(.top, 12)
            .padding(.bottom, 18)
        }
        .foregroundStyle(GrowColors.text)
        .background { GrowSeaBackground() }
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: loadMessagesIfNeeded)
    }

    private func send() {
        let question = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isReplying else { return }

        let recentConversation = messages.suffix(8).map { item in
            "\(item.role == .person ? "User" : "Assistant"): \(item.text)"
        }
        messages.append(.init(role: .person, text: question, date: .now))
        message = ""
        persistMessages()
        isReplying = true
        let world = appState.world

        Task {
            let response = await GrowthOrganizer.replyToHomeMessage(
                question,
                world: world,
                conversation: recentConversation,
                outputLanguagePreference: appState.profile.aiOutputLanguage
            )
            guard !Task.isCancelled else { return }
            await MainActor.run {
                messages.append(.init(role: .assistant, text: response, date: .now))
                // Preserve a readable, local conversation without allowing an
                // unbounded transcript to grow forever.
                if messages.count > 80 {
                    messages.removeFirst(messages.count - 80)
                }
                persistMessages()
                isReplying = false
            }
        }
    }

    private func loadMessagesIfNeeded() {
        guard !hasLoadedMessages else { return }
        hasLoadedMessages = true
        guard let data = UserDefaults.standard.data(forKey: messagesKey),
              let decoded = try? JSONDecoder().decode([HomeChatMessage].self, from: data) else {
            return
        }
        messages = decoded
    }

    private func persistMessages() {
        guard let data = try? JSONEncoder().encode(messages) else { return }
        UserDefaults.standard.set(data, forKey: messagesKey)
    }

    private func scrollToLatest(using proxy: ScrollViewProxy) {
        DispatchQueue.main.async {
            let target = isReplying ? "thinking" : (messages.last?.id ?? "welcome")
            withAnimation(.easeOut(duration: 0.22)) {
                proxy.scrollTo(target, anchor: .bottom)
            }
        }
    }
}

private struct HomeChatMessage: Identifiable, Codable, Equatable {
    enum Role: String, Codable {
        case person
        case assistant
    }

    let id: String
    let role: Role
    let text: String
    let date: Date

    init(id: String = UUID().uuidString, role: Role, text: String, date: Date) {
        self.id = id
        self.role = role
        self.text = text
        self.date = date
    }
}

private struct HomeChatBubble: View {
    let message: HomeChatMessage

    private var isPerson: Bool { message.role == .person }

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if isPerson {
                Spacer(minLength: 0)
            } else {
                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(GrowColors.seaBlue)
                    .frame(width: 28, height: 28)
                    .background(Color.white.opacity(0.60), in: Circle())
            }

            Text(verbatim: message.text)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(isPerson ? .white : GrowColors.text.opacity(0.90))
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14)
                .padding(.vertical, 11)
                .background(
                    isPerson ? GrowColors.seaBlue : Color.white.opacity(0.72),
                    in: RoundedRectangle(cornerRadius: 19, style: .continuous)
                )

            if !isPerson {
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, alignment: isPerson ? .trailing : .leading)
        .padding(.leading, isPerson ? 54 : 0)
        .padding(.trailing, isPerson ? 0 : 38)
    }
}

private struct HomeIslandScene: View {
    let size: CGSize
    let recentSpots: [GrowthSpotSnapshot]
    let insight: HomeGrowthInsight?
    let isLoadingInsight: Bool
    @Binding var selectedSpotID: String?
    @Binding var showsLetter: Bool
    let onReflect: () -> Void

    private var selectedSpot: GrowthSpotSnapshot? {
        recentSpots.first { $0.id == selectedSpotID }
    }

    var body: some View {
        ZStack {
            HomeWorldWaterLines(size: size)

            Path { path in
                path.move(to: CGPoint(x: size.width * 0.50, y: size.height * 0.54))
                path.addCurve(
                    to: CGPoint(x: size.width * 0.50, y: size.height * 0.83),
                    control1: CGPoint(x: size.width * 0.34, y: size.height * 0.64),
                    control2: CGPoint(x: size.width * 0.72, y: size.height * 0.70)
                )
            }
            .stroke(
                Color.white.opacity(0.64),
                style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [3, 9])
            )
            .frame(width: size.width, height: size.height)
            .allowsHitTesting(false)

            BundlePNGImage(name: IslandStyle.home.imageName)
                .scaledToFit()
                .frame(width: min(size.width * 0.70, 270), height: 238)
                .position(x: size.width * 0.50, y: size.height * 0.43)
                .shadow(color: GrowColors.primary.opacity(0.18), radius: 18, y: 10)
                .accessibilityHidden(true)

            Text("Home")
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.text.opacity(0.82))
                .position(x: size.width * 0.50, y: size.height * 0.57)

            ForEach(Array(recentSpots.enumerated()), id: \.element.id) { index, spot in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                        showsLetter = false
                        selectedSpotID = selectedSpotID == spot.id ? nil : spot.id
                    }
                } label: {
                    HomeGrowthObject(spot: spot, selected: selectedSpotID == spot.id)
                }
                .buttonStyle(.plain)
                .position(growthPoint(for: index))
                .accessibilityLabel(spot.name)
                .accessibilityHint("最近の記録を表示します")
            }

            if recentSpots.isEmpty {
                GrowthSpotPlant(stage: .seed, size: 42)
                    .opacity(0.56)
                    .position(x: size.width * 0.28, y: size.height * 0.38)
                    .accessibilityHidden(true)
            }

            Button {
                guard !isLoadingInsight else { return }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.84)) {
                    selectedSpotID = nil
                    showsLetter.toggle()
                }
            } label: {
                HomeMailboxObject(isLoading: isLoadingInsight, selected: showsLetter)
            }
            .buttonStyle(.plain)
            .disabled(isLoadingInsight || insight == nil)
            .position(x: size.width * 0.82, y: size.height * 0.56)
            .accessibilityLabel("AIからの手紙")
            .accessibilityHint(showsLetter ? "閉じる" : "触れると開きます")

            Button(action: onReflect) {
                HomeReflectionSign()
            }
            .buttonStyle(.plain)
            .position(x: size.width * 0.50, y: size.height * 0.83)
            .accessibilityLabel("振り返る")
            .accessibilityHint("これまでの変化を開きます")

            if let selectedSpot {
                HomeDiscoveryBubble(
                    symbol: selectedSpot.stage == .blooming ? "camera.macro" : "leaf.fill",
                    title: selectedSpot.name,
                    message: selectedSpot.latestEvidenceText ?? "最近ここに小さな変化がありました。"
                )
                .position(x: size.width * 0.50, y: size.height * 0.68)
                .transition(.scale(scale: 0.96, anchor: .top).combined(with: .opacity))
            }
        }
        .frame(width: size.width, height: size.height)
        .animation(.easeInOut(duration: 0.22), value: selectedSpotID)
        .animation(.easeInOut(duration: 0.22), value: showsLetter)
    }

    private func growthPoint(for index: Int) -> CGPoint {
        let points: [(CGFloat, CGFloat)] = [
            (0.18, 0.35), (0.81, 0.36), (0.21, 0.60)
        ]
        let point = points[index % points.count]
        return CGPoint(x: size.width * point.0, y: size.height * point.1)
    }
}

private struct HomeWorldWaterLines: View {
    let size: CGSize

    var body: some View {
        ZStack {
            Capsule()
                .stroke(Color.white.opacity(0.30), lineWidth: 1)
                .frame(width: size.width * 0.88, height: size.height * 0.30)
            Capsule()
                .stroke(GrowColors.primary.opacity(0.10), lineWidth: 1)
                .frame(width: size.width * 0.72, height: size.height * 0.24)
            ForEach([CGFloat(0.14), CGFloat(0.28), CGFloat(0.74), CGFloat(0.88)], id: \.self) { y in
                Circle()
                    .fill(Color.white.opacity(0.42))
                    .frame(width: 5, height: 5)
                    .position(x: size.width * (y < 0.5 ? 0.18 : 0.82), y: size.height * y)
            }
        }
        .frame(width: size.width, height: size.height)
        .accessibilityHidden(true)
    }
}

private struct HomeGrowthObject: View {
    let spot: GrowthSpotSnapshot
    let selected: Bool

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(selected ? 0.42 : 0.18))
                    .frame(width: 64, height: 64)
                    .overlay(Circle().stroke(Color.white.opacity(selected ? 0.86 : 0.44), lineWidth: 1))
                    .shadow(color: GrowColors.primary.opacity(selected ? 0.28 : 0.10), radius: selected ? 12 : 5)
                GrowthSpotPlant(stage: spot.stage, size: 45, highlighted: selected)
            }
            Text(verbatim: spot.name)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(maxWidth: 92)
        }
        .foregroundStyle(GrowColors.text.opacity(0.84))
        .contentShape(Rectangle())
    }
}

private struct HomeMailboxObject: View {
    let isLoading: Bool
    let selected: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(GrowColors.softBlue.opacity(selected ? 0.76 : 0.34))
                .frame(width: 66, height: 66)
                .blur(radius: selected ? 1 : 5)
            VStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.brown.opacity(0.58))
                    .frame(width: 18, height: 7)
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(GrowColors.seaBlue.opacity(0.88))
                    .frame(width: 42, height: 33)
                    .overlay(
                        Image(systemName: isLoading ? "sparkles" : "envelope.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.94))
                    )
                Capsule()
                    .fill(Color.brown.opacity(0.48))
                    .frame(width: 7, height: 17)
            }
            Image(systemName: "sparkle")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.yellow.opacity(0.92))
                .offset(x: 28, y: -26)
        }
        .frame(width: 74, height: 80)
        .scaleEffect(selected ? 1.08 : 1)
        .opacity(isLoading ? 0.68 : 1)
    }
}

private struct HomeReflectionSign: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            Capsule()
                .fill(Color.brown.opacity(0.48))
                .frame(width: 7, height: 47)
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.orange.opacity(0.54))
                .frame(width: 76, height: 31)
                .overlay(
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 11, weight: .bold))
                        Text("振り返る")
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                    }
                    .foregroundStyle(Color.white.opacity(0.94))
                )
                .offset(y: -23)
        }
        .frame(width: 92, height: 65)
    }
}

private struct HomeDiscoveryBubble: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(GrowColors.primary)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: title)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                Text(verbatim: message)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.secondaryText)
                    .lineLimit(3)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(width: 310, alignment: .leading)
        .background(Color.white.opacity(0.50), in: Capsule(style: .continuous))
        .overlay(Capsule(style: .continuous).stroke(Color.white.opacity(0.72), lineWidth: 1))
    }
}

struct IslandEditor: View {
    @EnvironmentObject private var appState: GrowAppState
    @Environment(\.dismiss) private var dismiss
    var domain: GrowthDomain?
    @State private var name = ""
    @State private var style: IslandStyle = .generic
    @State private var choseStyle = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    TextField(L10n.string("phase1.island.name"), text: $name)
                        .font(.title3)
                        .padding(14)
                        .background(.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 8))
                        .onChange(of: name) { _, value in
                            if !choseStyle { style = .suggested(for: value) }
                        }
                    BundlePNGImage(name: style.imageName)
                        .scaledToFit().frame(height: 150)
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                    Text(L10n.key("phase1.island.appearance")).font(.headline)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 130))], spacing: 12) {
                        ForEach(IslandStyle.allCases) { candidate in
                            Button {
                                style = candidate
                                choseStyle = true
                            } label: {
                                Label(L10n.string(candidate.titleKey), systemImage: candidate.icon)
                                    .font(.subheadline)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(style == candidate ? GrowColors.primary.opacity(0.22) : .white.opacity(0.7), in: RoundedRectangle(cornerRadius: 8))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(style == candidate ? .isSelected : [])
                        }
                    }
                    if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
                    GrowButton(titleKey: "phase1.save", icon: "checkmark") {
                        do {
                            try appState.saveDomain(id: domain?.id, name: name, style: style)
                            dismiss()
                        } catch { errorMessage = growthErrorMessage(error) }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(22)
            }
            .background { GrowSeaBackground() }
            .navigationTitle(L10n.string(domain == nil ? "phase1.island.add" : "phase1.island.edit"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.string("phase1.cancel")) { dismiss() }
                }
            }
            .onAppear {
                if let domain {
                    choseStyle = true
                    name = domain.name
                    style = domain.islandStyle
                } else {
                    style = appState.profile.defaultIslandStyle
                }
            }
        }
    }
}

#Preview("Growth World") {
    GrowPreviewHost { path in
        WorldView(path: path)
    }
}

#Preview("Home room") {
    GrowPreviewHost { path in
        HomeIslandDetailView(path: path)
    }
}

#Preview("Daily Prompt") {
    CanvasDailyPromptPreview()
}

#Preview("AI conversation") {
    GrowPreviewHost { _ in
        HomeChatView()
    }
}

#Preview("Island editor") {
    GrowPreviewHost { _ in
        IslandEditor(domain: GrowthWorld.canvas.orderedDomains[0])
    }
}

private struct CanvasDailyPromptPreview: View {
    @State private var isPresented = true

    var body: some View {
        ZStack {
            GrowSeaBackground()
            DailyPromptModal(
                isPresented: $isPresented,
                preferredDomainID: GrowthWorld.canvas.orderedDomains[1].id,
                marksDailyPromptSeen: false
            )
            .padding(24)
        }
        .environmentObject(
            GrowAppState(previewWorld: .canvas, previewProfile: .canvas)
        )
        .environment(\.locale, GrowLocale.presentation)
    }
}

func growthErrorMessage(_ error: Error) -> String {
    L10n.string((error as? WorldError)?.messageKey ?? "phase1.error.save")
}
