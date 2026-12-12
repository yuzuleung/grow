import PhotosUI
import SwiftUI
import UIKit

struct ReflectionChatView: View {
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    @Environment(\.dismiss) private var dismiss

    let preferredDomainID: String?
    private let initialGreeting: String?
    private let onOrbStateChange: (MimoOrbState) -> Void
    private let chatStorageKey: String
    private let chatScenario: DemoScenario?
    private let chatEpoch: String?

    @State private var chatDataUnreadable = false
    @State private var chatDataLoaded = false
    @State private var showsChatStorageError = false
    @State private var chatStorageMessage = "会話を読み込めないため保存できません。元のデータと入力内容は保持されています。"
    #if DEBUG
    @State private var recoveryTestOriginalChatData: Data?
    @State private var recoveryTestGeneration = 0
    #endif
    @State private var dayKey = ReflectionChatStore.dayKey()
    @State private var messages: [ReflectionChatMessage] = []
    @State private var reflectionSummary: ReflectionSummary?
    @State private var pendingDrafts: [GrowthDraft] = []
    @State private var suggestedIslands: [String: String] = [:]
    @State private var pendingUsedAI = false
    @State private var composer = ""
    @State private var composerRevision = 0
    @State private var isReplying = false
    @State private var isSummarizing = false
    @State private var isPresentingReply = false
    @State private var pendingReplyID: String?
    @State private var summaryFailed = false
    @State private var summaryRequestID: UUID?
    @State private var summaryTask: Task<Void, Never>?
    @State private var replyTask: Task<Void, Never>?
    @State private var replyRequestID: UUID?
    @State private var sessionRevision = 0
    @State private var storedRevision = 0
    @State private var showsSummaryReview = false
    @State private var isVoiceCaptureActive = false
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var photoData: [Data] = []
    @State private var completedDraft: GrowthDraft?
    @State private var completionMoment: GrowthMoment?
    @State private var showsRecordCompletion = false
    @StateObject private var speechController = AddGrowthSpeechController()
    @StateObject private var mimoSession = MimoSessionController()
    @FocusState private var composerFocused: Bool

    init(preferredDomainID: String? = nil, initialGreeting: String? = nil, onOrbStateChange: @escaping (MimoOrbState) -> Void = { _ in }) {
        self.preferredDomainID = preferredDomainID
        self.initialGreeting = initialGreeting
        self.onOrbStateChange = onOrbStateChange
        self.chatStorageKey = ReflectionChatStore.storageKey
        self.chatScenario = DemoStorage.activeScenario
        self.chatEpoch = DemoStorage.epoch(DemoStorage.activeScenario)
    }

    private var isToday: Bool { dayKey == ReflectionChatStore.dayKey() }

    private var currentDirection: String {
        if let preferredDomainID, let domain = appState.world.domain(id: preferredDomainID) {
            return domain.name
        }
        return appState.profile.purposes.first?.title ?? "今日のこと"
    }

    private var personMessageCount: Int {
        messagesForCurrentReflection.filter { $0.role == .person }.count
    }

    /// After a reflection is saved, the next summary is only enabled once the
    /// person has added a fresh turn.  This avoids repeatedly summarizing the
    /// same finished conversation.
    private var hasNewConversationToSummarize: Bool {
        messagesForCurrentReflection.contains { $0.role == .person && !AIBehaviorRules.requestsSummary($0.text) }
    }

    /// A saved card is a boundary, not part of the next draft. Only the
    /// conversation that begins after the last saved record may become a new
    /// Growth Evidence.
    private var messagesForCurrentReflection: [ReflectionChatMessage] {
        guard let lastSavedIndex = messages.lastIndex(where: { $0.role == .savedRecord }) else {
            return messages
        }
        let firstNewIndex = messages.index(after: lastSavedIndex)
        guard firstNewIndex < messages.endIndex else { return [] }
        return Array(messages[firstNewIndex...])
    }

    private var history: [ReflectionChatDay] { ReflectionChatStore.all(key: chatStorageKey) }

    var body: some View {
        NavigationStack {
            ZStack {
                GrowSeaBackground()
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    if !isToday {
                        Text("\(ReflectionChatStore.displayDate(for: dayKey))の振り返り")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.secondaryText)
                            .padding(.top, 6)
                    }

                    conversation

                    if isToday {
                        composerBar
                    }
                }
            }
            .navigationTitle("Mimoと話す")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(theme.text)
                            .frame(width: 38, height: 38)
                            .background(theme.adaptiveWhite.opacity(0.62), in: Circle())
                    }
                    .accessibilityLabel("閉じる")
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    #if DEBUG
                    if Bundle.main.bundleIdentifier == "com.yuzu.Grow.uitest", ProcessInfo.processInfo.environment["GROW_UI_RECOVERY"] == "chat-live" {
                        Button("fixture.breakChat") {
                            if recoveryTestGeneration == 0 {
                                recoveryTestOriginalChatData = UserDefaults.standard.data(forKey: chatStorageKey)
                                UserDefaults.standard.set(Data("{broken".utf8), forKey: chatStorageKey)
                            } else if let recoveryTestOriginalChatData {
                                UserDefaults.standard.set(recoveryTestOriginalChatData, forKey: chatStorageKey)
                            }
                            recoveryTestGeneration += 1
                        }
                        .accessibilityValue(recoveryTestGeneration > 0 && UserDefaults.standard.data(forKey: chatStorageKey) == Data("{broken".utf8) ? "broken" : "valid")
                    }
                    #endif
                    if history.count > 1 {
                        Menu {
                            ForEach(history) { day in
                                Button(ReflectionChatStore.displayDate(for: day.dayKey)) {
                                    select(day)
                                }.accessibilityIdentifier("chat.history.\(day.dayKey)")
                            }
                        } label: {
                            Image(systemName: "clock.arrow.circlepath")
                        }
                        .accessibilityLabel("過去の振り返り")
                    }

                }
            }
            .task { loadCurrentDayIfNeeded() }
            .alert("会話を保存できません", isPresented: $showsChatStorageError) {
                Button("キャンセル", role: .cancel) {}
                Button("再読み込み") { retryChatStorage() }
            } message: { Text(chatStorageMessage) }
            .onChange(of: appState.morningSuggestion) { _, _ in
                refreshUnusedWelcome()
            }
            .onChange(of: speechController.isRecording) { _, _ in updateOrbState() }
            .onChange(of: speechController.isPreparing) { _, _ in updateOrbState() }
            .onChange(of: speechController.isTranscribing) { _, _ in updateOrbState() }
            .onChange(of: isReplying) { _, _ in updateOrbState() }
            .onChange(of: isSummarizing) { _, _ in updateOrbState() }
            .onChange(of: isPresentingReply) { _, _ in updateOrbState() }
            .onChange(of: speechController.isTranscribing) { _, transcribing in
                guard !transcribing, isVoiceCaptureActive else { return }
                isVoiceCaptureActive = false
                let spoken = speechController.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !spoken.isEmpty else { return }
                let existing = composer.trimmingCharacters(in: .whitespacesAndNewlines)
                composer = existing.isEmpty ? spoken : existing + " " + spoken
            }
            .onChange(of: selectedPhotos) { _, items in
                Task {
                    var loaded: [Data] = []
                    for item in items {
                        if let data = try? await item.loadTransferable(type: Data.self) {
                            loaded.append(data)
                        }
                    }
                    await MainActor.run { photoData = loaded }
                }
            }
            .onDisappear {
                invalidatePendingRequests()
                speechController.cancelRecording()
                onOrbStateChange(.idle)
            }
            .sheet(isPresented: $showsSummaryReview) {
                if let summary = reflectionSummary {
                    let drafts: [GrowthDraft] = pendingDrafts.isEmpty ? [{
                        var draft = GrowthDraft(
                            id: summary.id, domainId: summary.proposedDomainID, domainName: summary.relatedIsland,
                            experienceTitle: summary.relatedSkill, skillName: summary.stableSkill ?? summary.relatedSkill,
                            skillId: summary.proposedSkillID, evidenceText: summary.growthEvidence,
                            occurredAt: summary.occurredAt, durationMinutes: summary.durationMinutes
                        )
                        let boundary = messages.lastIndex(where: { $0.role == .savedRecord }).map { $0 + 1 } ?? 0
                        let ids = messages.dropFirst(boundary).filter { $0.role == .person }.flatMap { $0.attachmentIDs ?? [] }
                        draft.attachmentIDs = ids.isEmpty ? nil : ids
                        return draft
                    }()] : pendingDrafts
                    NavigationStack {
                        ScrollView {
                            DailyPromptModal(isPresented: $showsSummaryReview, preferredDomainID: preferredDomainID,
                                             marksDailyPromptSeen: false, entryMode: .review,
                                             initialDrafts: drafts, onBatchSaved: { saved in
                                if chatDataUnreadable { retryChatStorage() }
                                guard !chatDataUnreadable else { throw RecordCompletionError.chatSave }
                                let previousMessages = messages
                                let previousDrafts = pendingDrafts
                                let previousReplyID = pendingReplyID
                                for draft in saved {
                                    if !messages.contains(where: { $0.role == .savedRecord && $0.evidenceID == draft.id }) {
                                        messages.append(ReflectionChatMessage(
                                            role: .savedRecord,
                                            text: "島：\(draft.domainName)\n経験：\(draft.experienceTitle)\n詳細：\(draft.evidenceText)",
                                            evidenceID: draft.id
                                        ))
                                    }
                                }
                                let savedIDs = Set(saved.map(\.id))
                                pendingDrafts.removeAll { savedIDs.contains($0.id) }
                                pendingReplyID = nil
                                guard persist(presentError: false) else {
                                    messages = previousMessages
                                    pendingDrafts = previousDrafts
                                    pendingReplyID = previousReplyID
                                    throw RecordCompletionError.chatSave
                                }
                                for draft in saved { suggestedIslands.removeValue(forKey: draft.id) }
                            }, onCandidateSkipped: { id in
                                if chatDataUnreadable { retryChatStorage() }
                                guard !chatDataUnreadable else { throw RecordCompletionError.chatSave }
                                let previous = pendingDrafts
                                pendingDrafts.removeAll { $0.id == id }
                                guard persist(presentError: false) else {
                                    pendingDrafts = previous
                                    throw RecordCompletionError.chatSave
                                }
                            })
                            .environmentObject(appState)
                            .padding()
                        }
                        .background { GrowSeaBackground().ignoresSafeArea() }
                        .navigationTitle("振り返りの下書き")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) {
                                Button("閉じる") { showsSummaryReview = false }
                            }
                        }
                    }.presentationDetents([.large])
                }
            }
            .fullScreenCover(isPresented: $showsRecordCompletion, onDismiss: addSavedRecordToConversation) {
                if let completionMoment {
                    GrowthMomentOverlay(moment: completionMoment) { showsRecordCompletion = false }
                }
            }
        }
    }

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 14) {
                    ForEach(messages) { message in
                        ReflectionMessageBubble(
                            message: message,
                            canContinue: isToday && !isReplying && !isSummarizing && pendingReplyID == nil && message.id == messages.last?.id && message.role == .mimo && MimoConversationRules.mayNeedContinuation(message.text),
                            onContinue: requestContinuation
                        )
                            .id(message.id)
                    }
                    if isToday, let pendingReplyID, !isReplying {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("今はお返事を作れませんでした。メッセージは残っています。")
                            Button("もう一度試す") { requestReply(for: pendingReplyID) }
                                .fontWeight(.semibold)
                        }
                        .font(.system(size: 14, design: .rounded))
                        .foregroundStyle(theme.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                    }
                    if summaryFailed {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("AIで振り返りを整理できませんでした。会話は残っています。")
                            Button("もう一度試す") { summarize() }.fontWeight(.semibold)
                            Button("手動で内容を確認する") { prepareManualReflection() }
                        }
                        .font(.system(size: 14, design: .rounded))
                        .foregroundStyle(theme.text)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                    }
                    if isReplying {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Mimoが考えています…")
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.secondaryText)
                            Spacer()
                        }
                        .padding(.horizontal, 22)
                        .id("typing")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 22)
            }
            .onChange(of: messages.count) { _, _ in
                withAnimation(.easeOut(duration: 0.24)) {
                    proxy.scrollTo(isReplying ? "typing" : messages.last?.id, anchor: .bottom)
                }
            }
            .onChange(of: isReplying) { _, replying in
                if replying {
                    withAnimation(.easeOut(duration: 0.24)) { proxy.scrollTo("typing", anchor: .bottom) }
                }
            }
        }
    }

    private var composerBar: some View {
        VStack(spacing: 10) {
            Button(action: summarize) {
                HStack(spacing: 7) {
                    if isSummarizing {
                        ProgressView()
                    } else {
                        Image(systemName: "wand.and.stars")
                        Text("振り返りをまとめる")
                    }
                }
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(hasNewConversationToSummarize ? theme.seaBlue : theme.secondaryText.opacity(0.62))
                .frame(maxWidth: .infinity, minHeight: 42)
                .background(theme.adaptiveWhite.opacity(0.76), in: Capsule())
                .overlay(Capsule().stroke(theme.seaBlue.opacity(0.16), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .disabled(isSummarizing || isReplying || speechController.isRecording || speechController.isTranscribing || !hasNewConversationToSummarize)

            if !photoData.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 9) {
                        ForEach(Array(photoData.enumerated()), id: \.offset) { index, data in
                            if let image = UIImage(data: data) {
                                ZStack(alignment: .topTrailing) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 42, height: 42)
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                                    Button {
                                        photoData.remove(at: index)
                                        selectedPhotos = []
                                    } label: {
                                        Image(systemName: "minus.circle.fill")
                                            .font(.system(size: 16, weight: .semibold))
                                            .foregroundStyle(theme.text)
                                            .background(theme.adaptiveWhite, in: Circle())
                                    }
                                    .buttonStyle(.plain)
                                    .offset(x: 5, y: -5)
                                }
                            }
                        }
                    }
                }
                .frame(height: 48)
            }

            if let message = speechController.displayError {
                Text(verbatim: message)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(alignment: .bottom, spacing: 9) {
                Button(action: toggleVoice) {
                    Image(systemName: speechController.isRecording ? "stop.fill" : "mic.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(speechController.isRecording ? Color.red : theme.seaBlue)
                        .frame(width: 42, height: 42)
                        .background(theme.adaptiveWhite.opacity(0.68), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(isReplying || speechController.isPreparing || speechController.isTranscribing)
                .accessibilityLabel(speechController.isRecording ? "録音を止める" : "声で話す")

                PhotosPicker(selection: $selectedPhotos, maxSelectionCount: 8, matching: .images) {
                    Image(systemName: "photo")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(theme.seaBlue)
                        .frame(width: 42, height: 42)
                        .background(theme.adaptiveWhite.opacity(0.68), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("写真を追加")

                TextField("Mimoに話しかける…", text: $composer, axis: .vertical)
                    .id(composerRevision)
                    .accessibilityIdentifier("mimo.composer")
                    .lineLimit(1...4)
                    .focused($composerFocused)
                    .foregroundStyle(theme.text)
                    .tint(theme.seaBlue)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(theme.adaptiveWhite.opacity(0.78), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                Button(action: send) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(canSend ? theme.seaBlue : theme.seaBlue.opacity(0.34), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(!canSend || isReplying || isSummarizing || speechController.isRecording || speechController.isPreparing || speechController.isTranscribing)
                .accessibilityLabel("送信")
            }
            .opacity(speechController.isRecording || speechController.isPreparing || speechController.isTranscribing ? 0 : 1)
            .allowsHitTesting(!speechController.isRecording && !speechController.isPreparing && !speechController.isTranscribing)
            .overlay {
                if speechController.isRecording || speechController.isPreparing || speechController.isTranscribing {
                    VoiceRecordingContent(controller: speechController) { speechController.stopRecording() }
                        .frame(maxHeight: .infinity)
                        .background(theme.adaptiveWhite.opacity(0.78), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    private var canSend: Bool {
        !composer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func loadCurrentDayIfNeeded() {
        do { _ = try ProtectedDefaults.read([ReflectionChatDay].self, key: chatStorageKey); chatDataUnreadable = false }
        catch {
            chatDataUnreadable = true
            appState.reportChatStorageFailure(presentError: false)
            showsChatStorageError = true
            return
        }
        chatDataLoaded = true
        let stored = ReflectionChatStore.load(dayKey: dayKey, key: chatStorageKey)
        storedRevision = stored.revision ?? 0
        messages = stored.messages
        reflectionSummary = stored.summary
        pendingDrafts = stored.pendingDrafts ?? []
        pendingUsedAI = stored.pendingUsedAI ?? false
        pendingReplyID = stored.pendingReplyID
        summaryFailed = false
        if isToday, messages.isEmpty {
            messages = [ReflectionChatMessage(role: .mimo, text: initialGreeting ?? welcomeMessage())]
            persist()
        } else {
            refreshUnusedWelcome()
        }
        if isToday, !pendingDrafts.isEmpty {
            preparePendingDraft()
            showsSummaryReview = true
        }
    }

    private func select(_ day: ReflectionChatDay) {
        invalidatePendingRequests()
        dayKey = day.dayKey
        storedRevision = day.revision ?? 0
        messages = day.messages
        reflectionSummary = day.summary
        pendingDrafts = day.pendingDrafts ?? []
        pendingUsedAI = day.pendingUsedAI ?? false
        pendingReplyID = day.pendingReplyID
        summaryFailed = false
    }

    private func welcomeMessage() -> String {
        Calendar.current.component(.hour, from: .now) < 12
            ? appState.morningSuggestion.morningChat
            : appState.morningSuggestion.afternoonChat
    }

    private func refreshUnusedWelcome() {
        guard initialGreeting == nil else { return }
        guard isToday, messages.count == 1, messages[0].role == .mimo else { return }
        let welcome = welcomeMessage()
        guard messages[0].text != welcome else { return }
        messages[0].text = welcome
        persist()
    }

    private func toggleVoice() {
        if speechController.isRecording {
            speechController.stopRecording()
        } else {
            isVoiceCaptureActive = true
            speechController.toggleRecording()
        }
    }

    private func send() {
        let typedText = composer.trimmingCharacters(in: .whitespacesAndNewlines)
        let outgoing = typedText
        guard !outgoing.isEmpty, !isReplying, !isSummarizing, !speechController.isRecording, !speechController.isPreparing, !speechController.isTranscribing else { return }
        guard !chatDataUnreadable else { showsChatStorageError = true; return }
        var photosToSend = photoData
        #if DEBUG
        if Bundle.main.bundleIdentifier == "com.yuzu.Grow.uitest", ProcessInfo.processInfo.environment["GROW_UI_CHAT_PHOTO"] == "1", photosToSend.isEmpty {
            let image = UIGraphicsImageRenderer(size: CGSize(width: 12, height: 12)).image { context in
                UIColor.systemBlue.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 12, height: 12))
            }
            if let data = image.pngData() { photosToSend = [data] }
        }
        #endif
        let ids: [String]
        do { ids = try appState.stageChatPhotos(photosToSend) }
        catch { showsChatStorageError = true; return }
        var message = ReflectionChatMessage(role: .person, text: outgoing, photoCount: ids.count)
        message.attachmentIDs = ids.isEmpty ? nil : ids
        messages.append(message)
        guard persist(presentError: false) else {
            messages.removeAll { $0.id == message.id }
            appState.discardUncommittedChatPhotos(ids)
            showsChatStorageError = true
            return
        }
        appState.finishCommittedAttachments(ids)
        photoData = []
        selectedPhotos = []
        composerFocused = false
        composer = ""
        composerRevision += 1
        isVoiceCaptureActive = false
        summaryFailed = false
        if AIBehaviorRules.requestsSummary(outgoing) {
            if hasNewConversationToSummarize {
                summarize()
            } else {
                messages.append(ReflectionChatMessage(role: .mimo, text: "何を記録したいか、ひとつ教えてもらえますか？"))
                persist()
            }
            return
        }
        pendingReplyID = message.id
        persist()
        requestReply(for: message.id)
    }

    private func requestContinuation() {
        guard !isReplying, !isSummarizing, pendingReplyID == nil, messages.last?.role == .mimo else { return }
        let message = ReflectionChatMessage(role: .person, text: "続きを教えてください。")
        messages.append(message)
        pendingReplyID = message.id
        persist()
        requestReply(for: message.id)
    }

    private func invalidatePendingRequests() {
        sessionRevision += 1
        summaryTask?.cancel()
        summaryTask = nil
        summaryRequestID = nil
        isSummarizing = false
        replyTask?.cancel()
        replyTask = nil
        replyRequestID = nil
        isReplying = false
    }

    private func requestReply(for messageID: String) {
        guard !isReplying, let index = messagesForCurrentReflection.firstIndex(where: { $0.id == messageID }) else { return }
        let outgoing = messagesForCurrentReflection[index].text
        isReplying = true

        // A saved record closes the previous topic.  Mimo may see only the
        // unsaved turns that began after that boundary, never the transcript
        // or summary that was already turned into a Growth Evidence.
        let context = messagesForCurrentReflection.prefix(index).compactMap { message -> MimoConversationTurn? in
            guard message.role != .savedRecord else { return nil }
            return MimoConversationTurn(role: message.role == .person ? .user : .assistant, text: message.text)
        }
        let topicID = dayKey + ":" + (messages.last(where: { $0.role == .savedRecord })?.id ?? "start")
        let profile = appState.profile
        let direction = currentDirection
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "yyyy-MM-dd"
        let past = appState.world.evidence.sorted { $0.date > $1.date }.prefix(5).map {
            "\(formatter.string(from: $0.date)): \($0.text)"
        }
        let previous = ReflectionChatStore.latestSummary(excluding: dayKey, key: chatStorageKey).map {
            "\(formatter.string(from: $0.createdAt)): \($0.happened) \($0.insight)"
        }
        let requestID = UUID()
        let revision = sessionRevision
        let requestDay = dayKey
        let contextRevision = appState.dataContextRevision
        replyRequestID = requestID
        replyTask = Task {
            let reply = await GrowthOrganizer.replyToReflectionMessage(
                outgoing,
                profile: profile,
                currentDirection: direction,
                recentConversation: context,
                historicalEvidence: past,
                previousSummary: previous,
                islandContext: preferredDomainID.flatMap { appState.world.domain(id: $0)?.name },
                topicID: topicID,
                controller: mimoSession
            )
            guard !Task.isCancelled, replyRequestID == requestID,
                  sessionRevision == revision, dayKey == requestDay, isToday,
                  appState.dataContextRevision == contextRevision,
                  DemoStorage.activeScenario == chatScenario,
                  DemoStorage.epoch(chatScenario) == chatEpoch else { return }
            await MainActor.run {
                guard !Task.isCancelled, replyRequestID == requestID,
                      sessionRevision == revision, dayKey == requestDay, isToday,
                      appState.dataContextRevision == contextRevision,
                      DemoStorage.activeScenario == chatScenario,
                      DemoStorage.epoch(chatScenario) == chatEpoch else { return }
                replyTask = nil
                replyRequestID = nil
                if let reply = reply.value {
                    messages.append(ReflectionChatMessage(role: .mimo, text: reply))
                    isPresentingReply = true
                    Task { @MainActor in
                        try? await Task.sleep(for: .seconds(1.5))
                        isPresentingReply = false
                    }
                    pendingReplyID = nil
                }
                isReplying = false
                persist()
            }
        }
    }

    private func updateOrbState() {
        if speechController.isRecording || speechController.isPreparing { onOrbStateChange(.listening) }
        else if isReplying || isSummarizing || speechController.isTranscribing { onOrbStateChange(.thinking) }
        else if isPresentingReply { onOrbStateChange(.responding) }
        else { onOrbStateChange(.idle) }
    }

    private func summarize() {
        guard hasNewConversationToSummarize, !isSummarizing else { return }
        summaryFailed = false
        isSummarizing = true
        let world = appState.world
        let input = GrowthOrganizeRules.currentUserInput(
            from: messages,
            isBoundary: { $0.role == .savedRecord },
            isUser: { $0.role == .person && !AIBehaviorRules.requestsSummary($0.text) },
            text: { $0.text }
        )
        let requestID = UUID()
        let revision = sessionRevision
        let requestDay = dayKey
        let contextRevision = appState.dataContextRevision
        summaryRequestID = requestID
        summaryTask = Task {
            let result = await GrowthOrganizer.organize(text: input, domainID: preferredDomainID, world: world, outputLanguagePreference: appState.profile.aiOutputLanguage, feature: .mimoOrganize)
            guard !Task.isCancelled, summaryRequestID == requestID,
                  sessionRevision == revision, dayKey == requestDay, isToday,
                  appState.dataContextRevision == contextRevision,
                  DemoStorage.activeScenario == chatScenario,
                  DemoStorage.epoch(chatScenario) == chatEpoch else { return }
            await MainActor.run {
                guard !Task.isCancelled, summaryRequestID == requestID,
                      sessionRevision == revision, dayKey == requestDay, isToday,
                      appState.dataContextRevision == contextRevision,
                      DemoStorage.activeScenario == chatScenario,
                      DemoStorage.epoch(chatScenario) == chatEpoch else { return }
                summaryRequestID = nil
                summaryTask = nil
                isSummarizing = false
                if result.failure != nil {
                    summaryFailed = true
                    return
                }
                guard !result.candidates.isEmpty else {
                    let guidance = [result.followUpQuestion, result.reflection, result.nextStep]
                        .first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                    guard let guidance else { summaryFailed = true; return }
                    messages.append(ReflectionChatMessage(role: .mimo, text: guidance))
                    persist()
                    return
                }
                suggestedIslands = Dictionary(result.candidates.map { ($0.id, $0.suggestedIsland) }, uniquingKeysWith: { first, _ in first })
                pendingDrafts = result.candidates.map { $0.defaultingToIsland(preferredDomainID, world: world).draft }
                let boundary = messages.lastIndex(where: { $0.role == .savedRecord }).map { $0 + 1 } ?? 0
                let ids = messages.dropFirst(boundary).filter { $0.role == .person }.flatMap { $0.attachmentIDs ?? [] }
                if !pendingDrafts.isEmpty { pendingDrafts[0].attachmentIDs = ids.isEmpty ? nil : ids }
                pendingUsedAI = result.usedAI
                preparePendingDraft()
                persist()
                showsSummaryReview = true
            }
        }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 60_000_000_000)
            guard summaryRequestID == requestID, isSummarizing else { return }
            summaryTask?.cancel()
            summaryTask = nil
            summaryRequestID = nil
            isSummarizing = false
            summaryFailed = true
            AIExecution(.mimoOrganize).finish(.generationFailed, reason: .timeout)
        }
    }

    private func prepareManualReflection() {
        let input = GrowthOrganizeRules.currentUserInput(
            from: messages,
            isBoundary: { $0.role == .savedRecord },
            isUser: { $0.role == .person && !AIBehaviorRules.requestsSummary($0.text) },
            text: { $0.text }
        ).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return }
        let island = preferredDomainID.flatMap { appState.world.domain(id: $0) }
        pendingDrafts = []
        pendingUsedAI = false
        reflectionSummary = ReflectionSummary(happened: input, insight: "", growthEvidence: input,
                                              relatedIsland: island?.name ?? "", relatedSkill: "",
                                              nextStep: "", usedAI: false, proposedDomainID: island?.id)
        summaryFailed = false
        persist()
        showsSummaryReview = true
    }

    private func retryChatStorage() {
        do {
            guard DemoStorage.activeScenario == chatScenario, DemoStorage.epoch(chatScenario) == chatEpoch else {
                throw ReflectionChatStore.SaveError.staleRevision
            }
            let days = try ProtectedDefaults.readRequired([ReflectionChatDay].self, key: chatStorageKey)
            if chatDataLoaded, (days.first { $0.dayKey == dayKey }?.revision ?? 0) != storedRevision {
                chatStorageMessage = "会話が別の画面で更新されました。入力内容を確認してから開き直してください。"
                DispatchQueue.main.async { showsChatStorageError = true }
                return
            }
            chatDataUnreadable = false
            appState.acknowledgeChatStorageRecovery()
            chatStorageMessage = "会話を読み込めないため保存できません。元のデータと入力内容は保持されています。"
            if !chatDataLoaded { loadCurrentDayIfNeeded() }
        } catch {
            chatStorageMessage = "再読み込みできませんでした。元のデータと入力内容は保持されています。"
            DispatchQueue.main.async { showsChatStorageError = true }
        }
    }

    @discardableResult
    private func persist(presentError: Bool = true) -> Bool {
        guard DemoStorage.activeScenario == chatScenario,
              DemoStorage.epoch(chatScenario) == chatEpoch, !chatDataUnreadable else { return false }
        do { storedRevision = try ReflectionChatStore.save(
            ReflectionChatDay(
                dayKey: dayKey,
                messages: messages,
                summary: reflectionSummary,
                updatedAt: .now,
                pendingDrafts: pendingDrafts,
                pendingUsedAI: pendingUsedAI,
                pendingReplyID: pendingReplyID
            ), expectedRevision: storedRevision, key: chatStorageKey
        ); return true } catch ReflectionChatStore.SaveError.staleRevision {
            // Never write an out-of-date snapshot over a newer conversation.
            chatDataUnreadable = true
            if presentError { appState.storageError = "会話が別の画面で更新されました。内容を確認してから開き直してください。" }
            else { chatStorageMessage = "会話が別の画面で更新されました。入力内容を確認してから開き直してください。" }
        } catch {
            chatDataUnreadable = true
            appState.reportChatStorageFailure(presentError: presentError)
        }
        return false
    }

    private func addSavedRecordToConversation() {
        guard completedDraft != nil else { return }
        self.completedDraft = nil
        persist()
        if !pendingDrafts.isEmpty {
            preparePendingDraft()
            persist()
            showsSummaryReview = true
        }
    }

    private func preparePendingDraft() {
        guard let draft = pendingDrafts.first else { return }
        reflectionSummary = ReflectionSummary(
            id: draft.id,
            happened: draft.evidenceText, insight: "", growthEvidence: draft.evidenceText,
            relatedIsland: draft.domainName, relatedSkill: draft.experienceTitle,
            nextStep: "", usedAI: pendingUsedAI, stableSkill: draft.skillName,
            occurredAt: draft.occurredAt, durationMinutes: draft.durationMinutes,
            proposedDomainID: draft.domainId, proposedSkillID: draft.skillId
        )
    }
}

private struct ReflectionMessageBubble: View {
    @Environment(\.growTheme) private var theme
    let message: ReflectionChatMessage
    var canContinue = false
    var onContinue: () -> Void = {}

    var body: some View {
        if message.role == .savedRecord {
            HStack {
                VStack(alignment: .leading, spacing: 7) {
                    Label("記録しました", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.seaBlue)
                    Text(verbatim: message.text)
                        .textSelection(.enabled)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
                .frame(maxWidth: 286, alignment: .leading)
                .background(theme.adaptiveWhite.opacity(0.80), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).stroke(theme.seaBlue.opacity(0.22)))
                Spacer(minLength: 36)
            }
        } else {
        HStack(alignment: .bottom, spacing: 8) {
            if message.role == .mimo {
                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.seaBlue)
                    .frame(width: 30, height: 30)
                    .background(theme.adaptiveWhite.opacity(0.72), in: Circle())
            } else {
                Spacer(minLength: 56)
            }

            VStack(alignment: .leading, spacing: message.photoCount > 0 ? 7 : 0) {
                if let ids = message.attachmentIDs, !ids.isEmpty {
                    EvidenceAttachments(ids: ids)
                } else if message.photoCount > 0 {
                    Label("写真 \(message.photoCount)枚", systemImage: "photo")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(message.role == .person && !theme.isConstellation ? Color.white.opacity(0.90) : theme.secondaryText)
                }
                Text(verbatim: message.text)
                    .textSelection(.enabled)
                    .font(.system(size: 15, weight: .regular, design: .rounded))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                if canContinue {
                    Button("続きを見る", action: onContinue)
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.seaBlue)
                        .padding(.top, 10)
                }
            }
            .foregroundStyle(message.role == .person && !theme.isConstellation ? Color.white : theme.text)
            .padding(.horizontal, 15)
            .padding(.vertical, 11)
            .background(
                message.role == .person && !theme.isConstellation ? theme.seaBlue : theme.adaptiveWhite.opacity(0.90),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .shadow(color: theme.shadow.opacity(0.18), radius: 6, y: 3)

            if message.role == .mimo {
                Spacer(minLength: 34)
            }
        }
        .frame(maxWidth: .infinity, alignment: message.role == .person ? .trailing : .leading)
        }
    }
}

private struct ReflectionSummaryReview: View {
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    @Environment(\.dismiss) private var dismiss
    @Binding var summary: ReflectionSummary
    let currentDirection: String
    let attachmentIDs: [String]
    let suggestedIsland: String?
    let onUpdate: (ReflectionSummary) -> Void
    let onSaved: (ReflectionSummary, GrowthDraft, GrowthMoment?) -> Void
    @State private var errorMessage: String?
    @State private var isSaving = false
    @State private var selectedAttachmentIDs: Set<String> = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 17) {
                    Text("この内容を記録しますか？")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.text)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("島")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.secondaryText)
                        Menu {
                            ForEach(appState.world.orderedDomains) { domain in
                                Button(domain.name) { summary.relatedIsland = domain.name }
                            }
                        } label: {
                            HStack {
                                Text(summary.relatedIsland.isEmpty ? currentDirection : summary.relatedIsland)
                                Spacer()
                                Image(systemName: "chevron.up.chevron.down")
                            }
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.text)
                            .padding(13)
                            .background(theme.adaptiveWhite.opacity(0.70), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }

                    if let suggestedIsland, !suggestedIsland.isEmpty,
                       !GrowthWorld.matches(suggestedIsland, summary.relatedIsland) {
                        Button {
                            summary.relatedIsland = suggestedIsland
                            summary.proposedSkillID = nil
                        } label: {
                            Label("「\(suggestedIsland)」の島も候補です", systemImage: "arrow.triangle.branch")
                                .font(.caption.weight(.medium)).foregroundStyle(theme.seaBlue)
                        }.buttonStyle(.plain)
                    }

                    summaryField("経験", text: $summary.relatedSkill, minHeight: 52)
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Skill").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(theme.secondaryText)
                        TextField("Skill", text: Binding(get: { summary.stableSkill ?? "" }, set: { summary.stableSkill = $0; summary.proposedSkillID = nil }))
                            .foregroundStyle(theme.text).padding(13)
                            .background(theme.adaptiveWhite.opacity(0.70), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        Menu("既存のSkillから選ぶ") {
                            ForEach(appState.world.skills.filter { skill in appState.world.domain(id: skill.domainId).map { GrowthWorld.matches($0.name, summary.relatedIsland) } ?? false }) { skill in
                                Button(skill.name) { summary.stableSkill = skill.name; summary.proposedSkillID = skill.id }
                            }
                        }.foregroundStyle(theme.seaBlue)
                    }
                    summaryField("詳細", text: $summary.growthEvidence, minHeight: 108)
                    if !attachmentIDs.isEmpty {
                        Text("添付する写真（最大8枚）").font(.caption.weight(.semibold))
                        ForEach(Array(attachmentIDs.enumerated()), id: \.element) { index, id in
                            Toggle("写真 \(index + 1)", isOn: Binding(
                                get: { selectedAttachmentIDs.contains(id) },
                                set: { selected in
                                    if selected && selectedAttachmentIDs.count < 8 { selectedAttachmentIDs.insert(id) }
                                    else if !selected { selectedAttachmentIDs.remove(id) }
                                }
                            )).tint(theme.primary)
                        }
                        EvidenceAttachments(ids: attachmentIDs)
                    }

                    HStack {
                        Text("実施日").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(theme.secondaryText)
                        Spacer()
                        DatePicker("実施日", selection: GrowthRecordFields.date($summary.occurredAt), displayedComponents: .date).labelsHidden()
                    }
                    HStack {
                        Text("行動時間").font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(theme.secondaryText)
                        Spacer()
                        TextField("未設定", text: GrowthRecordFields.durationText($summary.durationMinutes))
                            .keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 70)
                        Text("分").font(.caption)
                    }
                    if isNewSkillProposal(GrowthDraft(domainName: summary.relatedIsland, skillName: summary.stableSkill ?? summary.relatedSkill, evidenceText: summary.growthEvidence), in: appState.world) {
                        Label("新しいスキルとして追加されます", systemImage: "sparkles")
                            .font(.caption.weight(.medium)).foregroundStyle(theme.seaBlue)
                    }

                    Button(action: saveAsEvidence) {
                        Text("この足跡を残す")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(theme.primary, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(isSaving || summary.growthEvidence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    if let errorMessage {
                        Text(verbatim: errorMessage)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.red)
                    }
                }
                .padding(22)
            }
            .background { GrowSeaBackground().ignoresSafeArea() }
            .onAppear { selectedAttachmentIDs = Set(attachmentIDs.prefix(8)) }
            .navigationTitle("振り返りの下書き")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: {
                        onUpdate(summary)
                        dismiss()
                    }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(theme.text)
                            .frame(width: 38, height: 38)
                            .background(theme.adaptiveWhite.opacity(0.62), in: Circle())
                    }
                    .accessibilityLabel("閉じる")
                }
            }
        }
    }

    private func summaryField(_ title: String, text: Binding<String>, minHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.secondaryText)
            TextEditor(text: text)
                .font(.system(size: 15, weight: .regular, design: .rounded))
                .frame(minHeight: minHeight)
                .padding(9)
                .scrollContentBackground(.hidden)
                .background(theme.adaptiveWhite.opacity(0.70), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private func saveAsEvidence() {
        guard !isSaving else { return }
        let evidence = summary.growthEvidence.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !evidence.isEmpty else { return }
        let selectedDomain = appState.world.orderedDomains.first {
            GrowthWorld.matches($0.name, summary.relatedIsland)
        }
        let domainName = summary.relatedIsland.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !domainName.isEmpty else {
            errorMessage = "島を選んでください。"
            return
        }
        let skill = (summary.stableSkill ?? summary.relatedSkill).trimmingCharacters(in: .whitespacesAndNewlines)
        var draft = GrowthDraft(
            id: summary.id,
            domainId: selectedDomain?.id,
            domainName: domainName,
            islandStyle: selectedDomain?.islandStyle ?? .suggested(for: domainName),
            experienceTitle: summary.relatedSkill,
            skillName: skill.isEmpty ? "振り返り" : skill,
            skillId: summary.proposedSkillID,
            evidenceText: evidence,
            occurredAt: summary.occurredAt,
            durationMinutes: summary.durationMinutes
        )
        let chosen = attachmentIDs.filter { selectedAttachmentIDs.contains($0) }
        draft.attachmentIDs = chosen.isEmpty ? nil : chosen
        draft.photoCount = chosen.count
        isSaving = true
        do {
            let moment = try GrowthRecordCommit.save(draft, in: appState)
            onSaved(summary, draft, moment)
            dismiss()
        } catch let error as WorldError {
            isSaving = false
            errorMessage = L10n.string(error.messageKey)
        } catch {
            isSaving = false
            errorMessage = "記録を保存できませんでした。"
        }
    }
}
