import PhotosUI
import ImageIO
import SwiftUI
import UIKit

struct WorldView: View {
    @Binding var path: [GrowRoute]
    @AppStorage(WorldVisualStyle.storageKey) private var styleValue = WorldVisualStyle.island.rawValue

    var body: some View {
        WorldScene(path: $path, visualStyle: WorldVisualStyle.resolve(styleValue))
    }
}

struct WorldScene: View {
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
        .foregroundStyle(GrowColors.text)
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
                    .foregroundStyle(visualStyle == .island ? GrowColors.text : Color.white.opacity(0.92))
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
                .foregroundStyle(GrowColors.text)
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(GrowColors.adaptiveWhite.opacity(0.76), in: Capsule())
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
                        .foregroundStyle(speechController.isRecording ? .red : (visualStyle == .constellation ? Color.white.opacity(0.86) : GrowColors.seaBlue))
                        .frame(width: 40, height: 44)
                }
                .disabled(speechController.isPreparing || speechController.isTranscribing)
                .accessibilityLabel(speechController.isRecording ? "録音を止める" : "声で記録する")
                .padding(.leading, 5)
                TextField("", text: $composerText, prompt: Text("今日、何かできたことは？").foregroundColor(visualStyle == .constellation ? Color.white.opacity(0.65) : GrowColors.text.opacity(0.68)), axis: .vertical)
                    .focused($isComposerFocused)
                    .lineLimit(1...6)
                    .foregroundStyle(visualStyle == .constellation ? Color.white : GrowColors.text)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .padding(.leading, 2).padding(.vertical, 12)
                    .accessibilityLabel("記録の内容")
                PhotosPicker(selection: $selectedPhotos, maxSelectionCount: 8, matching: .images) {
                    Image(systemName: "photo")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(visualStyle == .constellation ? Color.white.opacity(0.86) : GrowColors.seaBlue)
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
                        .background(visualStyle == .constellation ? Color.white.opacity(canOrganize ? 0.24 : 0.09) : (canOrganize ? GrowColors.seaBlue : GrowColors.seaBlue.opacity(0.38)), in: Circle())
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
            .shadow(color: GrowColors.seaBlue.opacity(0.16), radius: 10, y: 4)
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
                .foregroundStyle(visualStyle == .island ? GrowColors.seaBlue : Color.white.opacity(0.9))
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
                    .foregroundStyle(visualStyle == .island ? GrowColors.seaBlue : Color.white.opacity(0.9))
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
                    .background(GrowColors.adaptiveWhite.opacity(0.58), in: Capsule())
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
                        .background(GrowColors.adaptiveWhite.opacity(0.72), in: RoundedRectangle(cornerRadius: 16))
                        .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: greeting)
                        .allowsHitTesting(false)
                    }
                    .padding(.bottom, 4)
                MimoInvitationWave(active: active && !entering)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(GrowColors.text)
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
    let active: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let characters = Array("Mimoと話す")
    private func letter(_ index: Int) -> some View {
        return Text(String(characters[index]))
            .foregroundStyle(LinearGradient(stops: [
                .init(color: Color(red: 0.12, green: 0.34, blue: 0.47), location: 0),
                .init(color: GrowColors.text, location: 0.55),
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
                .shadow(color: GrowColors.seaBlue.opacity(0.11), radius: 10, y: 5)
                .shadow(color: halo ? GrowColors.primary.opacity(0.48) : .clear, radius: halo ? 16 : 0)
                HStack(spacing: 5) {
                    GrowthEnergyRing(
                        state: energy,
                        compact: true,
                        energyCelebrationToken: energyCelebrationToken,
                        startingProgress: energyAnimationStartProgress
                    )
                    Text("Lv. \(energy.level)")
                        .font(.system(size: max(10, min(12, labelWidth * 0.10)), weight: .bold, design: .rounded))
                        .foregroundStyle(GrowColors.text.opacity(0.68))
                }
                Text(verbatim: domain.name)
                    .padding(.top, 2)
                    .font(.system(size: WorldMapLayout.islandLabelFontSize(labelWidth), weight: .bold, design: .rounded))
                    .foregroundStyle(GrowColors.text)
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

                Text("島を追加")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(GrowColors.text.opacity(0.74))
                    .lineLimit(1)
            }
            .frame(width: 82)
        }
        .buttonStyle(WorldIslandButtonStyle())
        .accessibilityLabel("島を追加")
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
                            .foregroundStyle(index.isMultiple(of: 2) ? GrowColors.sand : GrowColors.seaBlue.opacity(0.65))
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
                        Image(systemName: "arrow.right").foregroundStyle(GrowColors.seaBlue)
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
                    .foregroundStyle(GrowColors.secondaryText).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("\(moment.island) · 足跡 +1")
                .font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(GrowColors.seaBlue)
            if moment.kind == .newSkill {
                Text("新しいSkill：\(moment.skill)").font(.system(size: 12, weight: .semibold)).foregroundStyle(GrowColors.secondaryText)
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
                    Capsule().fill(LinearGradient(colors: [GrowColors.energyStart, GrowColors.sand], startPoint: .leading, endPoint: .trailing))
                        .frame(width: proxy.size.width * progress)
                }
            }
            .frame(height: 9)
            .accessibilityLabel("次のステージへの進み具合")
            .accessibilityValue("\(Int(moment.after.progress * 100))パーセント")
            Button("よく頑張ったね！", action: onDone)
                .font(.system(size: 14, weight: .bold, design: .rounded)).foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 44).background(GrowColors.primary, in: Capsule())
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
        .foregroundStyle(GrowColors.text)
        .presentationBackground(.clear)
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
                ? "Level 10、成長の進み具合は最大です"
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
            Image("MorningReminderIcon")
                .resizable()
                .scaledToFit()
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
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
        .background(GrowColors.adaptiveWhite.opacity(0.86), in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(Color.white.opacity(0.88), lineWidth: 1.2))
        .shadow(color: GrowColors.primary.opacity(0.16), radius: 24, y: 12)
    }
}

struct DailyPromptModal: View {
    @Environment(\.growTheme) private var theme
    enum EntryMode { case standard, text, voice, prepared }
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
    let onInputUpdated: ((String) -> Void)?
    let entryMode: EntryMode
    let initialText: String
    let initialPhotoData: [Data]
    private enum InputFocus: Hashable { case experience, skill, detail, island, duration, followUp }
    @FocusState private var isTextFocused: Bool
    @FocusState private var inputFocus: InputFocus?
    @State private var modalKeyboardVisible = false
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
    @State private var followUpAnswer = ""
    @State private var nonGrowthReflection = ""
    @State private var nonGrowthNextStep = ""
    @State private var usedFallback = false
    @State private var aiFailure: AIOutcome?
    @State private var manualEntry = false
    @State private var editingField: EditableField?
    @State private var isCreatingNewIsland = false
    @State private var errorMessage: String?
    @State private var savedEnergyStartProgress: Double?
    @State private var savedMoments: [GrowthMoment] = []
    @State private var showsReflectionChat = false
    @State private var hasDisappeared = false
    @State private var hasStartedPreparedInput = false

    init(
        isPresented: Binding<Bool>,
        preferredDomainID: String? = nil,
        marksDailyPromptSeen: Bool = true,
        entryMode: EntryMode = .standard,
        initialText: String = "",
        initialPhotoData: [Data] = [],
        onInputUpdated: ((String) -> Void)? = nil,
        onRecordSaved: ((String, Double) -> Void)? = nil
    ) {
        _isPresented = isPresented
        self.preferredDomainID = preferredDomainID
        self.marksDailyPromptSeen = marksDailyPromptSeen
        self.entryMode = entryMode
        self.initialText = initialText
        self.initialPhotoData = initialPhotoData
        self.onRecordSaved = onRecordSaved
        self.onInputUpdated = onInputUpdated
        _stage = State(initialValue: entryMode == .prepared ? .organizing : .capture)
    }

    private var islandGuidance: (title: String, placeholder: String) {
        switch preferredDomainID.flatMap({ appState.world.domain(id: $0)?.name }) {
        case "学び": return ("今日は何を学んだ？", "例：サービスデザインの本を1時間読んだ")
        case "仕事": return ("今日はどんなことに取り組んだ？", "例：初めて会議の進行を担当した")
        case "健康": return ("今日は体のために何をした？", "例：30分間ランニングをした")
        case "こころ": return ("今日はどんな気づきがあった？", "例：自分の気持ちをゆっくり整理できた")
        case "趣味": return ("今日は何を楽しんだ？", "例：公園で季節の風景を撮影した")
        case "創作": return ("今日は何をつくった？", "例：イラストのラフを描いた")
        default: return ("今日は何に取り組んだ？", "文字を入力…")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if stage == .capture {
                VStack(spacing: 6) {
                    if let name = preferredDomainID.flatMap({ appState.world.domain(id: $0)?.name }) {
                        Text(verbatim: name)
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(GrowColors.secondaryText)
                    }
                    Text(verbatim: islandGuidance.title)
                        .font(.system(size: 21, weight: .semibold, design: .rounded))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity)
            }

            switch stage {
            case .capture:
                VStack(spacing: 14) {
                    HStack {
                        Button {
                            recordVoiceDirectly()
                        } label: {
                            Image(systemName: speechController.isRecording ? "stop.fill" : "mic.fill")
                                .font(.system(size: 30, weight: .medium))
                                .foregroundStyle(speechController.isRecording ? Color.red : GrowColors.seaBlue)
                                .frame(width: 104, height: 104)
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

                    }
                    .frame(maxWidth: .infinity)
                    .opacity(speechController.isRecording || speechController.isPreparing || speechController.isTranscribing ? 0 : 1)
                    .allowsHitTesting(!speechController.isRecording && !speechController.isPreparing && !speechController.isTranscribing)

                    if let status = speechController.displayError {
                        Text(verbatim: status)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(speechController.isRecording ? Color.red.opacity(0.82) : GrowColors.secondaryText)
                    }

                    ZStack(alignment: .topLeading) {
                        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(verbatim: islandGuidance.placeholder)
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(GrowColors.secondaryText.opacity(0.72))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 16)
                                .allowsHitTesting(false)
                        }
                        TextEditor(text: $text)
                            .focused($isTextFocused)
                                .frame(height: 100)
                            .padding(8)
                                .padding(.bottom, 32)
                            .scrollContentBackground(.hidden)
                    }
                    .opacity(speechController.isRecording || speechController.isPreparing || speechController.isTranscribing ? 0 : 1)
                    .allowsHitTesting(!speechController.isRecording && !speechController.isPreparing && !speechController.isTranscribing)
                    .background(GrowColors.adaptiveWhite.opacity(0.62), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.72)))
                    .overlay(alignment: .bottomTrailing) {
                        if !speechController.isRecording && !speechController.isPreparing && !speechController.isTranscribing {
                            PhotosPicker(selection: $selectedPhotos, maxSelectionCount: 8, matching: .images) {
                                Image(systemName: "photo")
                                    .font(.system(size: 19, weight: .semibold))
                                    .foregroundStyle(GrowColors.seaBlue)
                                    .frame(width: 44, height: 44)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(photoData.isEmpty ? "写真を追加" : "写真 \(photoData.count)枚を追加")
                            .padding(.trailing, 4)
                        }
                    }
                    .overlay {
                        if speechController.isRecording || speechController.isPreparing || speechController.isTranscribing {
                            VoiceRecordingContent(controller: speechController) { speechController.stopRecording() }
                        }
                    }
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
                                            .background(GrowColors.adaptiveWhite, in: Circle())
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
                    Text("Mimoで整理する")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(GrowColors.primary, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled((text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && photoData.isEmpty) || speechController.isRecording || speechController.isPreparing || speechController.isTranscribing)
                .opacity(speechController.isRecording || speechController.isPreparing || speechController.isTranscribing ? 0 : 1)

                Button {
                    showsReflectionChat = true
                } label: {
                    Label("Mimoと話す", systemImage: "sparkles")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(GrowColors.seaBlue)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(GrowColors.adaptiveWhite.opacity(0.84), in: Capsule())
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
                if let moment = savedMoments.first {
                    GrowthMomentView(moment: moment) {
                        savedMoments.removeFirst()
                        if savedMoments.isEmpty { dismissLater() }
                    }
                    .id(moment.id)
                } else {
                    Button("閉じる", action: dismissLater)
                }
            }
        }
        .padding(stage == .saved ? 0 : 22)
        .frame(maxWidth: 360)
        .background {
            if stage != .saved {
                Group {
                    if theme.isConstellation { theme.surface }
                    else { BundlePNGImage(name: "growth_home_sea_bg").scaledToFill().overlay(Color.white.opacity(0.25)) }
                }.contentShape(Rectangle()).onTapGesture { dismissKeyboard() }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Color.white.opacity(stage == .saved ? 0 : 0.92), lineWidth: 1))
        .shadow(color: GrowColors.shadow.opacity(stage == .saved ? 0 : 1.5), radius: 28, y: 14)
        .onAppear {
            hasDisappeared = false
            switch entryMode {
            case .standard: text = initialText
            case .prepared:
                if !hasStartedPreparedInput {
                    hasStartedPreparedInput = true
                    text = initialText
                    photoData = initialPhotoData
                    organize()
                }
            case .text:
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    if isPresented && !hasDisappeared { isTextFocused = true }
                }
            case .voice:
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    if isPresented && !hasDisappeared { recordVoiceDirectly() }
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in modalKeyboardVisible = true }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in modalKeyboardVisible = false }
        .onChange(of: stage) { _, value in
            if value == .organizing || value == .candidate || value == .saved { dismissKeyboard() }
        }
        .onChange(of: text) { _, value in onInputUpdated?(value) }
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
        .onChange(of: speechController.isTranscribing) { _, transcribing in
            guard !transcribing, isVoiceCaptureActive else { return }
            isVoiceCaptureActive = false
            let trimmed = speechController.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return }
            let existing = text.trimmingCharacters(in: .whitespacesAndNewlines)
            text = existing.isEmpty ? trimmed : existing + " " + trimmed
        }
        .onDisappear {
            hasDisappeared = true
            speechController.cancelRecording()
        }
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
            .background(GrowColors.adaptiveWhite.opacity(0.58), in: Circle())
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
        VStack(alignment: .leading, spacing: 12) {
            if manualEntry { Text("手動で記録").font(.headline) }
            candidateNavigation
            ScrollView(showsIndicators: true) {
                VStack(alignment: .leading, spacing: 12) {
                    candidateRow(.experience, label: "経験", value: draft.experienceTitle)
                    candidateRow(.detail, label: "詳細", value: draft.evidenceText)
                    HStack(alignment: .top, spacing: 8) {
                        candidateRow(.island, label: "島", value: draft.domainName)
                        candidateRow(.skill, label: "Skill", value: draft.skillName)
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("実施日").font(.caption.weight(.semibold))
                            Spacer()
                            DatePicker("実施日", selection: Binding(get: { draft.occurredAt ?? Date() }, set: { draft.occurredAt = $0 }), displayedComponents: .date)
                                .labelsHidden()
                        }
                        HStack {
                            Text("行動時間").font(.caption.weight(.semibold))
                            Spacer()
                            TextField("未設定", text: Binding(get: { draft.durationMinutes.map(String.init) ?? "" }, set: { draft.durationMinutes = Int($0).flatMap { $0 > 0 ? $0 : nil } }))
                                .keyboardType(.numberPad).focused($inputFocus, equals: .duration).multilineTextAlignment(.trailing).frame(width: 70)
                            Text("分").font(.caption)
                        }
                    }
                    .padding(12)
                    .background(GrowColors.adaptiveWhite.opacity(0.72), in: RoundedRectangle(cornerRadius: 16))
                    if let notice = currentCandidate?.newIslandNotice { proposalNotice(notice, icon: "plus.circle.fill") }
                    if let preferredDomainID, draft.domainId == preferredDomainID,
                       let suggestion = currentCandidate?.suggestedIsland.trimmingCharacters(in: .whitespacesAndNewlines),
                       !suggestion.isEmpty, !GrowthWorld.matches(suggestion, draft.domainName) {
                        Button {
                            let alternative = appState.world.orderedDomains.first { GrowthWorld.matches($0.name, suggestion) }
                            draft.domainId = alternative?.id
                            draft.domainName = alternative?.name ?? suggestion
                            draft.islandStyle = alternative?.islandStyle ?? .suggested(for: suggestion)
                            let matching = alternative.flatMap { domain in GrowthOrganizeRules.matchingSkill(draft.skillName, in: appState.world.skills.filter { $0.domainId == domain.id }) }
                            draft.skillName = matching?.name ?? draft.skillName
                            draft.skillId = matching?.id
                        } label: {
                            Label("「\(suggestion)」の島も候補です", systemImage: "arrow.triangle.branch")
                                .font(.caption.weight(.medium)).foregroundStyle(GrowColors.seaBlue)
                        }.buttonStyle(.plain)
                    }
                    if isNewSkillProposal(draft, in: appState.world) { proposalNotice("新しいスキルとして追加されます", icon: "sparkles") }
                    if let errorMessage { Text(verbatim: errorMessage).font(.caption).foregroundStyle(.red) }
                }
                .foregroundStyle(GrowColors.text)
            }
            .frame(maxHeight: modalKeyboardVisible ? 130 : 360)
            .scrollDismissesKeyboard(.interactively)
            Button(action: saveSelectedDrafts) {
                Text("この足跡を残す")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(GrowColors.primary, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(selectedCandidateIDs.isEmpty)
            Button {
                editingField = nil
                if entryMode == .prepared { dismissLater() } else { stage = .capture }
            } label: {
                Label("元の入力に戻る", systemImage: "arrow.left")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.text)
            }
            .buttonStyle(.plain)
        }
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
                    dismissKeyboard()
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
                        .accessibilityIdentifier("candidate.experience.editor")
                        .focused($inputFocus, equals: .experience)
                        .lineLimit(1...3)
                case .skill:
                    TextField("Skill", text: $draft.skillName, axis: .vertical)
                        .focused($inputFocus, equals: .skill)
                        .lineLimit(1...3)
                    Menu("既存のSkillから選ぶ") {
                        ForEach(appState.world.skills.filter { $0.domainId == draft.domainId }) { skill in
                            Button(skill.name) { draft.skillName = skill.name; draft.skillId = skill.id }
                        }
                    }.foregroundStyle(GrowColors.seaBlue)
                case .detail:
                    TextEditor(text: $draft.evidenceText)
                        .focused($inputFocus, equals: .detail)
                        .frame(minHeight: 78)
                        .scrollContentBackground(.hidden)
                }
            } else {
                Text(verbatim: value.isEmpty ? "未設定" : value)
                    .font(.system(size: field == .experience ? 18 : 14, weight: field == .experience ? .bold : .medium, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .foregroundStyle(GrowColors.text)
        .padding(12)
        .background(GrowColors.adaptiveWhite.opacity(0.72), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
                .background(GrowColors.adaptiveWhite.opacity(0.74), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            if isCreatingNewIsland {
                TextField("新しい島の名前", text: $draft.domainName)
                    .focused($inputFocus, equals: .island)
                    .lineLimit(1...2)
                    .padding(12)
                    .background(GrowColors.adaptiveWhite.opacity(0.74), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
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
                    Button { moveCandidate(by: -1) } label: {
                        Image(systemName: "chevron.left").frame(width: 44, height: 44).contentShape(Rectangle())
                    }
                        .accessibilityLabel("前の候補")
                        .disabled(candidateIndex == 0)
                    Spacer()
                    Text("\(candidateIndex + 1) / \(candidates.count)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(GrowColors.secondaryText)
                    Spacer()
                    Button { moveCandidate(by: 1) } label: {
                        Image(systemName: "chevron.right").frame(width: 44, height: 44).contentShape(Rectangle())
                    }
                        .accessibilityLabel("次の候補")
                        .disabled(candidateIndex == candidates.count - 1)
                }
                .foregroundStyle(GrowColors.seaBlue)
            }
        }
    }

    private var guidanceCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            if aiFailure != nil {
                Text("AIで整理できませんでした。入力内容は残っています。")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                Button("もう一度試す") { organize() }
                Button("手動で記録する") { prepareManualDraft() }
                Button("あとで") { dismissLater() }.foregroundStyle(GrowColors.secondaryText)
            } else {
            Text(followUpQuestion.isEmpty ? "今は記録にする内容を決めなくても大丈夫です。" : followUpQuestion)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
            if !followUpQuestion.isEmpty {
                TextField("補足を入力", text: $followUpAnswer, axis: .vertical)
                    .focused($inputFocus, equals: .followUp)
                    .lineLimit(2...4)
                    .padding(12)
                    .background(GrowColors.adaptiveWhite.opacity(0.85), in: RoundedRectangle(cornerRadius: 12))
                Button("補足して整理する") {
                    let answer = followUpAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !answer.isEmpty else { return }
                    text += "\n" + answer
                    followUpAnswer = ""
                    organize()
                }
                .disabled(followUpAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            if !nonGrowthReflection.isEmpty {
                Text(nonGrowthReflection)
                    .foregroundStyle(GrowColors.secondaryText)
            }
            if !nonGrowthNextStep.isEmpty {
                Text(nonGrowthNextStep)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.seaBlue)
            }
            if !followUpQuestion.isEmpty { Button("手動で記録する") { prepareManualDraft() } }
            Button("あとで") { dismissLater() }
                .foregroundStyle(GrowColors.secondaryText)
            }
        }
        .foregroundStyle(GrowColors.text)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func proposalNotice(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundStyle(GrowColors.seaBlue)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func dismissKeyboard() {
        isTextFocused = false
        inputFocus = nil
    }

    private func moveCandidate(by amount: Int) {
        dismissKeyboard()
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
        dismissKeyboard()
        aiFailure = nil
        manualEntry = false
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
                var candidate = candidate.defaultingToIsland(preferredDomainID, world: appState.world)
                candidate.draft.photoCount = photoData.count
                return candidate
            }
            candidateIndex = 0
            selectedCandidateIDs = Set(candidates.map(\.id))
            if let first = candidates.first { draft = first.draft }
            followUpQuestion = result.followUpQuestion
            nonGrowthReflection = result.reflection
            nonGrowthNextStep = result.nextStep
            usedFallback = result.isFallback
            aiFailure = result.failure
            stage = candidates.isEmpty ? .guidance : .candidate
        }
    }

    private func prepareManualDraft() {
        if GrowthOrganizeRules.needsExactPastDate(text) {
            aiFailure = nil
            followUpQuestion = "先週の何曜日に行いましたか？"
            stage = .guidance
            return
        }
        AIExecution(.quickRecord).finish(.skipped, fallback: true, reason: .manualSelected)
        let domain = preferredDomainID.flatMap { appState.world.domain(id: $0) }
        draft = GrowthDraft(domainId: domain?.id, domainName: domain?.name ?? "", islandStyle: domain?.islandStyle ?? .generic, evidenceText: text, photoCount: photoData.count, occurredAt: GrowthOrganizeRules.occurrence(in: text), durationMinutes: GrowthOrganizeRules.duration(in: text))
        let candidate = OrganizedGrowthCandidate(draft: draft, isGrowthCandidate: true, growthTypes: [], suggestedIsland: draft.domainName, suggestedSkill: "", isNewIsland: false, newIslandName: "", isNewSkill: false, newSkillName: "", durationMinutes: nil, confidence: 1, followUpQuestion: "", reflection: "", nextStep: "")
        candidates = [candidate]
        candidateIndex = 0
        selectedCandidateIDs = [candidate.id]
        manualEntry = true
        editingField = .experience
        stage = .candidate
    }

    private func saveSelectedDrafts() {
        dismissKeyboard()
        syncCurrentCandidate()
        let drafts = candidates.filter { selectedCandidateIDs.contains($0.id) }.map(\.draft)
        guard let displayedDraft = drafts.last else { return }
        do {
            let existingDomainID = displayedDraft.domainId ?? appState.world.orderedDomains.first {
                $0.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    .localizedCaseInsensitiveCompare(displayedDraft.domainName.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
            }?.id
            let energyBeforeSave = existingDomainID.map { appState.world.energyState(for: $0) }
            for candidateDraft in drafts {
                let before = appState.world
                let wasSaved = before.evidence.contains { $0.id == candidateDraft.id }
                try appState.confirm(candidateDraft)
                if !wasSaved, let moment = GrowthMoment.make(before: before, after: appState.world, evidenceID: candidateDraft.id) {
                    savedMoments.append(moment)
                }
            }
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
            let result = await GrowthOrganizer.reflectHome(
                world: appState.world,
                outputLanguagePreference: appState.profile.aiOutputLanguage
            )
            guard !Task.isCancelled else { return }
            insight = result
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
    @Environment(\.growTheme) private var theme
    let aiFeedback: [String]
    let world: GrowthWorld
    let todayOneGoal: String?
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
            let size = entrySize(in: proxy.size)
            ZStack {
                if theme.isConstellation { GrowSeaBackground() } else { HomeBackground() }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        HomeDynamicFeedback(lines: feedbackLines)
                            .frame(maxWidth: 360)
                            .padding(.horizontal, 18)
                            .padding(.top, 22)
                            .overlay(alignment: .bottom) {
                                if celebrateMilestone {
                                    HomeMilestoneSparkles().offset(y: 20).allowsHitTesting(false)
                                }
                            }
                        Spacer(minLength: 36)
                        HStack(alignment: .center, spacing: 12) {
                            entry(image: "growth_homeDiary", title: "記録の履歴", size: size, action: onHistory)
                                .offset(y: 7)
                            entry(image: "growth_homeLetter", title: "AIからの手紙", size: size, unread: unreadLetterCount, action: onLetter)
                                .offset(y: -7)
                        }
                        .padding(.horizontal, 15)
                        Spacer(minLength: 36)
                        HStack(alignment: .center, spacing: 12) {
                            entry(image: "growth_homeLamp", title: "AIと話す", size: size, glow: true, action: onChat)
                                .offset(y: -7)
                            entry(image: "growth_homeChest", title: "自分と設定", size: size, action: onSettings)
                                .offset(y: 7)
                        }
                        .padding(.horizontal, 15)
                        Spacer(minLength: 32)
                    }
                    .frame(maxWidth: 540)
                    .frame(minHeight: proxy.size.height)
                    .frame(maxWidth: .infinity)
                }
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

    private func entry(image: String, title: String, size: CGFloat, unread: Int = 0, glow: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            if theme.isConstellation {
                VStack(spacing: 12) {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: image == "growth_homeDiary" ? "book.closed" : image == "growth_homeLetter" ? "envelope" : image == "growth_homeLamp" ? "bubble.left.and.bubble.right" : "person.crop.circle")
                            .font(.system(size: 40, weight: .ultraLight)).foregroundStyle(theme.accent)
                            .frame(width: size, height: size * 0.75)
                        if unread > 0 { Circle().fill(Color.red).frame(width: 9, height: 9).padding(12) }
                    }
                    Text(verbatim: title).font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundStyle(theme.text)
                }.frame(maxWidth: .infinity)
            } else {
                HomeEntryItem(imageName: image, title: title, size: size, unreadCount: unread, hasConversationGlow: glow)
                    .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(HomeEntryButtonStyle())
        .accessibilityLabel(title)
    }

    private func entrySize(in size: CGSize) -> CGFloat {
        min(164, max(105, min(size.width * 0.36, size.height * 0.22)))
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

private struct WorldDynamicFeedback: View {
    let world: GrowthWorld
    var darkBackground = false

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let lines = WorldAchievementFeed.lines(world: world, now: context.date)
            let index = Int(context.date.timeIntervalSinceReferenceDate / 30) % lines.count
            Text(verbatim: lines[index])
                .id(lines[index])
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(darkBackground ? Color.white.opacity(0.92) : GrowColors.text)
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

private struct HomeDynamicFeedback: View {
    @Environment(\.growTheme) private var theme
    let lines: [String]

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let index = Int(context.date.timeIntervalSinceReferenceDate / 30) % max(lines.count, 1)
            Text(verbatim: lines[index])
                .id(index)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.text)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 17)
                .padding(.vertical, 11)
                .shadow(color: theme.isConstellation ? Color.clear : Color.white.opacity(0.9), radius: 5)
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.55), value: index)
        }
    }
}

private enum HomeAchievementFeed {
    static func lines(world: GrowthWorld, aiFeedback: [String], todayOneGoal: String?) -> [String] {
        let local = GrowthFeedbackFeed.lines(world: world)
        return (aiFeedback.filter { local.contains($0) } + local).reduce(into: []) { if !$0.contains($1) { $0.append($1) } }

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
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(GrowColors.text)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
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

    private let messagesKey = DemoStorage.key("grow.homeChat.messages.v1", scenario: DemoStorage.activeScenario)
    private let messagesScenario = DemoStorage.activeScenario
    private let messagesEpoch = DemoStorage.epoch(DemoStorage.activeScenario)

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
                            .background(GrowColors.adaptiveWhite.opacity(0.62), in: Capsule())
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
                    .background(GrowColors.adaptiveWhite.opacity(0.82), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .submitLabel(.send)
                    .onSubmit(send)

                Button(action: send) {
                    Image(systemName: isReplying ? "sparkles" : "arrow.up")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .background(GrowColors.primary, in: Circle())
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
        guard DemoStorage.epoch(messagesScenario) == messagesEpoch else { return }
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
                    .background(GrowColors.adaptiveWhite.opacity(0.60), in: Circle())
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
        .background(GrowColors.adaptiveWhite.opacity(0.50), in: Capsule(style: .continuous))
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
                        .background(GrowColors.adaptiveWhite.opacity(0.9), in: RoundedRectangle(cornerRadius: 8))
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
