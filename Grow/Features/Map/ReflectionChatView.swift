import PhotosUI
import SwiftUI
import UIKit

/// A locally stored line in Mimo's daily reflection.  It deliberately lives
/// outside `GrowthWorld`: a conversation is private until its owner chooses
/// to turn part of it into Growth Evidence.
struct ReflectionChatMessage: Identifiable, Codable, Equatable {
    enum Role: String, Codable {
        case person
        case mimo
        case savedRecord
    }

    var id: String = UUID().uuidString
    var role: Role
    var text: String
    var photoCount: Int = 0
    var createdAt: Date = .now
}

private struct ReflectionChatDay: Codable, Identifiable {
    var id: String { dayKey }
    var dayKey: String
    var messages: [ReflectionChatMessage]
    var summary: ReflectionSummary?
    var updatedAt: Date
}

private enum ReflectionChatStore {
    private static let storageKey = "grow.reflection.chat.days.v1"

    static func dayKey(for date: Date = .now) -> String {
        let formatter = DateFormatter()
        formatter.calendar = .current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    static func load(dayKey: String) -> ReflectionChatDay {
        all().first { $0.dayKey == dayKey }
            ?? ReflectionChatDay(dayKey: dayKey, messages: [], summary: nil, updatedAt: .now)
    }

    static func save(_ day: ReflectionChatDay) {
        var days = all()
        days.removeAll { $0.dayKey == day.dayKey }
        days.append(day)
        days.sort { $0.dayKey > $1.dayKey }
        guard let data = try? JSONEncoder().encode(days) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    static func all() -> [ReflectionChatDay] {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let days = try? JSONDecoder().decode([ReflectionChatDay].self, from: data) else {
            return []
        }
        return days.sorted { $0.dayKey > $1.dayKey }
    }

    static func latestSummary(excluding dayKey: String) -> ReflectionSummary? {
        all()
            .filter { $0.dayKey != dayKey }
            .compactMap(\.summary)
            .sorted { $0.createdAt > $1.createdAt }
            .first
    }

    static func displayDate(for dayKey: String) -> String {
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: dayKey) else { return dayKey }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "M月d日"
        return formatter.string(from: date)
    }
}

struct ReflectionChatView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Environment(\.dismiss) private var dismiss

    let preferredDomainID: String?

    @State private var dayKey = ReflectionChatStore.dayKey()
    @State private var messages: [ReflectionChatMessage] = []
    @State private var reflectionSummary: ReflectionSummary?
    @State private var composer = ""
    @State private var isReplying = false
    @State private var isSummarizing = false
    @State private var showsSummaryReview = false
    @State private var isVoiceCaptureActive = false
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var photoData: [Data] = []
    @State private var completedDraft: GrowthDraft?
    @State private var completionStartProgress = 0.0
    @State private var showsRecordCompletion = false
    @StateObject private var speechController = AddGrowthSpeechController()

    init(preferredDomainID: String? = nil) {
        self.preferredDomainID = preferredDomainID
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
        messagesForCurrentReflection.contains { $0.role == .person }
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

    private var history: [ReflectionChatDay] { ReflectionChatStore.all() }

    var body: some View {
        NavigationStack {
            ZStack {
                GrowSeaBackground()
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    if !isToday {
                        Text("\(ReflectionChatStore.displayDate(for: dayKey))の振り返り")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(GrowColors.secondaryText)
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
                            .foregroundStyle(GrowColors.text)
                            .frame(width: 38, height: 38)
                            .background(Color.white.opacity(0.62), in: Circle())
                    }
                    .accessibilityLabel("閉じる")
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    if history.count > 1 {
                        Menu {
                            ForEach(history) { day in
                                Button(ReflectionChatStore.displayDate(for: day.dayKey)) {
                                    select(day)
                                }
                            }
                        } label: {
                            Image(systemName: "clock.arrow.circlepath")
                        }
                        .accessibilityLabel("過去の振り返り")
                    }

                }
            }
            .task { loadCurrentDayIfNeeded() }
            .onChange(of: appState.morningSuggestion) { _, _ in
                refreshUnusedWelcome()
            }
            .onChange(of: speechController.transcript) { _, transcript in
                let spoken = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
                guard isVoiceCaptureActive, !spoken.isEmpty else { return }
                isVoiceCaptureActive = false
                composer = spoken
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
            .onDisappear { speechController.cancelRecording() }
            .sheet(isPresented: $showsSummaryReview) {
                if reflectionSummary != nil {
                    ReflectionSummaryReview(
                        summary: Binding(
                            get: {
                                self.reflectionSummary ?? ReflectionSummary(
                                    happened: "",
                                    insight: "",
                                    growthEvidence: "",
                                    relatedIsland: "",
                                    relatedSkill: "",
                                    nextStep: "",
                                    usedAI: false
                                )
                            },
                            set: { self.reflectionSummary = $0 }
                        ),
                        currentDirection: currentDirection,
                        onUpdate: { updated in
                            reflectionSummary = updated
                            persist()
                        },
                        onSaved: { updated, draft, energyStartProgress in
                            reflectionSummary = updated
                            completedDraft = draft
                            completionStartProgress = energyStartProgress
                            showsRecordCompletion = true
                        }
                    )
                    .environmentObject(appState)
                    .presentationDetents([.large])
                }
            }
            .fullScreenCover(isPresented: $showsRecordCompletion, onDismiss: addSavedRecordToConversation) {
                if let completedDraft {
                    ReflectionRecordCompletionView(
                        draft: completedDraft,
                        startProgress: completionStartProgress,
                        onDone: { showsRecordCompletion = false }
                    )
                    .environmentObject(appState)
                }
            }
        }
    }

    private var conversation: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 14) {
                    ForEach(messages) { message in
                        ReflectionMessageBubble(message: message)
                            .id(message.id)
                    }
                    if isReplying {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Mimoが考えています…")
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundStyle(GrowColors.secondaryText)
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
        VStack(spacing: 8) {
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
                .foregroundStyle(hasNewConversationToSummarize ? GrowColors.seaBlue : GrowColors.secondaryText.opacity(0.62))
                .frame(maxWidth: .infinity, minHeight: 38)
                .background(Color.white.opacity(0.58), in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(isSummarizing || !hasNewConversationToSummarize)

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
                                            .foregroundStyle(GrowColors.text)
                                            .background(Color.white, in: Circle())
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

            if speechController.isRecording || speechController.isPreparing || speechController.isTranscribing,
               let message = speechController.statusMessage {
                Text(verbatim: message)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(speechController.isRecording ? .red : GrowColors.secondaryText)
            }

            HStack(alignment: .bottom, spacing: 9) {
                Button(action: toggleVoice) {
                    Image(systemName: speechController.isRecording ? "stop.fill" : "mic.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(speechController.isRecording ? Color.red : GrowColors.seaBlue)
                        .frame(width: 42, height: 42)
                        .background(Color.white.opacity(0.68), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(isReplying || speechController.isPreparing || speechController.isTranscribing)
                .accessibilityLabel(speechController.isRecording ? "録音を止める" : "声で話す")

                PhotosPicker(selection: $selectedPhotos, maxSelectionCount: 8, matching: .images) {
                    Image(systemName: "photo")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(GrowColors.seaBlue)
                        .frame(width: 42, height: 42)
                        .background(Color.white.opacity(0.68), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("写真を追加")

                TextField("Mimoに話しかける…", text: $composer, axis: .vertical)
                    .lineLimit(1...4)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(Color.white.opacity(0.78), in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                Button(action: send) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(canSend ? GrowColors.seaBlue : GrowColors.seaBlue.opacity(0.34), in: Circle())
                }
                .buttonStyle(.plain)
                .disabled(!canSend || isReplying)
                .accessibilityLabel("送信")
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    private var canSend: Bool {
        !composer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !photoData.isEmpty
    }

    private func loadCurrentDayIfNeeded() {
        let stored = ReflectionChatStore.load(dayKey: dayKey)
        messages = stored.messages
        reflectionSummary = stored.summary
        if isToday, messages.isEmpty {
            messages = [ReflectionChatMessage(role: .mimo, text: welcomeMessage())]
            persist()
        } else {
            refreshUnusedWelcome()
        }
    }

    private func select(_ day: ReflectionChatDay) {
        dayKey = day.dayKey
        messages = day.messages
        reflectionSummary = day.summary
    }

    private func welcomeMessage() -> String {
        Calendar.current.component(.hour, from: .now) < 12
            ? appState.morningSuggestion.morningChat
            : appState.morningSuggestion.afternoonChat
    }

    private func refreshUnusedWelcome() {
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
        let outgoing = typedText.isEmpty && !photoData.isEmpty ? "写真を\(photoData.count)枚追加しました。" : typedText
        guard !outgoing.isEmpty, !isReplying else { return }
        composer = ""
        let sentPhotoCount = photoData.count
        photoData = []
        selectedPhotos = []
        messages.append(ReflectionChatMessage(role: .person, text: outgoing, photoCount: sentPhotoCount))
        persist()
        isReplying = true

        // A saved record closes the previous topic.  Mimo may see only the
        // unsaved turns that began after that boundary, never the transcript
        // or summary that was already turned into a Growth Evidence.
        let context = messagesForCurrentReflection.suffix(6).map { message in
            "\(message.role == .person ? "本人" : "Mimo"): \(message.text)"
        }
        let profile = appState.profile
        let direction = currentDirection
        Task {
            let reply = await GrowthOrganizer.replyToReflectionMessage(
                outgoing,
                profile: profile,
                currentDirection: direction,
                recentConversation: context
            )
            guard !Task.isCancelled else { return }
            await MainActor.run {
                messages.append(ReflectionChatMessage(role: .mimo, text: reply))
                isReplying = false
                persist()
            }
        }
    }

    private func summarize() {
        guard hasNewConversationToSummarize, !isSummarizing else { return }
        isSummarizing = true
        let currentMessages = messagesForCurrentReflection
        let profile = appState.profile
        let world = appState.world
        let direction = currentDirection
        Task {
            let result = await GrowthOrganizer.summarizeReflection(
                messages: currentMessages,
                profile: profile,
                currentDirection: direction,
                world: world
            )
            guard !Task.isCancelled else { return }
            await MainActor.run {
                reflectionSummary = result
                isSummarizing = false
                persist()
                showsSummaryReview = true
            }
        }
    }

    private func persist() {
        ReflectionChatStore.save(
            ReflectionChatDay(
                dayKey: dayKey,
                messages: messages,
                summary: reflectionSummary,
                updatedAt: .now
            )
        )
    }

    private func addSavedRecordToConversation() {
        guard let completedDraft else { return }
        messages.append(
            ReflectionChatMessage(
                role: .savedRecord,
                text: "島：\(completedDraft.domainName)\n経験：\(completedDraft.skillName)\n詳細：\(completedDraft.evidenceText)"
            )
        )
        self.completedDraft = nil
        persist()
    }
}

private struct ReflectionMessageBubble: View {
    let message: ReflectionChatMessage

    var body: some View {
        if message.role == .savedRecord {
            HStack {
                VStack(alignment: .leading, spacing: 7) {
                    Label("記録しました", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(GrowColors.seaBlue)
                    Text(verbatim: message.text)
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(GrowColors.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
                .frame(maxWidth: 286, alignment: .leading)
                .background(Color.white.opacity(0.80), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).stroke(GrowColors.seaBlue.opacity(0.22)))
                Spacer(minLength: 36)
            }
        } else {
        HStack(alignment: .bottom, spacing: 8) {
            if message.role == .mimo {
                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(GrowColors.seaBlue)
                    .frame(width: 30, height: 30)
                    .background(Color.white.opacity(0.72), in: Circle())
            } else {
                Spacer(minLength: 56)
            }

            VStack(alignment: .leading, spacing: message.photoCount > 0 ? 7 : 0) {
                if message.photoCount > 0 {
                    Label("写真 \(message.photoCount)枚", systemImage: "photo")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(message.role == .person ? Color.white.opacity(0.90) : GrowColors.secondaryText)
                }
                Text(verbatim: message.text)
                    .font(.system(size: 15, weight: .regular, design: .rounded))
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(message.role == .person ? Color.white : GrowColors.text)
            .padding(.horizontal, 15)
            .padding(.vertical, 11)
            .background(
                message.role == .person ? GrowColors.seaBlue : Color.white.opacity(0.76),
                in: RoundedRectangle(cornerRadius: 20, style: .continuous)
            )
            .shadow(color: GrowColors.shadow.opacity(0.18), radius: 6, y: 3)

            if message.role == .mimo {
                Spacer(minLength: 34)
            }
        }
        .frame(maxWidth: .infinity, alignment: message.role == .person ? .trailing : .leading)
        }
    }
}

private struct ReflectionSummaryReview: View {
    @EnvironmentObject private var appState: GrowAppState
    @Environment(\.dismiss) private var dismiss
    @Binding var summary: ReflectionSummary
    let currentDirection: String
    let onUpdate: (ReflectionSummary) -> Void
    let onSaved: (ReflectionSummary, GrowthDraft, Double) -> Void
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 17) {
                    Text("この内容を記録しますか？")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(GrowColors.text)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("島")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(GrowColors.secondaryText)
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
                            .foregroundStyle(GrowColors.text)
                            .padding(13)
                            .background(Color.white.opacity(0.70), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }

                    summaryField("経験", text: $summary.relatedSkill, minHeight: 52)
                    summaryField("詳細", text: $summary.growthEvidence, minHeight: 108)

                    Button(action: saveAsEvidence) {
                        Text("記録")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(GrowColors.seaBlue, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(summary.growthEvidence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    if let errorMessage {
                        Text(verbatim: errorMessage)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.red)
                    }
                }
                .padding(22)
            }
            .background { GrowSeaBackground().ignoresSafeArea() }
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
                            .foregroundStyle(GrowColors.text)
                            .frame(width: 38, height: 38)
                            .background(Color.white.opacity(0.62), in: Circle())
                    }
                    .accessibilityLabel("閉じる")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("記録", action: saveAsEvidence)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .disabled(summary.growthEvidence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func summaryField(_ title: String, text: Binding<String>, minHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.secondaryText)
            TextEditor(text: text)
                .font(.system(size: 15, weight: .regular, design: .rounded))
                .frame(minHeight: minHeight)
                .padding(9)
                .scrollContentBackground(.hidden)
                .background(Color.white.opacity(0.70), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private func saveAsEvidence() {
        let evidence = summary.growthEvidence.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !evidence.isEmpty else { return }
        let selectedDomain = appState.world.orderedDomains.first {
            GrowthWorld.matches($0.name, summary.relatedIsland)
        } ?? appState.world.orderedDomains.first
        guard let domain = selectedDomain else {
            errorMessage = "先に島を一つ作ってから、記録してみましょう。"
            return
        }
        let skill = summary.relatedSkill.trimmingCharacters(in: .whitespacesAndNewlines)
        let draft = GrowthDraft(
            domainId: domain.id,
            domainName: domain.name,
            islandStyle: domain.islandStyle,
            skillName: skill.isEmpty ? "振り返り" : skill,
            evidenceText: evidence
        )
        let energyBeforeSave = appState.world.energyState(for: domain.id)
        do {
            try appState.confirm(draft)
            let savedEnergy = appState.world.energyState(for: domain.id)
            let energyStartProgress: Double
            if savedEnergy.progress >= energyBeforeSave.progress {
                energyStartProgress = energyBeforeSave.progress
            } else {
                energyStartProgress = savedEnergy.progressBeforeAdding(
                    GrowthEvidence.defaultEnergy(
                        photoCount: draft.photoCount,
                        isNewSkill: true
                    )
                )
            }
            onSaved(summary, draft, energyStartProgress)
            dismiss()
        } catch let error as WorldError {
            errorMessage = L10n.string(error.messageKey)
        } catch {
            errorMessage = "記録を保存できませんでした。"
        }
    }
}

/// The same quiet completion moment used after a Quick Record.  A reflection
/// only becomes part of the conversation after this confirmation is shown.
private struct ReflectionRecordCompletionView: View {
    @EnvironmentObject private var appState: GrowAppState
    let draft: GrowthDraft
    let startProgress: Double
    let onDone: () -> Void

    private var domain: GrowthDomain? {
        if let domainID = draft.domainId, let domain = appState.world.domain(id: domainID) {
            return domain
        }
        return appState.world.orderedDomains.first { GrowthWorld.matches($0.name, draft.domainName) }
    }

    private var energy: IslandEnergyState? {
        domain.map { appState.world.energyState(for: $0.id) }
    }

    var body: some View {
        ZStack {
            GrowSeaBackground()
                .ignoresSafeArea()

            VStack(spacing: 12) {
                if let domain {
                    BundlePNGImage(name: domain.islandStyle.imageName)
                        .scaledToFit()
                        .frame(height: 154)
                        .shadow(color: GrowColors.primary.opacity(0.24), radius: 17, y: 8)
                }

                Text("「\(draft.skillName)」が、この島の新しい力になりました。")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.secondaryText)
                    .multilineTextAlignment(.center)

                if let energy {
                    GrowthEnergyBar(
                        state: energy,
                        animatesOnAppear: true,
                        startingProgress: startProgress
                    )
                    .padding(.horizontal, 12)
                }

                Button(action: onDone) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 42, height: 42)
                        .background(GrowColors.primary, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("会話に戻る")
            }
            .padding(22)
            .frame(maxWidth: 360, minHeight: 250)
            .background {
                BundlePNGImage(name: "growth_home_sea_bg")
                    .scaledToFill()
                    .overlay(Color.white.opacity(0.25))
            }
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Color.white.opacity(0.92), lineWidth: 1))
            .shadow(color: GrowColors.shadow.opacity(1.5), radius: 28, y: 14)
            .padding(24)
        }
    }
}
