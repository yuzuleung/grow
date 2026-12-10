import PhotosUI
import SwiftUI
import UIKit

/// The first encounter of the day is intentionally only a gentle intention.
/// Recording stays a separate, later choice so opening Grow never begins with
/// a form.
struct FirstPromptModal: View {
    @Environment(\.growTheme) private var theme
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
                    .foregroundStyle(theme.text.opacity(0.80))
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
                    .background(theme.primary, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(26)
        .frame(maxWidth: 420)
        .background(theme.adaptiveWhite.opacity(0.86), in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).stroke(Color.white.opacity(0.88), lineWidth: 1.2))
        .shadow(color: theme.primary.opacity(0.16), radius: 24, y: 12)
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
                            .foregroundStyle(theme.secondaryText)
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
                                .foregroundStyle(speechController.isRecording ? Color.red : theme.seaBlue)
                                .frame(width: 104, height: 104)
                                .background(
                                    Circle()
                                        .fill(theme.softBlue.opacity(0.96))
                                        .overlay(Circle().stroke(speechController.isRecording ? Color.red.opacity(0.66) : theme.seaBlue.opacity(0.34), lineWidth: speechController.isRecording ? 3 : 1.5))
                                        .overlay(
                                            Circle()
                                                .fill(theme.seaBlue.opacity(0.10))
                                                .padding(9)
                                        )
                                )
                                .shadow(color: theme.seaBlue.opacity(0.16), radius: 16, y: 8)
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
                            .foregroundStyle(speechController.isRecording ? Color.red.opacity(0.82) : theme.secondaryText)
                    }

                    ZStack(alignment: .topLeading) {
                        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Text(verbatim: islandGuidance.placeholder)
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.secondaryText.opacity(0.72))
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
                    .background(theme.adaptiveWhite.opacity(0.62), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color.white.opacity(0.72)))
                    .overlay(alignment: .bottomTrailing) {
                        if !speechController.isRecording && !speechController.isPreparing && !speechController.isTranscribing {
                            PhotosPicker(selection: $selectedPhotos, maxSelectionCount: 8, matching: .images) {
                                Image(systemName: "photo")
                                    .font(.system(size: 19, weight: .semibold))
                                    .foregroundStyle(theme.seaBlue)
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
                                            .foregroundStyle(theme.text.opacity(0.76))
                                            .background(theme.adaptiveWhite, in: Circle())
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
                        .background(theme.primary, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled((text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && photoData.isEmpty) || speechController.isRecording || speechController.isPreparing || speechController.isTranscribing)
                .opacity(speechController.isRecording || speechController.isPreparing || speechController.isTranscribing ? 0 : 1)

                Button {
                    showsReflectionChat = true
                } label: {
                    Label("Mimoと話す", systemImage: "sparkles")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.seaBlue)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(theme.adaptiveWhite.opacity(0.84), in: Capsule())
                        .overlay(Capsule().stroke(theme.seaBlue.opacity(0.18)))
                }
                .buttonStyle(.plain)

                Button("あとで") { dismissLater() }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(theme.secondaryText)
                    .frame(maxWidth: .infinity)

            case .organizing:
                VStack(spacing: 16) {
                    ProgressView()
                    Text("AIが記録を整理しています…")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.secondaryText)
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
        .shadow(color: theme.shadow.opacity(stage == .saved ? 0 : 1.5), radius: 28, y: 14)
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
            .foregroundStyle(theme.text.opacity(0.76))
            .frame(width: 50, height: 50)
            .background(theme.adaptiveWhite.opacity(0.58), in: Circle())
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
                            DatePicker("実施日", selection: GrowthRecordFields.date($draft.occurredAt), displayedComponents: .date)
                                .labelsHidden()
                        }
                        HStack {
                            Text("行動時間").font(.caption.weight(.semibold))
                            Spacer()
                            TextField("未設定", text: GrowthRecordFields.durationText($draft.durationMinutes))
                                .keyboardType(.numberPad).focused($inputFocus, equals: .duration).multilineTextAlignment(.trailing).frame(width: 70)
                            Text("分").font(.caption)
                        }
                    }
                    .padding(12)
                    .background(theme.adaptiveWhite.opacity(0.72), in: RoundedRectangle(cornerRadius: 16))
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
                                .font(.caption.weight(.medium)).foregroundStyle(theme.seaBlue)
                        }.buttonStyle(.plain)
                    }
                    if isNewSkillProposal(draft, in: appState.world) { proposalNotice("新しいスキルとして追加されます", icon: "sparkles") }
                    if let errorMessage { Text(verbatim: errorMessage).font(.caption).foregroundStyle(.red) }
                }
                .foregroundStyle(theme.text)
            }
            .frame(maxHeight: modalKeyboardVisible ? 130 : 360)
            .scrollDismissesKeyboard(.interactively)
            Button(action: saveSelectedDrafts) {
                Text("この足跡を残す")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(theme.primary, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(selectedCandidateIDs.isEmpty)
            Button {
                editingField = nil
                if entryMode == .prepared { dismissLater() } else { stage = .capture }
            } label: {
                Label("元の入力に戻る", systemImage: "arrow.left")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.text)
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
                    .foregroundStyle(theme.secondaryText)
                Spacer()
                Button {
                    dismissKeyboard()
                    editingField = editingField == field ? nil : field
                } label: {
                    Image(systemName: editingField == field ? "checkmark.circle.fill" : "pencil.circle.fill")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(theme.seaBlue)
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
                    }.foregroundStyle(theme.seaBlue)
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
        .foregroundStyle(theme.text)
        .padding(12)
        .background(theme.adaptiveWhite.opacity(0.72), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(theme.line))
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
                .foregroundStyle(theme.text)
                .padding(12)
                .background(theme.adaptiveWhite.opacity(0.74), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            if isCreatingNewIsland {
                TextField("新しい島の名前", text: $draft.domainName)
                    .focused($inputFocus, equals: .island)
                    .lineLimit(1...2)
                    .padding(12)
                    .background(theme.adaptiveWhite.opacity(0.74), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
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
                        .foregroundStyle(theme.secondaryText)
                    Spacer()
                    Button { moveCandidate(by: 1) } label: {
                        Image(systemName: "chevron.right").frame(width: 44, height: 44).contentShape(Rectangle())
                    }
                        .accessibilityLabel("次の候補")
                        .disabled(candidateIndex == candidates.count - 1)
                }
                .foregroundStyle(theme.seaBlue)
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
                Button("あとで") { dismissLater() }.foregroundStyle(theme.secondaryText)
            } else {
            Text(followUpQuestion.isEmpty ? "今は記録にする内容を決めなくても大丈夫です。" : followUpQuestion)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
            if !followUpQuestion.isEmpty {
                TextField("補足を入力", text: $followUpAnswer, axis: .vertical)
                    .focused($inputFocus, equals: .followUp)
                    .lineLimit(2...4)
                    .padding(12)
                    .background(theme.adaptiveWhite.opacity(0.85), in: RoundedRectangle(cornerRadius: 12))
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
                    .foregroundStyle(theme.secondaryText)
            }
            if !nonGrowthNextStep.isEmpty {
                Text(nonGrowthNextStep)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.seaBlue)
            }
            if !followUpQuestion.isEmpty { Button("手動で記録する") { prepareManualDraft() } }
            Button("あとで") { dismissLater() }
                .foregroundStyle(theme.secondaryText)
            }
        }
        .foregroundStyle(theme.text)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func proposalNotice(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundStyle(theme.seaBlue)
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
                if let moment = try GrowthRecordCommit.save(candidateDraft, in: appState) {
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

