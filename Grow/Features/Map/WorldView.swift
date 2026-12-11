import PhotosUI
import ImageIO
import SwiftUI
import UIKit

struct WorldView: View {
    @Binding var path: [GrowRoute]
    @Environment(\.growTheme) private var theme

    var body: some View {
        WorldScene(path: $path, visualStyle: theme.style)
    }
}

struct WorldScene: View {
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var path: [GrowRoute]
    var visualStyle: WorldVisualStyle = .island
    @State private var showsFirstPrompt = false
    @State private var showsOrganizeReview = false
    @State private var pendingEnergyDomainID: String?
    @State private var pendingEnergyStartProgress = 0.0
    @State private var replayEnergyDomainID: String?
    @State private var replayEnergyStartProgress = 0.0
    @State private var energyReplayRevision = 0
    @State private var levelUpRevision = 0
    @State private var levelUpPreviousLevels: [String: Int] = [:]
    @State private var showsMimoChat = false
    @State private var portalEntering = false
    @State private var portalTask: Task<Void, Never>?
    @State private var mimoOrbState: MimoOrbState = .idle
    @State private var worldVisible = false
    @StateObject private var greetingProvider = MimoGreetingProvider()
    @State private var foregroundVisitRegistered = false
    @State private var selectedPortalGreeting: String?
    @State private var composerText = ""
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var photoData: [Data] = []
    @State private var photoLoadTask: Task<Void, Never>?
    @State private var isLoadingPhotos = false
    @State private var photoError: String?
    @State private var isVoiceCaptureActive = false
    @State private var keyboardVisible = false
    @StateObject private var speechController = AddGrowthSpeechController()
    @FocusState private var isComposerFocused: Bool

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                if visualStyle == .island { GrowSeaBackground() } else { ConstellationBackground() }
                VStack(spacing: 0) {
                    HStack(alignment: .center, spacing: 4) {
                        worldHomeButton
                        worldTopFeedback
                        worldInbox
                    }
                    .padding(.leading, 20)
                    .padding(.trailing, 18)
                    .padding(.top, appState.isDemoMode ? 20 : 8)
                    .padding(.bottom, 6)
                    .background { keyboardDismissArea }
                    .opacity(portalEntering ? 0 : 1)
                    .allowsHitTesting(!portalEntering)

                    GeometryReader { map in
                        Group {
                            if visualStyle == .island {
                                worldCanvas(in: map.size)
                            } else {
                                ConstellationWorldView(world: appState.world, greeting: greetingProvider.text,
                                    active: greetingActive, entering: portalEntering,
                                    onMimo: openMimoPortal, onIsland: { id in
                                        isComposerFocused = false
                                        path.append(.island(id))
                                    })
                            }
                        }
                            .background { keyboardDismissArea }
                            .onAppear { updateGreetingWidth(map.size) }
                            .onChange(of: map.size) { _, size in updateGreetingWidth(size) }
                            .onChange(of: appState.world.domains.count) { _, _ in updateGreetingWidth(map.size) }
                            .onChange(of: visualStyle) { _, _ in updateGreetingWidth(map.size) }
                    }

                    worldBottomControls
                        .padding(.horizontal, 18)
                        .padding(.top, 5)
                        .padding(.bottom, 6)
                        .background {
                            Color.clear.contentShape(Rectangle()).onTapGesture { isComposerFocused = false }
                        }
                        .opacity(portalEntering ? 0 : 1)
                        .allowsHitTesting(!portalEntering)
                }
                .allowsHitTesting(!showsFirstPrompt && !showsOrganizeReview)

                if showsFirstPrompt || showsOrganizeReview {
                    Color.black.opacity(0.12)
                        .ignoresSafeArea()
                        .contentShape(Rectangle())
                        .onTapGesture {
                            if showsFirstPrompt {
                                appState.markFirstOpenPromptSeen()
                                showsFirstPrompt = false
                            } else if keyboardVisible {
                                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                            } else { showsOrganizeReview = false }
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
                        ScrollView {
                            DailyPromptModal(
                                isPresented: $showsOrganizeReview,
                                marksDailyPromptSeen: false,
                                entryMode: .prepared,
                                initialText: composerText,
                                initialPhotoData: photoData,
                                onInputUpdated: { composerText = $0 },
                                onRecordSaved: { domainID, startProgress in
                                    pendingEnergyDomainID = domainID
                                    pendingEnergyStartProgress = startProgress
                                    composerText = ""
                                    selectedPhotos = []
                                    photoData = []
                                }
                            )
                            .padding(.horizontal, 24)
                            .padding(.vertical, 16)
                            .frame(maxWidth: .infinity)
                        }
                        .scrollDismissesKeyboard(.interactively)
                        .background {
                            Color.clear.contentShape(Rectangle()).onTapGesture {
                                if keyboardVisible {
                                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                                } else { showsOrganizeReview = false }
                            }
                        }
                        .transition(.scale(scale: 0.96).combined(with: .opacity))
                    }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keyboardVisible = true }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in keyboardVisible = false }
            .animation(.easeInOut(duration: 0.2), value: showsFirstPrompt)
            .animation(.easeInOut(duration: 0.2), value: showsOrganizeReview)
        }
        .foregroundStyle(theme.text)
        .toolbar(.hidden, for: .navigationBar)
        .fullScreenCover(isPresented: $showsMimoChat) {
            ReflectionChatView(initialGreeting: selectedPortalGreeting, onOrbStateChange: { mimoOrbState = $0 })
                .environmentObject(appState)
        }
        .onChange(of: showsMimoChat) { _, showing in
            if !showing { portalEntering = false; mimoOrbState = .idle; playPendingLevelUps() }
        }
        .onAppear {
            worldVisible = true
            playPendingLevelUps()
            if scenePhase == .active { registerForegroundVisitIfNeeded() }
            presentOpenPromptIfNeeded()
            Task { await appState.ensureTodayLetters() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1" {
                    greetingProvider.noteBackground(scenario: appState.demoScenario)
                }
                foregroundVisitRegistered = false
            }
            guard phase == .active else { return }
            playPendingLevelUps()
            registerForegroundVisitIfNeeded()
            presentOpenPromptIfNeeded()
            Task { await appState.ensureTodayLetters() }
        }
        .onChange(of: appState.world) { _, world in greetingProvider.refreshIfNeeded(world: world) }
        .onChange(of: appState.pendingWorldLevelUps) { _, _ in playPendingLevelUps() }
        .onChange(of: path) { _, _ in playPendingLevelUps() }
        .onChange(of: showsFirstPrompt) { _, showing in if !showing { playPendingLevelUps() } }
        .task(id: greetingActive) {
            guard greetingActive else { return }
            greetingProvider.refreshIfNeeded(world: appState.world)
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(10)) } catch { return }
                guard !Task.isCancelled, greetingActive else { return }
                greetingProvider.rotate(world: appState.world)
            }
        }
        .onChange(of: showsOrganizeReview) { _, isPresented in
            if !isPresented { playPendingLevelUps() }
            guard !isPresented, let domainID = pendingEnergyDomainID else { return }
            replayEnergyDomainID = domainID
            replayEnergyStartProgress = pendingEnergyStartProgress
            energyReplayRevision += 1
            pendingEnergyDomainID = nil
        }
        .onChange(of: speechController.isTranscribing) { _, transcribing in
            guard !transcribing, isVoiceCaptureActive else { return }
            isVoiceCaptureActive = false
            let spoken = speechController.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !spoken.isEmpty else { return }
            let existing = composerText.trimmingCharacters(in: .whitespacesAndNewlines)
            composerText = existing.isEmpty ? spoken : existing + " " + spoken
        }
        .onChange(of: selectedPhotos) { _, items in
            photoLoadTask?.cancel()
            isLoadingPhotos = !items.isEmpty
            photoError = nil
            photoLoadTask = Task {
                var loaded: [Data] = []
                for item in items {
                    if let data = try? await item.loadTransferable(type: Data.self) { loaded.append(data) }
                    guard !Task.isCancelled else { return }
                }
                guard !Task.isCancelled else { return }
                photoData = loaded
                photoError = loaded.count < items.count ? "読み込めなかった写真があります。" : nil
                isLoadingPhotos = false
            }
        }
        .onDisappear {
            worldVisible = false
            portalTask?.cancel()
            portalTask = nil
            if !showsMimoChat { portalEntering = false }
            speechController.cancelRecording()
        }

    }

    private func playPendingLevelUps() {
        guard worldVisible, scenePhase == .active, path.isEmpty, !showsMimoChat,
              !showsOrganizeReview, !showsFirstPrompt, !appState.pendingWorldLevelUps.isEmpty else { return }
        levelUpPreviousLevels = appState.consumeWorldLevelUps()
        levelUpRevision += 1
        let revision = levelUpRevision
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            if revision == levelUpRevision { levelUpPreviousLevels = [:] }
        }
    }

    private var greetingActive: Bool {
        worldVisible && scenePhase == .active && path.isEmpty && !showsMimoChat &&
        !showsFirstPrompt && !showsOrganizeReview && !portalEntering
    }

    private func registerForegroundVisitIfNeeded() {
        guard !foregroundVisitRegistered else { return }
        foregroundVisitRegistered = true
        if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" {
            greetingProvider.refreshIfNeeded(world: appState.world)
            return
        }
        greetingProvider.beginVisit(world: appState.world, scenario: appState.demoScenario)
    }

    private func updateGreetingWidth(_ viewport: CGSize) {
        if visualStyle == .constellation {
            greetingProvider.setBubbleWidth(112, fontSize: 11, world: appState.world)
            return
        }
        let portalWidth = WorldMapLayout.mimoWidth(for: viewport.width, count: appState.world.domains.count)
        let bubbleWidth = WorldMimoPortal.bubbleWidth(viewport: viewport, portalWidth: portalWidth)
        let labelWidth = WorldMapLayout.labelWidth(for: viewport.width, count: appState.world.domains.count)
        greetingProvider.setBubbleWidth(max(0, bubbleWidth - 16), fontSize: WorldMapLayout.islandLabelFontSize(labelWidth), world: appState.world)
    }

    private func openMimoPortal() {
        guard !portalEntering, !showsMimoChat else { return }
        selectedPortalGreeting = greetingProvider.text
        isComposerFocused = false
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.easeInOut(duration: reduceMotion ? 0.15 : 0.6)) { portalEntering = true }
        portalTask?.cancel()
        portalTask = Task { @MainActor in
            do { try await Task.sleep(for: .milliseconds(reduceMotion ? 150 : 600)) }
            catch { return }
            guard !Task.isCancelled, scenePhase == .active, path.isEmpty else { portalEntering = false; return }
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            withTransaction(transaction) { showsMimoChat = true }
        }
    }

    private func presentOpenPromptIfNeeded() {
        guard !showsFirstPrompt && !showsOrganizeReview else { return }
        // Let the world appear first: the reminder belongs to the world, not
        // to a launch screen.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            guard !showsFirstPrompt && !showsOrganizeReview else { return }
            if appState.shouldShowFirstOpenPrompt {
                showsFirstPrompt = true
            }
        }
    }

    private var worldBottomControls: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let status = speechController.displayError ?? photoError, !status.isEmpty {
                Text(verbatim: status).font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(visualStyle == .island ? theme.text : Color.white.opacity(0.92))
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !photoData.isEmpty || isLoadingPhotos {
                HStack(spacing: 8) {
                    Image(systemName: "photo")
                    Text(isLoadingPhotos ? "写真を読み込み中…" : "写真 \(photoData.count)枚")
                    if !isLoadingPhotos {
                        Button("削除") { selectedPhotos = []; photoData = [] }
                            .fontWeight(.bold)
                    }
                }
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(theme.text)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(theme.adaptiveWhite.opacity(0.76), in: Capsule())
            }

            HStack(alignment: .bottom, spacing: 4) {
                Button {
                    isComposerFocused = false
                    if speechController.isRecording {
                        speechController.stopRecording()
                    } else {
                        isVoiceCaptureActive = true
                        speechController.toggleRecording()
                    }
                } label: {
                    Image(systemName: speechController.isRecording ? "stop.fill" : "mic.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(speechController.isRecording ? .red : (visualStyle == .constellation ? Color.white.opacity(0.86) : theme.seaBlue))
                        .frame(width: 40, height: 44)
                }
                .disabled(speechController.isPreparing || speechController.isTranscribing)
                .accessibilityLabel(speechController.isRecording ? "録音を止める" : "声で記録する")
                .padding(.leading, 5)
                TextField("", text: $composerText, prompt: Text("今日、何かできたことは？").foregroundColor(visualStyle == .constellation ? Color.white.opacity(0.65) : theme.text.opacity(0.68)), axis: .vertical)
                    .focused($isComposerFocused)
                    .lineLimit(1...6)
                    .foregroundStyle(visualStyle == .constellation ? Color.white : theme.text)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .padding(.leading, 2).padding(.vertical, 12)
                    .accessibilityLabel("記録の内容")
                PhotosPicker(selection: $selectedPhotos, maxSelectionCount: 8, matching: .images) {
                    Image(systemName: "photo")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(visualStyle == .constellation ? Color.white.opacity(0.86) : theme.seaBlue)
                        .frame(width: 38, height: 44)
                }
                .disabled(speechController.isRecording || speechController.isTranscribing)
                .simultaneousGesture(TapGesture().onEnded { isComposerFocused = false })
                .accessibilityLabel("写真を追加")

                Button {
                    isComposerFocused = false
                    showsOrganizeReview = true
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(visualStyle == .constellation ? Color.white.opacity(canOrganize ? 0.24 : 0.09) : (canOrganize ? theme.seaBlue : theme.seaBlue.opacity(0.38)), in: Circle())
                }
                .disabled(!canOrganize)
                .accessibilityLabel("AIに整理")
                .padding(.trailing, 5).padding(.bottom, 2)
            }
            .opacity(speechController.isRecording || speechController.isPreparing || speechController.isTranscribing ? 0 : 1)
            .allowsHitTesting(!speechController.isRecording && !speechController.isPreparing && !speechController.isTranscribing)
            .overlay {
                if speechController.isRecording || speechController.isPreparing || speechController.isTranscribing {
                    VoiceRecordingContent(controller: speechController, darkBackground: visualStyle == .constellation) { speechController.stopRecording() }
                }
            }
            .background(visualStyle == .constellation ? Color(red: 0.09, green: 0.14, blue: 0.24) : Color.white.opacity(0.94), in: RoundedRectangle(cornerRadius: 24))
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(visualStyle == .constellation ? Color.white.opacity(0.28) : Color.white, lineWidth: 1))
            .shadow(color: theme.seaBlue.opacity(0.16), radius: 10, y: 4)
        }
    }

    private var canOrganize: Bool {
        (!composerText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !photoData.isEmpty) &&
        !speechController.isRecording && !speechController.isPreparing && !speechController.isTranscribing && !isLoadingPhotos
    }

    @ViewBuilder private var keyboardDismissArea: some View {
        if isComposerFocused {
            Color.clear.contentShape(Rectangle()).onTapGesture { isComposerFocused = false }
        }
    }

    private var worldHomeButton: some View {
        Button {
            isComposerFocused = false
            path.append(.home)
        } label: {
            Image(systemName: "house.fill")
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(visualStyle == .island ? theme.seaBlue : Color.white.opacity(0.9))
                .frame(width: 48, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Home")
    }

    private var worldTopFeedback: some View {
        WorldDynamicFeedback(world: appState.world, darkBackground: visualStyle == .constellation)
            .frame(maxWidth: .infinity)
            .allowsHitTesting(false)
    }

    private var worldInbox: some View {
        let unreadCount = appState.unreadLetterCount
        return Button {
            isComposerFocused = false
            path.append(.aiLetters())
        } label: {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "envelope.fill")
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(visualStyle == .island ? theme.seaBlue : Color.white.opacity(0.9))
                    .frame(width: 48, height: 44)
                if unreadCount > 0 {
                    Circle().fill(Color.red)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                        .offset(x: -3, y: 4)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("AIからの手紙")
        .accessibilityHint(unreadCount > 0 ? "新しい手紙が\(unreadCount)通あります" : "世界とすべての島に届いた手紙を開きます")
        .animation(.spring(response: 0.32, dampingFraction: 0.82), value: unreadCount)
    }

    private func worldCanvas(in viewport: CGSize) -> some View {
        let domains = appState.world.orderedDomains
        let mimoWidth = WorldMapLayout.mimoWidth(for: viewport.width, count: domains.count)
        let maxLevel = domains.map { appState.world.energyState(for: $0.id).level }.max() ?? 1
        let islandWidth = WorldMapLayout.islandWidth(for: viewport, count: domains.count, maxLevel: maxLevel)
        let maximumIslandWidth = islandWidth * WorldMapLayout.levelScale(maxLevel) * 1.04
        // Keep space for the level ring and a two-line name at each pole.
        // Captions use their own size; changing a level only changes art.
        let labelWidth = WorldMapLayout.labelWidth(for: viewport.width, count: domains.count)
        let labelFont = UIFont.systemFont(ofSize: WorldMapLayout.islandLabelFontSize(labelWidth), weight: .bold)
        let nameHeights = domains.map { domain in
            let islandLevel = appState.world.energyState(for: domain.id).level
            let nodeWidth = max(labelWidth, islandWidth * WorldMapLayout.levelScale(islandLevel) * 1.04)
            return ceil((domain.name as NSString).boundingRect(
                with: CGSize(width: nodeWidth, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: [.font: labelFont], context: nil
            ).height)
        }
        let referenceWidth = WorldMapLayout.islandWidth(for: viewport, count: domains.count, maxLevel: 7) * WorldMapLayout.levelScale(7) * 1.04
        // Measure names against a fixed maximum-level width, independent of
        // current levels, so growth never moves the six image anchors.
        let referenceCaptionHeight = WorldMapLayout.captionBaseHeight + (domains.map { domain in
            ceil((domain.name as NSString).boundingRect(
                with: CGSize(width: max(labelWidth, referenceWidth), height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: [.font: labelFont], context: nil
            ).height)
        }.max() ?? 0)
        let poleHeight = domains.isEmpty ? 0 : maximumIslandWidth + WorldMapLayout.captionBaseHeight + (nameHeights.max() ?? 0) + 6
        let canvas = CGSize(width: viewport.width, height: viewport.height)
        let center = CGPoint(x: canvas.width / 2, y: canvas.height * 0.52)
        let points = WorldMapLayout.peripheralPoints(count: domains.count, in: canvas, nodeWidth: max(labelWidth, maximumIslandWidth), nodeHeight: poleHeight, referenceImageWidth: referenceWidth, referenceCaptionHeight: referenceCaptionHeight)
        let highlightedDomainID = appState.lastEvidenceID
            .flatMap { id in appState.world.evidence.first(where: { $0.id == id }) }
            .flatMap { item in appState.world.skill(id: item.skillId)?.domainId }

        return ZStack {
            WorldTideRoutes(canvasSize: canvas).opacity(portalEntering ? 0 : 1)
            WorldSeaDetails(canvasSize: canvas).opacity(portalEntering ? 0 : 1)

            WorldMimoPortal(width: mimoWidth, viewport: viewport, fontSize: WorldMapLayout.islandLabelFontSize(labelWidth), greeting: greetingProvider.text, state: mimoOrbState,
                            active: worldVisible && scenePhase == .active && path.isEmpty && !showsMimoChat && !showsFirstPrompt && !showsOrganizeReview,
                            entering: portalEntering, action: openMimoPortal)
            // Preserve the orb centre when increasing the gap below it.
            .offset(y: viewport.height < 480 ? 0 : 1.5)
            .position(center)

            ForEach(Array(domains.enumerated()), id: \.element.id) { index, domain in
                WorldDomainIslandNode(
                    domain: domain,
                    width: islandWidth,
                    labelWidth: labelWidth,
                    imageArea: islandWidth * WorldMapLayout.levelScale(appState.world.energyState(for: domain.id).level) * 1.04,
                    spots: appState.world.growthSpots(for: domain.id),
                    energy: appState.world.energyState(for: domain.id),
                    highlighted: highlightedDomainID == domain.id,
                    energyCelebrationToken: replayEnergyDomainID == domain.id ? energyReplayRevision : nil,
                    energyAnimationStartProgress: replayEnergyDomainID == domain.id ? replayEnergyStartProgress : nil,
                    levelUpToken: levelUpPreviousLevels[domain.id] == nil ? nil : levelUpRevision,
                    previousLevel: levelUpPreviousLevels[domain.id]
                ) {
                    isComposerFocused = false
                    path.append(.island(domain.id))
                }
                .position(x: points[index].x, y: points[index].y + (domains.count == 6 ? (WorldMapLayout.captionBaseHeight + nameHeights[index]) / 2 : 0))
                .opacity(portalEntering ? 0 : 1)
                .allowsHitTesting(!portalEntering)
            }


        }
        .frame(width: canvas.width, height: canvas.height)
        .frame(width: viewport.width, height: viewport.height)
        .animation(.spring(response: 0.45, dampingFraction: 0.82), value: domains.count)
    }
}

/// A single, fixed-size mailbox affordance. The optional bubble lives inside
/// the same 52pt vertical coordinate space as the envelope, so both World and
/// Island views keep their visual centres aligned without per-screen offsets.
struct AILetterInboxControl: View {
    @Environment(\.growTheme) private var theme
    let unreadCount: Int
    let bubbleText: String

    var body: some View {
        HStack(alignment: .center, spacing: 4) {
            if unreadCount > 0 {
                Text(verbatim: bubbleText)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.text.opacity(0.82))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 8)
                    .background(theme.adaptiveWhite.opacity(0.58), in: Capsule())
                    .frame(height: 52, alignment: .center)
                    .transition(.opacity.combined(with: .scale(scale: 0.94, anchor: .trailing)))
            }

            ZStack(alignment: .topTrailing) {
                Image(systemName: "envelope.fill")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundStyle(theme.seaBlue)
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
    static let captionBaseHeight: CGFloat = 22
    static func islandLabelFontSize(_ width: CGFloat) -> CGFloat { max(12, min(15, width * 0.13)) }
    static func mimoWidth(for width: CGFloat, count: Int) -> CGFloat {
        let base = min(184, max(132, width * 0.43))
        return count >= 8 ? base * 0.90 : base
    }

    static func labelWidth(for width: CGFloat, count: Int) -> CGFloat {
        let base = min(124, max(80, width * 0.275))
        switch count {
        case 8...: return base * 0.76
        case 6...7: return base * 0.86
        case 4...5: return base * 0.94
        default: return base
        }
    }

    static func islandWidth(for viewport: CGSize, count: Int, maxLevel: Int) -> CGFloat {
        let desired = viewport.width * 0.20
        let multiplier = levelScale(maxLevel) * 1.04
        // Six islands occupy three columns at their widest point. Keep the
        // art inside those columns; only reduce it further for short screens.
        let horizontalLimit = count >= 6 ? max(0, (viewport.width - 12) / 3) : viewport.width * 0.44
        let verticalLimit = max(0, (viewport.height - 90) / 3)
        return min(desired, min(horizontalLimit, verticalLimit) / multiplier)
    }

    static func levelScale(_ level: Int) -> CGFloat {
        let scales: [CGFloat] = [1.0, 1.08, 1.16, 1.27, 1.4, 1.52, 1.65]
        return scales[min(max(level, 1), 7) - 1]
    }

    static func peripheralPoints(count: Int, in canvas: CGSize, nodeWidth: CGFloat, nodeHeight: CGFloat, referenceImageWidth: CGFloat, referenceCaptionHeight: CGFloat) -> [CGPoint] {
        guard count > 0 else { return [] }
        if count == 6 {
            let centerX = canvas.width / 2
            let centerY = canvas.height * 0.52
            let sideX = canvas.width * 0.168
            let top = min(centerY, referenceImageWidth / 2 + 4)
            let bottom = max(centerY, canvas.height - referenceImageWidth / 2 - referenceCaptionHeight - 4)
            let upper = centerY - (centerY - top) * 0.52
            let lower = centerY + (bottom - centerY) * 0.52
            return [CGPoint(x: centerX, y: top), CGPoint(x: canvas.width - sideX, y: upper),
                    CGPoint(x: canvas.width - sideX, y: lower), CGPoint(x: centerX, y: bottom),
                    CGPoint(x: sideX, y: lower), CGPoint(x: sideX, y: upper)]
        }
        let half = nodeWidth / 2
        let horizontalRadius = max(82, canvas.width / 2 - half - 16)
        let verticalRadius = max(0, canvas.height / 2 - half - 48)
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
                y: min(max(raw.y, nodeHeight / 2 + 4), canvas.height - nodeHeight / 2 - 4)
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

enum MimoOrbState: Equatable {
    case idle, listening, thinking, responding
}

/// Plays the bundled transparent GIF. Replacing the file updates the portal.
struct MimoOrbView: View {
    let state: MimoOrbState
    var isActive = true
    var isEntering = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        MimoGIFPlayer(isPlaying: isActive && !reduceMotion)
            .aspectRatio(1, contentMode: .fit)
            .scaleEffect(isEntering && !reduceMotion ? 1.25 : 1)
            .accessibilityHidden(true)
    }
}

private struct MimoGIFPlayer: UIViewRepresentable {
    let isPlaying: Bool

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView()
        view.backgroundColor = .clear
        view.isOpaque = false
        view.contentMode = .scaleAspectFit
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        context.coordinator.configure(view)
        return view
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIImageView, context: Context) -> CGSize? {
        guard let width = proposal.width, let height = proposal.height else { return nil }
        return CGSize(width: width, height: height)
    }

    func updateUIView(_ view: UIImageView, context: Context) {
        context.coordinator.setPlaying(isPlaying)
    }

    static func dismantleUIView(_ view: UIImageView, coordinator: Coordinator) {
        coordinator.setPlaying(false)
    }

    final class Coordinator: NSObject {
        private struct Frame {
            let image: UIImage
            let duration: TimeInterval
        }

        private weak var imageView: UIImageView?
        private var frames: [Frame] = []
        private var frameIndex = 0
        private var elapsed: TimeInterval = 0
        private var previousTimestamp: CFTimeInterval?
        private var displayLink: CADisplayLink?

        func configure(_ view: UIImageView) {
            imageView = view
            guard let url = Bundle.main.url(forResource: "mimo_orb", withExtension: "gif"),
                  let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return }
            for index in 0..<CGImageSourceGetCount(source) {
                guard let image = CGImageSourceCreateImageAtIndex(source, index, nil) else { continue }
                let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
                let gif = properties?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
                let delay = (gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double)
                    ?? (gif?[kCGImagePropertyGIFDelayTime] as? Double) ?? 0.1
                frames.append(Frame(image: UIImage(cgImage: image), duration: max(0.02, delay)))
            }
            view.image = frames.first?.image
        }

        func setPlaying(_ playing: Bool) {
            guard playing, frames.count > 1 else {
                displayLink?.invalidate()
                displayLink = nil
                previousTimestamp = nil
                return
            }
            guard displayLink == nil else { return }
            let link = CADisplayLink(target: self, selector: #selector(advance(_:)))
            link.add(to: .main, forMode: .common)
            displayLink = link
        }

        @objc private func advance(_ link: CADisplayLink) {
            defer { previousTimestamp = link.timestamp }
            guard let previousTimestamp, !frames.isEmpty else { return }
            elapsed += min(link.timestamp - previousTimestamp, 0.5)
            while elapsed >= frames[frameIndex].duration {
                elapsed -= frames[frameIndex].duration
                frameIndex = (frameIndex + 1) % frames.count
            }
            imageView?.image = frames[frameIndex].image
        }
    }
}

private struct WorldMimoPortal: View {
    @Environment(\.growTheme) private var theme
    let width: CGFloat
    let viewport: CGSize
    let fontSize: CGFloat
    let greeting: String
    let state: MimoOrbState
    let active: Bool
    let entering: Bool
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var compact: Bool { viewport.height < 480 }
    private var bubbleWidth: CGFloat { Self.bubbleWidth(viewport: viewport, portalWidth: width) }

    static func bubbleWidth(viewport: CGSize, portalWidth: CGFloat) -> CGFloat {
        let previousWidth = min(portalWidth * (viewport.height < 480 ? 0.68 : 0.80), 140) + 16
        return min(viewport.width * 0.48, previousWidth * 1.32)
    }

    private var displayGreeting: String {
        let descriptor = UIFont.systemFont(ofSize: fontSize, weight: .bold).fontDescriptor.withDesign(.rounded)
        let font = descriptor.map { UIFont(descriptor: $0, size: fontSize) } ?? .systemFont(ofSize: fontSize, weight: .bold)
        let singleLineWidth = (greeting as NSString).size(withAttributes: [.font: font]).width
        return singleLineWidth <= bubbleWidth - 16 ? greeting : MimoGreetingData.displayText(for: greeting)
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: compact ? 3 : 6) {
                MimoOrbView(state: state, isActive: active, isEntering: entering)
                    .frame(width: width * (compact ? 0.80 : 0.88), height: width * (compact ? 0.80 : 0.88))
                    .overlay {
                        ZStack {
                            Text(verbatim: displayGreeting)
                                .id(greeting)
                                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .allowsTightening(true)
                                .fixedSize(horizontal: false, vertical: true)
                                .transition(reduceMotion ? .identity : .opacity)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .frame(width: bubbleWidth)
                        .background(theme.adaptiveWhite.opacity(0.72), in: RoundedRectangle(cornerRadius: 16))
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: greeting)
                        .allowsHitTesting(false)
                    }
                    .padding(.bottom, 4)
                MimoInvitationWave(active: active && !entering)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(theme.text)
            .frame(width: max(width, max(190, bubbleWidth)))
            .contentShape(Rectangle())
        }
        .buttonStyle(WorldIslandButtonStyle())
        .disabled(entering)
        .accessibilityLabel("Mimoと話す")
        .accessibilityHint("Mimoとの対話を始めます")
    }
}

private struct MimoInvitationWave: View {
    @Environment(\.growTheme) private var theme
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let characters = Array("Mimoと話す")
    private func letter(_ index: Int) -> some View {
        return Text(String(characters[index]))
            .foregroundStyle(LinearGradient(stops: [
                .init(color: Color(red: 0.12, green: 0.34, blue: 0.47), location: 0),
                .init(color: theme.text, location: 0.55),
                .init(color: Color(red: 0.05, green: 0.22, blue: 0.34), location: 1)
            ], startPoint: .top, endPoint: .bottom))
            .shadow(color: Color.black.opacity(0.12), radius: 0.5, y: 0.5)
    }

    var body: some View {
        Group {
            if active && !reduceMotion {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    let phase = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 4)
                    HStack(spacing: 0) {
                        ForEach(characters.indices, id: \.self) { index in
                            let local = phase - Double(index) * 0.075
                            let offset = (0...0.5).contains(local) ? -3.5 * sin(.pi * local / 0.5) : 0
                            letter(index).offset(y: offset)
                        }
                    }
                }
            } else {
                HStack(spacing: 0) {
                    ForEach(characters.indices, id: \.self) { index in letter(index) }
                }
            }
        }
        .fixedSize()
        .accessibilityHidden(true)
    }
}

private struct WorldDomainIslandNode: View {
    @Environment(\.growTheme) private var theme
    let domain: GrowthDomain
    let width: CGFloat
    let labelWidth: CGFloat
    let imageArea: CGFloat
    let spots: [GrowthSpotSnapshot]
    let energy: IslandEnergyState
    let highlighted: Bool
    let energyCelebrationToken: Int?
    let energyAnimationStartProgress: Double?
    let levelUpToken: Int?
    let previousLevel: Int?
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showPrevious = false
    @State private var levelUpScale: CGFloat = 1
    @State private var halo = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                ZStack(alignment: .bottom) {
                    if let previousLevel, showPrevious {
                        VisibleIslandImage(level: previousLevel)
                            .scaledToFit()
                            .frame(width: width * WorldMapLayout.levelScale(previousLevel), height: width * WorldMapLayout.levelScale(previousLevel), alignment: .bottom)
                            .transition(.opacity)
                    }
                    VisibleIslandImage(level: energy.level)
                        .scaledToFit()
                        .frame(width: width * WorldMapLayout.levelScale(energy.level), height: width * WorldMapLayout.levelScale(energy.level), alignment: .bottom)
                        .opacity(showPrevious ? 0 : 1)
                }
                .frame(width: imageArea, height: imageArea, alignment: .bottom)
                .scaleEffect(levelUpScale, anchor: .bottom)
                .shadow(color: theme.seaBlue.opacity(0.11), radius: 10, y: 5)
                .shadow(color: halo ? theme.primary.opacity(0.48) : .clear, radius: halo ? 16 : 0)
                HStack(spacing: 5) {
                    GrowthEnergyRing(
                        state: energy,
                        compact: true,
                        energyCelebrationToken: energyCelebrationToken,
                        startingProgress: energyAnimationStartProgress
                    )
                    Text("Lv. \(energy.level)")
                        .font(.system(size: max(10, min(12, labelWidth * 0.10)), weight: .bold, design: .rounded))
                        .foregroundStyle(theme.text.opacity(0.68))
                }
                Text(verbatim: domain.name)
                    .padding(.top, 2)
                    .font(.system(size: WorldMapLayout.islandLabelFontSize(labelWidth), weight: .bold, design: .rounded))
                    .foregroundStyle(theme.text)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: max(labelWidth, imageArea))
        }
        .buttonStyle(WorldIslandButtonStyle())
        .accessibilityLabel(domain.name)
        .task(id: levelUpToken) {
            guard levelUpToken != nil, previousLevel != nil, !reduceMotion else { return }
            showPrevious = true
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.55)) { showPrevious = false; levelUpScale = 1.04; halo = true }
            try? await Task.sleep(for: .milliseconds(650))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.55)) { levelUpScale = 1; halo = false }
        }
    }
}

/// Trim low-alpha PNG margins once per asset so level sizes describe the
/// visible illustration, not the varying transparent export canvas.
private struct VisibleIslandImage: View {
    let level: Int
    var body: some View {
        if let image = VisibleIslandImageCache.image(level: level) {
            Image(uiImage: image).resizable()
        } else {
            Color.clear
        }
    }
}

@MainActor private enum VisibleIslandImageCache {
    static var images: [Int: UIImage] = [:]

    static func image(level: Int) -> UIImage? {
        let level = min(max(level, 1), 7)
        if let cached = images[level] { return cached }
        let name = "island_lv\(level)"
        guard let url = Bundle.main.url(forResource: name, withExtension: "png") ?? Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Images"),
              let source = UIImage(contentsOfFile: url.path), let cg = source.cgImage else { return nil }
        let width = cg.width, height = cg.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let bounds: CGRect? = pixels.withUnsafeMutableBytes { bytes in
            guard let context = CGContext(data: bytes.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue) else { return nil }
            context.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
            let data = bytes.bindMemory(to: UInt8.self)
            var minX = width, minY = height, maxX = -1, maxY = -1
            for y in 0..<height {
                for x in 0..<width where data[(y * width + x) * 4 + 3] > 8 {
                    minX = min(minX, x); minY = min(minY, y)
                    maxX = max(maxX, x); maxY = max(maxY, y)
                }
            }
            guard maxX >= minX, maxY >= minY else { return nil }
            return CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
        }
        let result = bounds.flatMap { cg.cropping(to: $0) }.map { UIImage(cgImage: $0, scale: source.scale, orientation: source.imageOrientation) } ?? source
        images[level] = result
        return result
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
    @Environment(\.growTheme) private var theme
    let stage: GrowthSpotStage
    var size: CGFloat = 58
    var highlighted = false
    @State private var pulse = false

    var body: some View {
        ZStack(alignment: .bottom) {
            Ellipse()
                .fill(theme.text.opacity(0.10))
                .frame(width: size * 0.68, height: size * 0.16)

            if stage == .seed {
                Circle()
                    .fill(theme.sand)
                    .frame(width: size * 0.24, height: size * 0.24)
                    .offset(y: -size * 0.06)
            } else {
                Capsule()
                    .fill(theme.primary.opacity(0.90))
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
            color: highlighted && pulse ? theme.primary.opacity(0.48) : theme.primary.opacity(0.12),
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
            .fill(theme.primary)
            .frame(width: width, height: height)
    }

    private var flower: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { index in
                Circle()
                    .fill(index.isMultiple(of: 2) ? theme.blush : theme.sand)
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
    @Environment(\.growTheme) private var theme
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
                .trim(from: 0, to: state.nextLevelThreshold == nil ? 0 : max(0.025, visibleProgress))
                .stroke(
                    theme.sand,
                    style: StrokeStyle(lineWidth: compact ? 2 : 3, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            Image(systemName: "sparkles")
                .font(.system(size: compact ? 8 : 13, weight: .semibold))
                .foregroundStyle(theme.text.opacity(0.70))
        }
        .frame(width: diameter, height: diameter)
        .scaleEffect(isEnergizing ? 1.16 : 1)
        .shadow(
            color: isEnergizing ? theme.sand.opacity(0.54) : .clear,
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
        .accessibilityLabel("成長の進み具合")
        .accessibilityValue(state.nextLevelThreshold == nil ? "Level 10" : "\(Int(visibleProgress * 100))パーセント")
    }
}

struct GrowthMomentView: View {
    @Environment(\.growTheme) private var theme
    let moment: GrowthMoment
    let onDone: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: Double = 0
    @State private var celebrating = false

    var body: some View {
        VStack(spacing: 12) {
            Text(moment.kind == .levelUp ? "島が新しいステージへ！" : (moment.kind == .newSkill ? "新しい一歩が生まれたね" : "今日の一歩を残したよ"))
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
            ZStack {
                if !reduceMotion && celebrating {
                    ForEach(0..<(moment.kind == .levelUp ? 10 : (moment.kind == .newSkill ? 7 : 4)), id: \.self) { index in
                        Image(systemName: index.isMultiple(of: 2) ? "sparkle" : "circle.fill")
                            .font(.system(size: index.isMultiple(of: 2) ? 11 : 5))
                            .foregroundStyle(index.isMultiple(of: 2) ? theme.sand : theme.seaBlue.opacity(0.65))
                            .offset(x: CGFloat(index % 5 - 2) * 31, y: index < 5 ? -52 : 47)
                    }
                    .transition(.opacity.combined(with: .scale(scale: 0.8)))
                }
                HStack(spacing: 8) {
                    if moment.kind == .levelUp {
                        VStack(spacing: 2) {
                            BundlePNGImage(name: moment.before.islandImageName).scaledToFit().frame(width: 74, height: 64)
                            Text("Lv. \(moment.before.level)").font(.caption)
                        }.opacity(0.68)
                        Image(systemName: "arrow.right").foregroundStyle(theme.seaBlue)
                    }
                    VStack(spacing: 2) {
                        BundlePNGImage(name: moment.after.islandImageName).scaledToFit().frame(width: 112, height: 96)
                        if moment.kind == .levelUp { Text("Lv. \(moment.after.level)").font(.caption.bold()) }
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 110)
            Text(verbatim: moment.title)
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            if !moment.detail.isEmpty && moment.detail != moment.title {
                Text(verbatim: moment.detail).font(.system(size: 13, design: .rounded))
                    .foregroundStyle(theme.secondaryText).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("\(moment.island) · 足跡 +1")
                .font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(theme.seaBlue)
            if moment.kind == .newSkill {
                Text("新しいSkill：\(moment.skill)").font(.system(size: 12, weight: .semibold)).foregroundStyle(theme.secondaryText)
            }
            if moment.kind == .levelUp && !moment.rewards.isEmpty {
                HStack(spacing: 8) {
                    ForEach(moment.rewards) { reward in
                        VStack(spacing: 2) {
                            BundlePNGImage(name: reward.imageName).scaledToFit().frame(width: 40, height: 40)
                            Text(verbatim: reward.title).font(.system(size: 10)).multilineTextAlignment(.center)
                        }
                    }
                }.frame(maxWidth: .infinity)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.65))
                    Capsule().fill(LinearGradient(colors: [theme.energyStart, theme.sand], startPoint: .leading, endPoint: .trailing))
                        .frame(width: proxy.size.width * progress)
                }
            }
            .frame(height: 9)
            .accessibilityLabel("次のステージへの進み具合")
            .accessibilityValue("\(Int(moment.after.progress * 100))パーセント")
            Button("よく頑張ったね！", action: onDone)
                .font(.system(size: 14, weight: .bold, design: .rounded)).foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 44).background(theme.primary, in: Capsule())
        }
        .padding(20).frame(maxWidth: 360)
        .background(theme.isConstellation ? theme.surface : Color(red: 0.91, green: 0.97, blue: 1), in: RoundedRectangle(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(theme.isConstellation ? theme.border : Color.white, lineWidth: 1))
        .task(id: moment.id) {
            progress = reduceMotion ? moment.after.progress : moment.before.progress
            UIImpactFeedbackGenerator(style: .light).impactOccurred(intensity: moment.kind == .record ? 0.45 : 0.7)
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 0.35)) { celebrating = true }
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard !Task.isCancelled else { return }
            if moment.kind == .levelUp {
                withAnimation(.easeInOut(duration: 0.55)) { progress = 1 }
                try? await Task.sleep(nanoseconds: 600_000_000)
                guard !Task.isCancelled else { return }
                progress = 0
            }
            withAnimation(.easeOut(duration: 0.8)) { progress = moment.after.progress }
            try? await Task.sleep(nanoseconds: 1_800_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.4)) { celebrating = false }
        }
    }
}

struct GrowthMomentOverlay: View {
    @Environment(\.growTheme) private var theme
    let moment: GrowthMoment
    let onDone: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.25).ignoresSafeArea()
                .contentShape(Rectangle()).onTapGesture(perform: onDone)
            GeometryReader { geometry in
                ScrollView {
                    VStack(spacing: 0) {
                        Color.clear.frame(minHeight: 20, maxHeight: .infinity)
                            .contentShape(Rectangle()).onTapGesture(perform: onDone)
                        HStack(spacing: 0) {
                            Color.clear.frame(width: 20).contentShape(Rectangle()).onTapGesture(perform: onDone)
                            GrowthMomentView(moment: moment, onDone: onDone).id(moment.id)
                            Color.clear.frame(width: 20).contentShape(Rectangle()).onTapGesture(perform: onDone)
                        }.frame(maxWidth: .infinity)
                        Color.clear.frame(minHeight: 20, maxHeight: .infinity)
                            .contentShape(Rectangle()).onTapGesture(perform: onDone)
                    }
                    .frame(minHeight: geometry.size.height)
                }
            }
        }
        .foregroundStyle(theme.text)
        .presentationBackground(.clear)
    }
}

struct GrowthEnergyBar: View {
    @Environment(\.growTheme) private var theme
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
                Text("成長")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                Spacer(minLength: 8)
                Text(state.nextLevelThreshold == nil ? "Lv. 10" : "次のLv. \(state.level + 1)")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
            }

            if state.nextLevelThreshold != nil {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.54))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [theme.energyStart, theme.sand],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: proxy.size.width * visibleProgress)
                }
            }
            .frame(height: 7)
            }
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
                ? "Level 10、成長の進み具合は最大です"
                : "\(Int(visibleProgress * 100))パーセント、次の Level \(state.level + 1)"
        )
    }
}

struct IslandDecorationOverlay: View {
    @Environment(\.growTheme) private var theme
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
        case .flower: return theme.blush
        case .lantern: return theme.sand
        case .tree: return theme.primary
        case .cottage: return theme.text.opacity(0.78)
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

private struct WorldDynamicFeedback: View {
    @Environment(\.growTheme) private var theme
    let world: GrowthWorld
    var darkBackground = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let lines = WorldAchievementFeed.lines(world: world, now: context.date)
            let index = Int(context.date.timeIntervalSinceReferenceDate / 30) % lines.count
            Text(verbatim: lines[index])
                .id(lines[index])
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(darkBackground ? Color.white.opacity(0.92) : theme.text)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity)
                .shadow(color: darkBackground ? .black.opacity(0.35) : .white.opacity(0.9), radius: 5)
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.55), value: lines[index])
        }
    }
}

private enum WorldAchievementFeed {
    static func lines(world: GrowthWorld, now: Date, calendar: Calendar = .current) -> [String] {
        let today = calendar.startOfDay(for: now)
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        let weekAgo = calendar.date(byAdding: .day, value: -7, to: today) ?? today
        let recent = world.evidence.filter { $0.createdAt <= now && $0.occurredAt >= weekAgo && $0.occurredAt <= now }
        guard !recent.isEmpty else {
            let hour = calendar.component(.hour, from: now)
            return [hour < 11 ? "おはよう。今日も自分のペースでね。" : "おかえり。ゆっくり過ごしてね。"]
        }
        var messages: [String] = []
        if recent.contains(where: { $0.occurredAt >= yesterday && $0.occurredAt < today }) {
            messages.append("昨日の取り組み、おつかれさま。")
        }
        if Set(recent.map { calendar.startOfDay(for: $0.occurredAt) }).count > 1 {
            messages.append("少しずつ、あなたの歩みが続いているね。")
        }
        if recent.contains(where: { $0.occurredAt >= today }) {
            messages.append("今日の一歩も、大切な積み重ねだね。")
        }
        if messages.isEmpty { messages.append("最近の一歩を、そっと振り返ってみよう。") }
        return messages
    }
}

struct IslandEditor: View {
    @Environment(\.growTheme) private var theme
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
                        .background(theme.adaptiveWhite.opacity(0.9), in: RoundedRectangle(cornerRadius: 8))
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
                                    .background(style == candidate ? theme.primary.opacity(0.22) : .white.opacity(0.7), in: RoundedRectangle(cornerRadius: 8))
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
