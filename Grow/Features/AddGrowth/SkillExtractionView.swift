import SwiftUI
import UIKit

struct SkillExtractionView: View {
    private enum EditableCandidateField: Hashable {
        case island
        case experience
        case skill
        case detail
    }

    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    let inputText: String
    var domainID: String?
    var manualMode: Bool = false
    var photoData: [Data]
    @State private var draft: GrowthDraft
    @State private var candidates: [OrganizedGrowthCandidate] = []
    @State private var candidateIndex = 0
    @State private var selectedCandidateIDs: Set<String> = []
    @State private var followUpQuestion = ""
    @State private var followUpAnswer = ""
    @State private var workingInput: String
    @State private var nonGrowthReflection = ""
    @State private var nonGrowthNextStep = ""
    @State private var isWorking: Bool
    @State private var editingField: EditableCandidateField?
    @State private var usedFallback: Bool
    @State private var errorMessage: String?
    @State private var confirmed = false
    @State private var savedMoments: [GrowthMoment] = []
    @State private var showsGrowthMoment = false
    @State private var aiFailure: AIOutcome?
    @State private var retryVersion = 0

    init(
        path: Binding<[GrowRoute]>,
        inputText: String,
        domainID: String? = nil,
        manualMode: Bool = false,
        photoData: [Data] = []
    ) {
        self._path = path
        self.inputText = inputText
        self.domainID = domainID
        self.manualMode = manualMode
        self.photoData = photoData
        self._draft = State(initialValue: GrowthDraft(evidenceText: inputText, photoCount: photoData.count))
        self._workingInput = State(initialValue: inputText)
        self._isWorking = State(initialValue: !manualMode)
        self._editingField = State(initialValue: manualMode ? .experience : nil)
        self._usedFallback = State(initialValue: false)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(manualMode ? "手動で記録" : L10n.string(isWorking ? "phase1.ai.working" : "phase1.ai.review"))
                    .font(.system(size: 28, weight: .semibold))
                if isWorking {
                    Text(verbatim: workingInput)
                        .font(.subheadline).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !photoData.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Array(photoData.enumerated()), id: \.offset) { _, data in
                                if let image = UIImage(data: data) {
                                    Image(uiImage: image)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 86, height: 86)
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                        .accessibilityLabel(L10n.string("phase1.photo.selected"))
                                }
                            }
                        }
                    }
                }
                if isWorking {
                    ProgressView().frame(maxWidth: .infinity).padding(32)
                    Button(L10n.string("phase1.back")) {
                        if !path.isEmpty { path.removeLast() }
                    }
                    .foregroundStyle(.secondary)
                } else {
                    if usedFallback {
                        Text(L10n.key("phase1.ai.unavailable"))
                            .font(.subheadline).foregroundStyle(.secondary)
                    }
                    if candidates.isEmpty && !manualMode {
                        if aiFailure != nil {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("AIで整理できませんでした。入力内容は残っています。")
                                Button("もう一度試す") { aiFailure = nil; isWorking = true; retryVersion += 1 }
                                Button("手動で記録する") {
                                    if GrowthOrganizeRules.needsExactPastDate(workingInput) {
                                        aiFailure = nil
                                        followUpQuestion = "先週の何曜日に行いましたか？"
                                        return
                                    }
                                    AIExecution(.quickRecord).finish(.skipped, fallback: true, reason: .manualSelected)
                                    path.append(.extraction(workingInput, domainID, true, photoData))
                                }
                            }
                        } else { guidance }
                    } else {
                        summary
                    }
                    if let errorMessage { Text(errorMessage).foregroundStyle(.red).font(.subheadline) }
                    if draft.domainId == nil && appState.world.domains.count >= GrowthWorld.islandLimit {
                        Text(L10n.key("phase1.error.islandLimit")).font(.subheadline)
                    }
                    if !candidates.isEmpty || manualMode {
                        GrowButton(titleKey: "この足跡を残す", icon: "checkmark", isVerbatim: true) {
                            saveSelectedCandidates()
                        }
                        .disabled(!canConfirm || confirmed)
                    }
                    HStack {
                        Spacer(minLength: 0)
                        Button {
                            if !path.isEmpty { path.removeLast() }
                        } label: {
                            Label(L10n.string("phase1.back"), systemImage: "arrow.left")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(minHeight: 44)
                }
            }
            .padding(22)
        }
        .foregroundStyle(GrowColors.text)
        .background { GrowSeaBackground() }
        .fullScreenCover(isPresented: $showsGrowthMoment) {
            if let moment = savedMoments.first {
                GrowthMomentOverlay(moment: moment) {
                    savedMoments.removeFirst()
                    if savedMoments.isEmpty { showsGrowthMoment = false; path.removeAll() }
                }
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .task(id: retryVersion) {
            if manualMode {
                prepareManualDraft()
                return
            }
            guard isWorking else { return }
            let result = await GrowthOrganizer.organize(
                text: workingInput,
                domainID: domainID,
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
            selectedCandidateIDs = Set(candidates.map(\.id))
            if let first = candidates.first { draft = first.draft }
            followUpQuestion = result.followUpQuestion
            nonGrowthReflection = result.reflection
            nonGrowthNextStep = result.nextStep
            usedFallback = result.isFallback
            aiFailure = result.failure
            editingField = nil
            isWorking = false
        }
        .scrollDismissesKeyboard(.interactively)
    }

    private func prepareManualDraft() {
        if draft.evidenceText.isEmpty { draft.evidenceText = inputText }
        draft.occurredAt = GrowthOrganizeRules.occurrence(in: inputText)
        draft.durationMinutes = GrowthOrganizeRules.duration(in: inputText)
        if let domainID, let domain = appState.world.domain(id: domainID) {
            draft.domainId = domain.id
            draft.domainName = domain.name
            draft.islandStyle = domain.islandStyle
        }
        if draft.experienceTitle.isEmpty { draft.experienceTitle = draft.skillName }
        let candidate = OrganizedGrowthCandidate(
            draft: draft,
            isGrowthCandidate: true,
            growthTypes: [],
            suggestedIsland: draft.domainName,
            suggestedSkill: draft.skillName,
            isNewIsland: false,
            newIslandName: draft.domainName,
            isNewSkill: false,
            newSkillName: draft.skillName,
            durationMinutes: nil,
            confidence: 1,
            followUpQuestion: "",
            reflection: "",
            nextStep: ""
        )
        candidates = [candidate]
        selectedCandidateIDs = [candidate.id]
    }

    private var canConfirm: Bool {
        !selectedCandidateIDs.isEmpty &&
        !draft.experienceTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !draft.skillName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !draft.evidenceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        (draft.domainId != nil || (!draft.domainName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
            (appState.world.domains.count < GrowthWorld.islandLimit || appState.world.domains.contains { GrowthWorld.matches($0.name, draft.domainName) })))
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .foregroundStyle(GrowColors.seaBlue)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(GrowColors.softBlue.opacity(0.72)))
                Text(manualMode ? "手動で記録" : "AIからの候補")
                    .font(.title3.weight(.semibold))
            }
            candidateNavigation
            candidateRow(.island, label: "島", value: draft.domainName)
            candidateRow(.experience, label: "経験", value: draft.experienceTitle)
            candidateRow(.skill, label: "Skill", value: draft.skillName)
            candidateRow(.detail, label: "詳細", value: draft.evidenceText)
            HStack {
                Text("実施日").font(.caption.weight(.semibold))
                Spacer()
                DatePicker("実施日", selection: Binding(get: { draft.occurredAt ?? Date() }, set: { draft.occurredAt = $0 }), displayedComponents: .date).labelsHidden()
            }
            HStack {
                Text("行動時間").font(.caption.weight(.semibold))
                Spacer()
                TextField("未設定", text: Binding(get: { draft.durationMinutes.map(String.init) ?? "" }, set: { draft.durationMinutes = Int($0).flatMap { $0 > 0 ? $0 : nil } }))
                    .keyboardType(.numberPad).multilineTextAlignment(.trailing).frame(width: 70)
                Text("分").font(.caption)
            }
            if let notice = currentCandidate?.newIslandNotice {
                proposalNotice(notice, icon: "plus.circle.fill")
            }
            if isNewSkillProposal(draft, in: appState.world) {
                proposalNotice("新しいスキルとして追加されます", icon: "sparkles")
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GrowColors.adaptiveWhite.opacity(0.86), in: RoundedRectangle(cornerRadius: 8))
    }

    @ViewBuilder
    private func candidateRow(_ field: EditableCandidateField, label: String, value: String) -> some View {
        if editingField == field {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(verbatim: label)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 8)
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) { editingField = nil }
                    } label: {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 21, weight: .semibold))
                            .foregroundStyle(GrowColors.primary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(label)の編集を完了")
                }

                switch field {
                case .island:
                    islandInlineEditor
                case .experience:
                    TextField("経験", text: $draft.experienceTitle, axis: .vertical)
                        .lineLimit(1...3)
                        .padding(12)
                        .background(GrowColors.adaptiveWhite.opacity(0.82), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                case .skill:
                    TextField("Skill", text: $draft.skillName, axis: .vertical)
                        .lineLimit(1...3)
                        .padding(12)
                        .background(GrowColors.adaptiveWhite.opacity(0.82), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    Menu("既存のSkillから選ぶ") {
                        ForEach(appState.world.skills.filter { $0.domainId == draft.domainId }) { skill in
                            Button(skill.name) { draft.skillName = skill.name; draft.skillId = skill.id }
                        }
                    }.foregroundStyle(GrowColors.seaBlue)
                case .detail:
                    TextEditor(text: $draft.evidenceText)
                        .frame(minHeight: 96)
                        .padding(8)
                        .scrollContentBackground(.hidden)
                        .background(GrowColors.adaptiveWhite.opacity(0.82), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .padding(12)
            .background(GrowColors.softBlue.opacity(0.24), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(GrowColors.seaBlue.opacity(0.30)))
            .transition(.opacity.combined(with: .scale(scale: 0.98, anchor: .top)))
        } else {
            GrowthSummaryRow(label: label, value: value) {
                withAnimation(.easeInOut(duration: 0.18)) { editingField = field }
            }
        }
    }

    private var islandInlineEditor: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker(L10n.string("phase1.island"), selection: $draft.domainId) {
                Text(L10n.key("phase1.island.new")).tag(nil as String?)
                ForEach(appState.world.orderedDomains) { domain in
                    Text(verbatim: domain.name).tag(Optional(domain.id))
                }
            }
            .pickerStyle(.menu)
            .onChange(of: draft.domainId) { _, id in
                if let id, let domain = appState.world.domain(id: id) {
                    draft.domainName = domain.name
                    draft.islandStyle = domain.islandStyle
                }
            }
            if draft.domainId == nil {
                inlineTextField("島の名前", text: $draft.domainName)
                    .onChange(of: draft.domainName) { _, name in draft.islandStyle = .suggested(for: name) }
                Picker(L10n.string("phase1.island.appearance"), selection: $draft.islandStyle) {
                    ForEach(IslandStyle.allCases) { style in Text(L10n.key(style.titleKey)).tag(style) }
                }
                .pickerStyle(.menu)
            }
        }
    }

    private func inlineTextField(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text, axis: .vertical)
            .lineLimit(1...3)
            .padding(12)
            .background(GrowColors.adaptiveWhite.opacity(0.82), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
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
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(GrowColors.secondaryText)
                    Spacer()
                    Button { moveCandidate(by: 1) } label: { Image(systemName: "chevron.right") }
                        .disabled(candidateIndex == candidates.count - 1)
                }
                .foregroundStyle(GrowColors.seaBlue)
            }
        }
    }

    private var guidance: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(followUpQuestion.isEmpty ? "今は記録にする内容を決めなくても大丈夫です。" : followUpQuestion)
                .font(.title3.weight(.semibold))
            if !followUpQuestion.isEmpty {
                TextField("補足を入力", text: $followUpAnswer, axis: .vertical)
                    .lineLimit(2...4)
                    .textFieldStyle(.roundedBorder)
                Button("補足して整理する") {
                    let answer = followUpAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !answer.isEmpty else { return }
                    workingInput += "\n" + answer
                    followUpAnswer = ""
                    isWorking = true
                    retryVersion += 1
                }
                .disabled(followUpAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            if !nonGrowthReflection.isEmpty { Text(nonGrowthReflection) }
            if !nonGrowthNextStep.isEmpty {
                Text(nonGrowthNextStep)
                    .foregroundStyle(GrowColors.secondaryText)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GrowColors.adaptiveWhite.opacity(0.86), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func proposalNotice(_ text: String, icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.caption.weight(.medium))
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

    private func saveSelectedCandidates() {
        syncCurrentCandidate()
        let drafts = candidates.filter { selectedCandidateIDs.contains($0.id) }.map(\.draft)
        guard !drafts.isEmpty else { return }
        do {
            for draft in drafts {
                let before = appState.world
                let wasSaved = before.evidence.contains { $0.id == draft.id }
                try appState.confirm(draft)
                if !wasSaved, let moment = GrowthMoment.make(before: before, after: appState.world, evidenceID: draft.id) { savedMoments.append(moment) }
            }
            confirmed = true
            if savedMoments.isEmpty { path.removeAll() } else { showsGrowthMoment = true }
        } catch {
            errorMessage = growthErrorMessage(error)
        }
    }
}

struct GrowthSummaryRow: View {
    let label: String
    let value: String
    let onEdit: () -> Void

    var body: some View {
        Button(action: onEdit) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: label).font(.caption).foregroundStyle(.secondary)
                    Text(verbatim: value).font(.title3.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Image(systemName: "pencil.circle.fill")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(GrowColors.seaBlue.opacity(0.82))
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(label)を編集")
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("AI organization candidate") {
    GrowPreviewHost { path in
        SkillExtractionView(
            path: path,
            inputText: "夕方の光で同じ景色を、露出を変えながら撮ってみた。",
            domainID: GrowthWorld.canvas.orderedDomains[0].id,
            manualMode: true
        )
    }
}
