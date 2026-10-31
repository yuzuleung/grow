import SwiftUI

/// The review range is deliberately separate from the database facts. The
/// chosen range changes what we measure; it never changes the underlying
/// record or asks AI to reconstruct it.
enum GrowthReviewRange: String, CaseIterable, Identifiable {
    case week
    case month
    case threeMonths
    case halfYear
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .week: return "今週"
        case .month: return "今月"
        case .threeMonths: return "3ヶ月"
        case .halfYear: return "半年"
        case .custom: return "期間を選ぶ"
        }
    }

    func dates(now: Date, calendar: Calendar = .current) -> (start: Date, end: Date) {
        let end = now
        switch self {
        case .week:
            return (calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: now)) ?? now, end)
        case .month:
            return (calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now, end)
        case .threeMonths:
            let month = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
            return (calendar.date(byAdding: .month, value: -2, to: month) ?? month, end)
        case .halfYear:
            let month = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) ?? now
            return (calendar.date(byAdding: .month, value: -5, to: month) ?? month, end)
        case .custom:
            return (calendar.date(byAdding: .month, value: -1, to: calendar.startOfDay(for: now)) ?? now, end)
        }
    }
}

enum AILetterScope: String, CaseIterable, Identifiable {
    case today
    case week
    case month
    case milestone

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "今日の手紙"
        case .week: return "今週の手紙"
        case .month: return "今月の手紙"
        case .milestone: return "節目の手紙"
        }
    }

    func dates(
        anchor: Date,
        now: Date = .now,
        profile: GrowProfile,
        world: GrowthWorld,
        calendar: Calendar = .current
    ) -> (start: Date, end: Date) {
        let boundedAnchor = min(anchor, now)
        switch self {
        case .today:
            let start = calendar.startOfDay(for: boundedAnchor)
            let end = calendar.isDate(boundedAnchor, inSameDayAs: now)
                ? now
                : (calendar.date(byAdding: .day, value: 1, to: start)?.addingTimeInterval(-1) ?? boundedAnchor)
            return (start, end)
        case .week:
            let interval = calendar.dateInterval(of: .weekOfYear, for: boundedAnchor)
            let start = interval?.start ?? boundedAnchor
            let end = min(interval?.end.addingTimeInterval(-1) ?? now, now)
            return (start, end)
        case .month:
            let interval = calendar.dateInterval(of: .month, for: boundedAnchor)
            let start = interval?.start ?? boundedAnchor
            let end = min(interval?.end.addingTimeInterval(-1) ?? now, now)
            return (start, end)
        case .milestone:
            let firstEvidence = world.evidence.map(\.date).min()
            let created = profile.createdAt ?? firstEvidence ?? now
            return (min(created, now), now)
        }
    }
}

/// The album is the factual, chronological doorway from Home. Reflection is
/// reachable from here, but a person can still simply browse what they saved.
struct RecordHistoryView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]

    private var evidence: [GrowthEvidence] {
        appState.world.evidence.sorted { $0.date > $1.date }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("記録の履歴")
                            .font(.system(size: 29, weight: .bold, design: .rounded))
                        Text("残してきた出来事を、時間の流れに沿って見返せます。")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(GrowColors.secondaryText)
                    }
                    Spacer(minLength: 12)
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: 25, weight: .semibold))
                        .foregroundStyle(GrowColors.primary)
                        .padding(.top, 3)
                }

                Button {
                    path.append(.reflection)
                } label: {
                    HStack(spacing: 9) {
                        Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                        Text("成長を振り返る")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundStyle(GrowColors.seaBlue)
                    .padding(.horizontal, 16)
                    .frame(height: 50)
                    .background(Color.white.opacity(0.54), in: Capsule())
                }
                .buttonStyle(.plain)

                if evidence.isEmpty {
                    VStack(alignment: .leading, spacing: 9) {
                        Text("まだ、開くページがありません。")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                        Text("最初の記録が、このアルバムの最初のページになります。")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(GrowColors.secondaryText)
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.52), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(Array(evidence.enumerated()), id: \.element.id) { index, item in
                            RecordHistoryEntry(
                                evidence: item,
                                skill: appState.world.skill(id: item.skillId)?.name,
                                domain: appState.world.skill(id: item.skillId)
                                    .flatMap { appState.world.domain(id: $0.domainId) }?.name,
                                showsLine: index < evidence.count - 1
                            )
                        }
                    }
                    .padding(.top, 2)
                }
            }
            .padding(.horizontal, GrowMetrics.pagePadding)
            .padding(.top, 18)
            .padding(.bottom, 72)
            .frame(maxWidth: 620, alignment: .leading)
        }
        .foregroundStyle(GrowColors.text)
        .background { GrowSeaBackground() }
        .navigationTitle("記録の履歴")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct RecordHistoryEntry: View {
    let evidence: GrowthEvidence
    let skill: String?
    let domain: String?
    let showsLine: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 13) {
            VStack(spacing: 0) {
                Circle()
                    .fill(GrowColors.primary)
                    .frame(width: 10, height: 10)
                    .padding(.top, 5)
                if showsLine {
                    Rectangle()
                        .fill(GrowColors.primary.opacity(0.28))
                        .frame(width: 1.5)
                        .frame(maxHeight: .infinity)
                }
            }
            .frame(width: 12)

            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 7) {
                    Text(evidence.date, format: .dateTime.year().month().day())
                        .foregroundStyle(GrowColors.secondaryText)
                    if let domain {
                        Text(verbatim: domain)
                            .foregroundStyle(GrowColors.seaBlue)
                    }
                }
                .font(.system(size: 11, weight: .bold, design: .rounded))

                if let skill {
                    Text(verbatim: skill)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }
                Text(verbatim: evidence.text)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.text.opacity(0.78))
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.bottom, 20)
        }
    }
}

struct GrowthOverTimeView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    @State private var selectedRange: GrowthReviewRange = .month
    @State private var customStart = Calendar.current.date(byAdding: .month, value: -1, to: .now) ?? .now
    @State private var customEnd = Date()
    @State private var showsEvidence = false
    @State private var interpretation: GrowthLetter?
    @State private var isLoadingInterpretation = false

    private var dates: (start: Date, end: Date) {
        if selectedRange == .custom {
            return (min(customStart, customEnd), max(customStart, customEnd))
        }
        return selectedRange.dates(now: .now)
    }

    private var facts: GrowthReflectionFacts {
        appState.world.reflectionFacts(from: dates.start, to: dates.end)
    }

    private var evidenceInRange: [GrowthEvidence] {
        appState.world.evidence
            .filter { $0.date >= dates.start && $0.date <= dates.end }
            .sorted { $0.date > $1.date }
    }

    /// These labels are calculated deterministically from saved evidence. They
    /// are not an AI judgement and never claim a type that isn't supported by
    /// a repeat, a new skill, or explicit reflection wording in the record.
    private var growthTypes: [GrowthTypeCount] {
        let allEvidence = appState.world.evidence
        let continuation = evidenceInRange.filter { item in
            allEvidence.contains { $0.skillId == item.skillId && $0.date < item.date }
        }.count
        let newDirection = facts.newGrowthDirections.count
        let reflectionWords = ["振り返", "気づ", "考え", "reflection", "reflect", "ふりかえ"]
        let reflection = evidenceInRange.filter { item in
            reflectionWords.contains { item.text.localizedCaseInsensitiveContains($0) }
        }.count

        return [
            GrowthTypeCount(id: "continuation", title: "Continuation", japaneseTitle: "続けたこと", count: continuation, symbol: "arrow.triangle.2.circlepath"),
            GrowthTypeCount(id: "new-direction", title: "Challenge", japaneseTitle: "新しい試み", count: newDirection, symbol: "sparkles"),
            GrowthTypeCount(id: "reflection", title: "Reflection", japaneseTitle: "振り返り", count: reflection, symbol: "bubble.left.and.bubble.right")
        ].filter { $0.count > 0 }
    }

    private var factualNextStep: String {
        if let latest = evidenceInRange.first,
           let skill = appState.world.skill(id: latest.skillId)?.name {
            return "次は「\(skill)」で気づいたことを、ひとつだけ残してみましょう。"
        }
        return "気になった小さな変化を、ひとつだけ残してみましょう。"
    }

    private var taskID: String {
        "\(selectedRange.rawValue)-\(dates.start.timeIntervalSinceReferenceDate)-\(dates.end.timeIntervalSinceReferenceDate)-\(appState.world.evidence.count)"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                header
                rangePicker

                if selectedRange == .custom {
                    customDateControls
                }

                if facts.hasChanges {
                    GrowthShiftPath(start: facts.start, end: facts.end, facts: facts)
                    factsArea
                    growthTypesArea
                    interpretationArea
                    nextStepArea
                    evidenceArea
                } else {
                    emptyState
                }
            }
            .padding(.horizontal, GrowMetrics.pagePadding)
            .padding(.top, 18)
            .padding(.bottom, 72)
            .frame(maxWidth: 620, alignment: .leading)
        }
        .foregroundStyle(GrowColors.text)
        .background { GrowSeaBackground() }
        .navigationTitle("成長を振り返る")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: taskID) {
            await loadInterpretation()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("成長を振り返る")
                .font(.system(size: 29, weight: .bold, design: .rounded))
            Text("この期間に、あなたの世界がどう変わったかを見ます。")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(GrowColors.secondaryText)
        }
    }

    private var rangePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 9) {
                ForEach(GrowthReviewRange.allCases) { range in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedRange = range
                            showsEvidence = false
                        }
                    } label: {
                        Text(range.title)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(selectedRange == range ? .white : GrowColors.text.opacity(0.76))
                            .padding(.horizontal, 14)
                            .frame(height: 36)
                            .background(selectedRange == range ? GrowColors.primary : Color.white.opacity(0.58), in: Capsule())
                            .overlay(Capsule().stroke(selectedRange == range ? .clear : GrowColors.line))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var customDateControls: some View {
        HStack(spacing: 12) {
            DatePicker("開始", selection: $customStart, in: ...customEnd, displayedComponents: .date)
                .labelsHidden()
            Image(systemName: "arrow.right")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(GrowColors.secondaryText)
            DatePicker("終了", selection: $customEnd, in: customStart...Date(), displayedComponents: .date)
                .labelsHidden()
        }
        .font(.system(size: 13, weight: .semibold, design: .rounded))
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.58), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
    }

    private var factsArea: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text("変わったこと")
                .font(.system(size: 17, weight: .bold, design: .rounded))

            ForEach(facts.domainChanges) { change in
                ReflectionIslandChange(change: change)
            }

            if !facts.newGrowthDirections.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("新しく見えてきた方向", systemImage: "sparkles")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(GrowColors.seaBlue)
                    FlowingTags(items: facts.newGrowthDirections)
                }
                .padding(.top, 5)
            }

            FrequencyFact(facts: facts)
                .padding(.top, 2)
        }
    }

    @ViewBuilder
    private var growthTypesArea: some View {
        if !growthTypes.isEmpty {
            VStack(alignment: .leading, spacing: 9) {
                Text("成長タイプ")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                HStack(spacing: 8) {
                    ForEach(growthTypes) { type in
                        GrowthTypeToken(type: type)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var interpretationArea: some View {
        // The database section above always remains available. This second
        // layer appears only when the real on-device model can interpret it.
        if GrowthOrganizer.canUseAI {
            VStack(alignment: .leading, spacing: 10) {
                Label("AIが見つけた変化", systemImage: "sparkles")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(GrowColors.seaBlue)

                if isLoadingInterpretation {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("記録の流れを読んでいます…")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(GrowColors.secondaryText)
                    }
                    .padding(.vertical, 10)
                } else if let interpretation, interpretation.usedAI {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(verbatim: interpretation.opening)
                            .lineLimit(2)
                        Text(verbatim: interpretation.changes)
                            .lineLimit(2)
                            .foregroundStyle(GrowColors.secondaryText)
                    }
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .padding(16)
                    .background(GrowColors.softBlue.opacity(0.48), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
            }
        }
    }

    private var nextStepArea: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("次の小さな一歩")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(GrowColors.seaBlue)
            Text(verbatim: interpretation?.usedAI == true ? interpretation?.nextStep ?? factualNextStep : factualNextStep)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(Color.white.opacity(0.54), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var evidenceArea: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                    showsEvidence.toggle()
                }
            } label: {
                HStack {
                    Label("この期間の足跡を見る", systemImage: "shoeprints.fill")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Spacer()
                    Image(systemName: showsEvidence ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(GrowColors.text.opacity(0.82))
                .padding(.horizontal, 16)
                .frame(height: 48)
                .background(Color.white.opacity(0.56), in: Capsule())
            }
            .buttonStyle(.plain)

            if showsEvidence {
                ReflectionEvidenceList(evidence: evidenceInRange, world: appState.world)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 25, weight: .semibold))
                .foregroundStyle(GrowColors.primary)
            Text("この期間には、まだ足跡がありません。")
                .font(.system(size: 17, weight: .bold, design: .rounded))
            Text("次の記録が、ここに新しい変化として現れます。")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(GrowColors.secondaryText)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.52), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func loadInterpretation() async {
        guard facts.hasChanges, GrowthOrganizer.canUseAI else {
            interpretation = nil
            isLoadingInterpretation = false
            return
        }
        isLoadingInterpretation = true
        let snapshot = facts
        let result = await GrowthOrganizer.writeLetter(
            periodTitle: selectedRange.title,
            facts: snapshot,
            world: appState.world,
            outputLanguagePreference: appState.profile.aiOutputLanguage
        )
        guard !Task.isCancelled else { return }
        interpretation = result.usedAI ? result : nil
        isLoadingInterpretation = false
    }
}

/// The mailbox opens this view from Home or from one particular island. It is
/// intentionally a longer read than micro feedback, with four distinct time
/// horizons rather than one generic insight.
struct AILettersView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Environment(\.dismiss) private var dismiss
    let domainID: String?
    @State private var scope: AILetterScope = .today
    @State private var anchorDate = Date()
    @State private var letter: GrowthLetter?
    @State private var isLoading = true
    @State private var selectedSavedLetterID: String?
    @State private var presentedLetterID: String?
    @State private var unreadQueue: [String] = []
    @State private var isPresentingUnreadSequence = false
    @State private var hasPreparedMailbox = false
    @State private var generationUnavailable = false

    private var domain: GrowthDomain? { domainID.flatMap { appState.world.domain(id: $0) } }
    private var dates: (start: Date, end: Date) {
        scope.dates(anchor: anchorDate, profile: appState.profile, world: appState.world)
    }
    private var facts: GrowthReflectionFacts {
        appState.world.reflectionFacts(from: dates.start, to: dates.end, domainID: domainID)
    }
    private var taskID: String {
        "\(scope.rawValue)-\(domainID ?? "world")-\(appState.world.evidence.count)-\(dates.start.timeIntervalSinceReferenceDate)"
    }
    private var savedLetter: SavedAILetter? {
        appState.savedLetter(
            scopeRawValue: scope.rawValue,
            domainID: domainID,
            outputLanguage: appState.profile.aiOutputLanguage,
            periodStart: dates.start
        )
    }
    /// Home is the shared inbox; an Island is a filtered view of that exact
    /// same archive. The saved object, including `readAt`, is never copied.
    /// Each tab only shows the letters for its selected period.
    private var inboxLetters: [SavedAILetter] {
        appState.savedLetters
            .filter { saved in
                (domainID == nil || saved.domainID == domainID) &&
                saved.usedAI &&
                saved.scope == scope &&
                letterBelongsToSelectedPeriod(saved)
            }
            .sorted { $0.createdAt > $1.createdAt }
    }
    private var unreadLetters: [SavedAILetter] {
        appState.savedLetters
            .filter { saved in
                (domainID == nil || saved.domainID == domainID) &&
                saved.usedAI &&
                saved.readAt == nil
            }
            .sorted { $0.createdAt < $1.createdAt }
    }
    private var selectedSavedLetter: SavedAILetter? {
        selectedSavedLetterID.flatMap { id in inboxLetters.first { $0.id == id } }
    }
    private var presentedSavedLetter: SavedAILetter? {
        presentedLetterID.flatMap { id in appState.savedLetters.first { $0.id == id } }
    }
    private var isCurrentPeriod: Bool {
        let current = scope.dates(anchor: .now, profile: appState.profile, world: appState.world)
        return abs(current.start.timeIntervalSince(dates.start)) < 1
    }
    private var canMoveForward: Bool {
        scope != .milestone && !isCurrentPeriod
    }
    private var periodLabel: String {
        switch scope {
        case .today:
            return dates.start.formatted(.dateTime.year().month().day())
        case .week:
            return "\(dates.start.formatted(.dateTime.month().day())) 〜 \(dates.end.formatted(.dateTime.month().day()))"
        case .month:
            return dates.start.formatted(.dateTime.year().month())
        case .milestone:
            return milestoneDescription
        }
    }
    private var milestoneDescription: String {
        guard scope == .milestone else { return scope.title }
        if let createdAt = appState.profile.createdAt {
            let days = Calendar.current.dateComponents([.day], from: createdAt, to: .now).day ?? 0
            if days >= 100 { return "Growを100日使った節目" }
            if days >= 30 { return "Growを\(days)日続けた節目" }
        }
        if let highest = appState.world.orderedDomains
            .map({ (domain: $0, state: appState.world.energyState(for: $0.id)) })
            .max(by: { $0.state.level < $1.state.level }), highest.state.level > 1 {
            return "「\(highest.domain.name)」がLevel \(highest.state.level)になった節目"
        }
        return "ここまでの足跡を読み返す節目"
    }

    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 19) {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("AIからの手紙")
                            .font(.system(size: 29, weight: .bold, design: .rounded))
                        Text(domain.map { "「\($0.name)」を見ながら書いた手紙" } ?? "あなたの世界を見ながら書いた手紙")
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(GrowColors.secondaryText)
                        if scope == .milestone {
                            Text(milestoneDescription)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(GrowColors.seaBlue)
                        }
                    }

                    LetterScopePicker(scope: $scope)
                    if scope != .milestone {
                        letterPeriodNavigation
                    }

                    if !inboxLetters.isEmpty {
                        letterInbox
                    } else if isLoading {
                        HStack(spacing: 9) {
                            ProgressView().controlSize(.small)
                            Text("手紙を書いています…")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(GrowColors.secondaryText)
                        }
                        .padding(.vertical, 32)
                        .frame(maxWidth: .infinity)
                    } else {
                        missingLetterState
                    }
                }
                .padding(.horizontal, GrowMetrics.pagePadding)
                .padding(.top, 82)
                .padding(.bottom, 72)
                .frame(maxWidth: 620, alignment: .leading)
            }

            VStack(spacing: 0) {
                letterNavigationBar
                Spacer(minLength: 0)
            }
            .allowsHitTesting(presentedSavedLetter == nil)

            if let saved = presentedSavedLetter {
                Color.black.opacity(0.28)
                    .ignoresSafeArea()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: finishReadingLetter)
                    .zIndex(5)

                LetterPopupCard(
                    letter: saved,
                    hasNextLetter: isPresentingUnreadSequence && !unreadQueue.isEmpty,
                    onNext: finishReadingLetter
                )
                    .padding(.horizontal, 25)
                    .transition(.scale(scale: 0.96).combined(with: .opacity))
                    .zIndex(6)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(GrowColors.text)
        .background { GrowSeaBackground() }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: scope) {
            anchorDate = .now
            selectedSavedLetterID = nil
            letter = nil
            generationUnavailable = false
            isLoading = false
        }
        .task {
            prepareMailbox()
            isLoading = false
        }
        .animation(.easeInOut(duration: 0.20), value: presentedLetterID)
    }

    private var letterNavigationBar: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(GrowColors.text)
                    .frame(width: 48, height: 48)
                    .background(Color.white.opacity(0.76), in: Circle())
            }
            .buttonStyle(.plain)
            Spacer(minLength: 0)
            Text("AIからの手紙")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(GrowColors.text)
            Spacer(minLength: 0)
            Color.clear.frame(width: 48, height: 48)
        }
        .padding(.horizontal, GrowMetrics.pagePadding)
        .padding(.top, 5)
    }

    private var letterInbox: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(domainID == nil ? "届いた手紙" : "この島に届いた手紙")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(GrowColors.text.opacity(0.84))

            ForEach(inboxLetters.prefix(12)) { saved in
                Button {
                    openLetter(saved)
                } label: {
                    HStack(spacing: 11) {
                        Image(systemName: saved.readAt == nil ? "envelope.badge.fill" : "envelope.open")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(saved.readAt == nil ? GrowColors.seaBlue : GrowColors.secondaryText)
                            .frame(width: 23)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(letterInboxTitle(for: saved))
                                .font(.system(size: 13, weight: saved.readAt == nil ? .bold : .semibold, design: .rounded))
                                .lineLimit(1)
                            Text(saved.createdAt, format: .dateTime.year().month().day())
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(GrowColors.secondaryText)
                        }
                        Spacer(minLength: 0)
                        if saved.readAt == nil {
                            Circle().fill(Color.red).frame(width: 7, height: 7)
                        }
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(GrowColors.secondaryText.opacity(0.72))
                    }
                    .foregroundStyle(GrowColors.text)
                    .padding(.horizontal, 13)
                    .frame(minHeight: 50)
                    .background(Color.white.opacity(selectedSavedLetterID == saved.id ? 0.72 : 0.46), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func letterInboxTitle(for saved: SavedAILetter) -> String {
        let scopeTitle = saved.scope.title
        guard let islandID = saved.domainID, let island = appState.world.domain(id: islandID) else {
            return "世界・\(scopeTitle)"
        }
        return "\(island.name)・\(scopeTitle)"
    }

    private func letterBelongsToSelectedPeriod(_ saved: SavedAILetter) -> Bool {
        switch scope {
        case .today:
            return Calendar.current.isDate(saved.periodStart, inSameDayAs: dates.start)
        case .week, .month:
            return abs(saved.periodStart.timeIntervalSince(dates.start)) < 1
        case .milestone:
            // Level / milestone letters are a separate archive and must not
            // be mixed with daily, weekly, or monthly letters.
            return saved.scope == .milestone
        }
    }

    private func prepareMailbox() {
        guard !hasPreparedMailbox else { return }
        hasPreparedMailbox = true
        unreadQueue = unreadLetters.map(\.id)
        guard !unreadQueue.isEmpty else { return }
        isPresentingUnreadSequence = true
        presentNextUnreadLetter()
    }

    private func presentNextUnreadLetter() {
        guard !unreadQueue.isEmpty else {
            isPresentingUnreadSequence = false
            return
        }
        let nextID = unreadQueue.removeFirst()
        guard let next = appState.savedLetters.first(where: { $0.id == nextID }) else {
            presentNextUnreadLetter()
            return
        }
        openLetter(next)
    }

    private func openLetter(_ saved: SavedAILetter) {
        selectedSavedLetterID = saved.id
        presentedLetterID = saved.id
        appState.markLetterRead(id: saved.id)
        isLoading = false
    }

    private func finishReadingLetter() {
        presentedLetterID = nil
        guard isPresentingUnreadSequence else { return }
        // Queue the next unread letter only after the current one is closed,
        // so a person reads one whole letter at a time.
        DispatchQueue.main.async {
            presentNextUnreadLetter()
        }
    }

    private var letterPeriodNavigation: some View {
        HStack(spacing: 12) {
            Button { movePeriod(by: -1) } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .bold))
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(0.60), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("前の期間")

            Text(periodLabel)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(GrowColors.text.opacity(0.82))
                .frame(maxWidth: .infinity)

            Button { movePeriod(by: 1) } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(canMoveForward ? 0.60 : 0.22), in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(!canMoveForward)
            .accessibilityLabel("次の期間")
        }
    }

    @ViewBuilder
    private var missingLetterState: some View {
        VStack(alignment: .leading, spacing: 11) {
            Image(systemName: "envelope")
                .font(.system(size: 25, weight: .semibold))
                .foregroundStyle(GrowColors.seaBlue)
            Text("この期間の手紙はありません。")
                .font(.system(size: 17, weight: .bold, design: .rounded))
            if facts.hasChanges {
                Text(generationUnavailable
                    ? "AIが利用できる状態で、もう一度お試しください。"
                    : "この期間の記録から、新しい手紙を作れます。")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.secondaryText)
                Button(action: createHistoricalLetter) {
                    Label("この期間の手紙を書く", systemImage: "pencil.and.scribble")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(height: 43)
                        .background(GrowColors.primary, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.52), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func movePeriod(by value: Int) {
        let component: Calendar.Component = scope == .today ? .day : (scope == .week ? .weekOfYear : .month)
        let next = Calendar.current.date(byAdding: component, value: value, to: anchorDate) ?? anchorDate
        anchorDate = min(next, .now)
    }

    private func createHistoricalLetter() {
        Task { await generateAndSaveLetter() }
    }

    private func generateAndSaveLetter() async {
        isLoading = true
        generationUnavailable = false
        let snapshot = facts
        let result = await GrowthOrganizer.writeLetter(
            periodTitle: milestoneDescription,
            facts: snapshot,
            world: appState.world,
            outputLanguagePreference: appState.profile.aiOutputLanguage
        )
        guard !Task.isCancelled else { return }
        guard result.usedAI else {
            letter = nil
            generationUnavailable = true
            isLoading = false
            return
        }
        appState.saveLetter(
            scopeRawValue: scope.rawValue,
            domainID: domainID,
            outputLanguage: appState.profile.aiOutputLanguage,
            periodStart: dates.start,
            periodEnd: dates.end,
            letter: result
        )
        if let justSaved = appState.savedLetter(
            scopeRawValue: scope.rawValue,
            domainID: domainID,
            outputLanguage: appState.profile.aiOutputLanguage,
            periodStart: dates.start
        ) {
            openLetter(justSaved)
        }
        letter = result
        isLoading = false
    }
}

private struct GrowthShiftPath: View {
    let start: Date
    let end: Date
    let facts: GrowthReflectionFacts

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("この期間の成長軌跡")
                .font(.system(size: 16, weight: .bold, design: .rounded))

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(start, format: .dateTime.month().day())
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(GrowColors.secondaryText)
                    Spacer()
                    Text("いま")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(GrowColors.secondaryText)
                    Text(end, format: .dateTime.month().day())
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(GrowColors.secondaryText)
                }

                HStack(alignment: .center, spacing: 0) {
                    Image(systemName: "circle.fill")
                        .font(.system(size: 8))
                        .foregroundStyle(GrowColors.secondaryText.opacity(0.66))
                    ReviewDottedPath()

                    if facts.domainChanges.isEmpty {
                        Image(systemName: "shoeprints.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(GrowColors.seaBlue)
                    } else {
                        ForEach(Array(facts.domainChanges.prefix(3).enumerated()), id: \.element.id) { index, change in
                            ReviewIslandStop(change: change, isPrimary: index == 0)
                            if index < min(facts.domainChanges.count, 3) - 1 {
                                ReviewDottedPath()
                            }
                        }
                    }

                    ReviewDottedPath()
                    Image(systemName: "sparkles")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(GrowColors.seaBlue)
                }
                .frame(maxWidth: .infinity, minHeight: 77)
            }
        }
        .padding(16)
        .background(Color.white.opacity(0.48), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct ReviewDottedPath: View {
    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { _ in
                Circle()
                    .fill(GrowColors.seaBlue.opacity(0.48))
                    .frame(width: 4, height: 4)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct ReviewIslandStop: View {
    let change: GrowthReflectionDomainChange
    let isPrimary: Bool

    var body: some View {
        VStack(spacing: 2) {
            BundlePNGImage(name: change.style.imageName)
                .scaledToFit()
                .frame(width: isPrimary ? 59 : 47, height: isPrimary ? 43 : 35)
                .shadow(color: GrowColors.seaBlue.opacity(0.16), radius: 5, y: 3)
            Image(systemName: "shoeprints.fill")
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(GrowColors.seaBlue)
        }
    }
}

private struct ReflectionIslandChange: View {
    let change: GrowthReflectionDomainChange

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: change.style.icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(GrowColors.primary)
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(0.60), in: Circle())
                Text(verbatim: change.domainName)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Spacer(minLength: 0)
                Text("Lv. \(change.levelBefore)")
                    .foregroundStyle(GrowColors.secondaryText)
                Image(systemName: "arrow.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(GrowColors.primary)
                Text("Lv. \(change.levelAfter)")
                    .foregroundStyle(GrowColors.seaBlue)
            }
            .font(.system(size: 13, weight: .bold, design: .rounded))

            HStack(spacing: 9) {
                Text("+ \(change.addedEvidenceCount) Evidence")
                if change.energyAdded > 0 {
                    Text("+ \(change.energyAdded) Energy")
                }
            }
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(GrowColors.secondaryText)

            if !change.newSkills.isEmpty {
                FlowingTags(items: change.newSkills)
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.52), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color.white.opacity(0.72)))
    }
}

private struct FrequencyFact: View {
    let facts: GrowthReflectionFacts

    private var message: String {
        if facts.frequencyDelta > 0 {
            return "前の期間より、記録した日が\(facts.frequencyDelta)日増えました。"
        }
        return "この期間は、\(facts.activeDayCount)日分の足跡が残っています。"
    }

    var body: some View {
        Label(message, systemImage: "calendar")
            .font(.system(size: 13, weight: .medium, design: .rounded))
            .foregroundStyle(GrowColors.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct GrowthTypeCount: Identifiable {
    let id: String
    let title: String
    let japaneseTitle: String
    let count: Int
    let symbol: String
}

private struct GrowthTypeToken: View {
    let type: GrowthTypeCount

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: type.symbol)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(GrowColors.seaBlue)
            Text(type.japaneseTitle)
                .font(.system(size: 10, weight: .bold, design: .rounded))
            Text("× \(type.count)")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(GrowColors.text)
        }
        .frame(maxWidth: .infinity, minHeight: 62, alignment: .leading)
        .padding(10)
        .background(Color.white.opacity(0.48), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct FlowingTags: View {
    let items: [String]

    var body: some View {
        HStack(spacing: 7) {
            ForEach(Array(items.prefix(3).enumerated()), id: \.offset) { _, item in
                Text(verbatim: item)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(GrowColors.seaBlue)
                    .lineLimit(1)
                    .padding(.horizontal, 9)
                    .frame(height: 27)
                    .background(GrowColors.softBlue.opacity(0.76), in: Capsule())
            }
        }
    }
}

private struct ReflectionEvidenceList: View {
    let evidence: [GrowthEvidence]
    let world: GrowthWorld

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(evidence) { item in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 7) {
                        Text(item.date, format: .dateTime.month().day())
                            .foregroundStyle(GrowColors.secondaryText)
                        if let skill = world.skill(id: item.skillId)?.name {
                            Text(verbatim: skill)
                                .foregroundStyle(GrowColors.seaBlue)
                        }
                    }
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    Text(verbatim: item.text)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 10)
                Divider().overlay(GrowColors.line)
            }
        }
        .padding(15)
        .background(Color.white.opacity(0.50), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct LetterScopePicker: View {
    @Binding var scope: AILetterScope

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(AILetterScope.allCases) { item in
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) { scope = item }
                    } label: {
                        Text(item.title)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(scope == item ? .white : GrowColors.text.opacity(0.76))
                            .padding(.horizontal, 13)
                            .frame(height: 35)
                            .background(scope == item ? GrowColors.primary : Color.white.opacity(0.58), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

/// The letter sits directly above its inbox as a centered piece of paper.
/// There is no second navigation screen or system sheet around it.
private struct LetterPopupCard: View {
    @EnvironmentObject private var appState: GrowAppState
    let letter: SavedAILetter
    let hasNextLetter: Bool
    let onNext: () -> Void

    private var facts: GrowthReflectionFacts {
        appState.world.reflectionFacts(
            from: letter.periodStart,
            to: letter.periodEnd,
            domainID: letter.domainID
        )
    }

    var body: some View {
        VStack(spacing: 9) {
            LetterPaper(scope: letter.scope, facts: facts, letter: letter.letter)
                .padding(1)

            if hasNextLetter {
                Button(action: onNext) {
                    Label("次の手紙", systemImage: "envelope.open")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(GrowColors.text)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background(Color.white.opacity(0.9), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: 430)
        .background(Color.clear)
    }
}

private struct LetterPaper: View {
    let scope: AILetterScope
    let facts: GrowthReflectionFacts
    let letter: GrowthLetter

    private var changes: [GrowthReflectionDomainChange] {
        Array(facts.domainChanges.prefix(3))
    }

    private var levelChange: GrowthReflectionDomainChange? {
        facts.domainChanges.first(where: \.hasLevelChange) ?? facts.domainChanges.first
    }

    private var dateLabel: String {
        switch scope {
        case .today:
            return facts.end.formatted(.dateTime.year().month().day())
        case .week:
            return "\(facts.start.formatted(.dateTime.month().day())) 〜 \(facts.end.formatted(.dateTime.month().day()))"
        case .month:
            return facts.start.formatted(.dateTime.year().month())
        case .milestone:
            return facts.end.formatted(.dateTime.year().month().day())
        }
    }

    private var keywordTags: [String] {
        let source = facts.newGrowthDirections.isEmpty ? facts.activeDomains : facts.newGrowthDirections
        var unique: [String] = []
        for item in source where !unique.contains(item) {
            unique.append(item)
        }
        return Array(unique.prefix(3))
    }

    private var displaySummary: String {
        letter.opening
    }

    private var displayNextStep: String {
        letter.nextStep
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            LetterHeadline(scope: scope, dateLabel: dateLabel, summary: displaySummary)

            switch scope {
            case .today:
                DailyLetterTrail(changes: changes)
            case .week:
                IslandActivityMap(title: "今週の島", changes: changes)
                LetterFootprintPath(changes: changes)
            case .month:
                IslandActivityMap(title: "今月の島", changes: changes)
                LetterFootprintPath(changes: changes)
                LetterKeywordTags(tags: keywordTags)
            case .milestone:
                LevelUpMap(change: levelChange, facts: facts)
            }

            LetterFactHighlights(changes: changes, facts: facts, scope: scope)

            LetterNextStep(
                title: scope == .month ? "来月の小さな方向" : "次の小さな一歩",
                message: displayNextStep
            )

            if !letter.usedAI {
                Text("記録をもとに、小さな地図としてまとめています。")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.secondaryText.opacity(0.78))
            }
        }
        .padding(21)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                // A letter must be readable on its own. Keep the sea only
                // outside the paper instead of letting the inbox show
                // through its content.
                colors: [
                    Color(red: 0.96, green: 0.99, blue: 1.00),
                    Color(red: 0.84, green: 0.94, blue: 0.99),
                    Color(red: 0.94, green: 0.98, blue: 1.00)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 25, style: .continuous)
        )
        .overlay(RoundedRectangle(cornerRadius: 25, style: .continuous).stroke(Color.white, lineWidth: 1.3))
        .shadow(color: GrowColors.seaBlue.opacity(0.12), radius: 16, y: 8)
    }
}

private struct LetterHeadline: View {
    let scope: AILetterScope
    let dateLabel: String
    let summary: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                Image(systemName: scope == .milestone ? "sparkles" : "envelope.open.fill")
                    .foregroundStyle(GrowColors.seaBlue)
                Text(scope.title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Spacer()
                Text(dateLabel)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(GrowColors.secondaryText)
            }
            Text(verbatim: summary)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(GrowColors.text)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct DailyLetterTrail: View {
    let changes: [GrowthReflectionDomainChange]

    var body: some View {
        LetterFootprintPath(changes: changes)
        .padding(.vertical, 5)
    }
}

private struct LetterFootprintPath: View {
    let changes: [GrowthReflectionDomainChange]

    var body: some View {
        if changes.isEmpty {
            HStack(spacing: 8) {
                Image(systemName: "figure.walk")
                Text("次の記録が、この期間の最初の足跡になります。")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
            }
            .foregroundStyle(GrowColors.secondaryText)
            .frame(maxWidth: .infinity, minHeight: 58)
        } else {
            HStack(alignment: .center, spacing: 0) {
                ForEach(Array(changes.enumerated()), id: \.element.id) { index, change in
                    if index > 0 {
                        DashedSeaPath()
                    }
                    TrailIslandNode(change: change, isPrimary: index == 0)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 76)
        }
    }
}

private struct DashedSeaPath: View {
    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<3, id: \.self) { _ in
                Image(systemName: "circle.fill")
                    .font(.system(size: 4))
                    .foregroundStyle(GrowColors.seaBlue.opacity(0.55))
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct TrailIslandNode: View {
    let change: GrowthReflectionDomainChange
    let isPrimary: Bool

    var body: some View {
        VStack(spacing: 3) {
            ZStack(alignment: .bottomTrailing) {
                Circle()
                    .fill(GrowColors.softBlue.opacity(isPrimary ? 0.72 : 0.48))
                    .frame(width: isPrimary ? 48 : 40, height: isPrimary ? 48 : 40)
                BundlePNGImage(name: change.style.imageName)
                    .scaledToFit()
                    .frame(width: isPrimary ? 47 : 39, height: isPrimary ? 47 : 39)
                Image(systemName: "figure.walk")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(GrowColors.seaBlue)
                    .padding(3)
                    .background(.white, in: Circle())
                    .offset(x: 3, y: 3)
            }
            Text(change.domainName)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .lineLimit(1)
                .frame(maxWidth: 68)
        }
    }
}

private struct IslandActivityMap: View {
    let title: String
    let changes: [GrowthReflectionDomainChange]
    private let sizes: [CGFloat] = [82, 66, 52]

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(GrowColors.seaBlue)
            if changes.isEmpty {
                Text("この期間の島の動きは、次の記録から見えてきます。")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: 70, alignment: .center)
            } else {
                HStack(alignment: .bottom, spacing: 12) {
                    ForEach(Array(changes.enumerated()), id: \.element.id) { index, change in
                        VStack(spacing: 2) {
                            BundlePNGImage(name: change.style.imageName)
                                .scaledToFit()
                                .frame(width: sizes[index], height: sizes[index] * 0.72)
                                .shadow(color: GrowColors.seaBlue.opacity(0.15), radius: 5, y: 3)
                            Text(change.domainName)
                                .font(.system(size: index == 0 ? 11 : 10, weight: .bold, design: .rounded))
                                .lineLimit(1)
                                .frame(maxWidth: sizes[index] + 16)
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 91, alignment: .bottom)
            }
        }
    }
}

private struct LetterKeywordTags: View {
    let tags: [String]

    var body: some View {
        guard !tags.isEmpty else { return AnyView(EmptyView()) }
        return AnyView(
            VStack(alignment: .leading, spacing: 7) {
                Text("今月のキーワード")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(GrowColors.seaBlue)
                HStack(spacing: 7) {
                    ForEach(tags, id: \.self) { tag in
                        Text(tag)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(GrowColors.text)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(GrowColors.softBlue.opacity(0.54), in: Capsule())
                    }
                }
            }
        )
    }
}

private struct LevelUpMap: View {
    let change: GrowthReflectionDomainChange?
    let facts: GrowthReflectionFacts

    var body: some View {
        VStack(spacing: 7) {
            Text("ここまで積み重ねたもの")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(GrowColors.seaBlue)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let change {
                HStack(alignment: .center, spacing: 12) {
                    LevelLabel(level: change.levelBefore, isNew: false)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(GrowColors.seaBlue.opacity(0.72))
                    VStack(spacing: 1) {
                        BundlePNGImage(name: change.style.imageName)
                            .scaledToFit()
                            .frame(width: 92, height: 66)
                            .shadow(color: GrowColors.seaBlue.opacity(0.18), radius: 7, y: 3)
                        Text(change.domainName)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(GrowColors.seaBlue.opacity(0.72))
                    LevelLabel(level: change.levelAfter, isNew: true)
                }
                .frame(maxWidth: .infinity)
            } else {
                Image(systemName: "sparkles")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(GrowColors.seaBlue)
                    .frame(maxWidth: .infinity, minHeight: 86)
            }
        }
        .padding(.vertical, 5)
    }
}

private struct LevelLabel: View {
    let level: Int
    let isNew: Bool

    var body: some View {
        VStack(spacing: 1) {
            Text("Lv.")
                .font(.system(size: isNew ? 13 : 10, weight: .bold, design: .rounded))
            Text("\(level)")
                .font(.system(size: isNew ? 34 : 22, weight: .bold, design: .rounded))
        }
        .foregroundStyle(isNew ? GrowColors.seaBlue : GrowColors.secondaryText)
        .frame(width: isNew ? 48 : 38)
    }
}

private struct LetterFactHighlights: View {
    let changes: [GrowthReflectionDomainChange]
    let facts: GrowthReflectionFacts
    let scope: AILetterScope

    private var factLabels: [String] {
        var labels: [String] = []
        if facts.totalEvidenceCount > 0 { labels.append("＋\(facts.totalEvidenceCount)") }
        if facts.activeDayCount > 0 { labels.append("\(facts.activeDayCount)日続いた") }
        if let level = changes.first(where: \.hasLevelChange) {
            labels.append("Lv.\(level.levelBefore) → Lv.\(level.levelAfter)")
        } else if let skill = changes.flatMap(\.newSkills).first {
            labels.append("新しい方向：\(skill)")
        }
        return Array(labels.prefix(scope == .milestone ? 3 : 2))
    }

    var body: some View {
        if !factLabels.isEmpty {
            HStack(spacing: 7) {
                ForEach(factLabels, id: \.self) { label in
                    Text(label)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(GrowColors.text.opacity(0.86))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.7), in: Capsule())
                }
            }
        }
    }
}

private struct LetterNextStep: View {
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(GrowColors.seaBlue)
            Text(verbatim: message)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(GrowColors.text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(15)
        .background(GrowColors.softBlue.opacity(0.72), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

#Preview("Record history") {
    GrowPreviewHost { path in
        RecordHistoryView(path: path)
    }
}

#Preview("Growth review") {
    GrowPreviewHost { path in
        GrowthOverTimeView(path: path)
    }
}

#Preview("AI letters") {
    GrowPreviewHost { _ in
        AILettersView(domainID: nil)
    }
}
