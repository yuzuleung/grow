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
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    @State private var selectedDay: Date?
    @State private var calendarDay = Date()
    @State private var showsCalendar = false
    @State private var selectedIslandID: String?
    @State private var expandedIDs: Set<String> = []
    @State private var conversations: [ReflectionChatDay] = []
    @State private var recordType: RecordType = .all

    private enum RecordType: String, CaseIterable, Identifiable {
        case all = "すべて"
        case evidence = "成長の足跡"
        case conversation = "Mimoとの会話"
        var id: String { rawValue }
    }

    private enum Item: Identifiable {
        case evidence(GrowthEvidence)
        case conversation(ReflectionChatDay)

        var id: String {
            switch self {
            case .evidence(let item): return "evidence-" + item.id
            case .conversation(let day): return "conversation-" + day.dayKey
            }
        }
        var date: Date {
            switch self {
            case .evidence(let item): return item.occurredAt
            case .conversation(let day): return day.messages.first(where: { $0.role == .person })?.createdAt ?? day.updatedAt
            }
        }
    }

    private var items: [Item] {
        let evidence = appState.world.evidence.filter { item in
            guard let selectedIslandID else { return true }
            return appState.world.skill(id: item.skillId)?.domainId == selectedIslandID
        }.map(Item.evidence)
        let chats = conversations.filter { day in
            guard day.messages.contains(where: { $0.role == .person }) else { return false }
            guard let selectedIslandID else { return true }
            // Only associate a chat with an island when its saved record has
            // a real ID. Legacy conversations without IDs remain in All.
            return day.messages.compactMap(\.evidenceID).contains { id in
                guard let item = appState.world.evidence.first(where: { $0.id == id }) else { return false }
                return appState.world.skill(id: item.skillId)?.domainId == selectedIslandID
            }
        }.map(Item.conversation)
        return (evidence + chats).filter { item in
            let typeMatches: Bool
            switch (recordType, item) {
            case (.all, _), (.evidence, .evidence), (.conversation, .conversation): typeMatches = true
            default: typeMatches = false
            }
            return typeMatches && (selectedDay.map { Calendar.current.isDate(item.date, inSameDayAs: $0) } ?? true)
        }.sorted { $0.date > $1.date }
    }

    private var groupedDays: [Date] {
        Array(Set(items.map { Calendar.current.startOfDay(for: $0.date) })).sorted(by: >)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("記録の履歴").font(.system(size: 29, weight: .bold, design: .rounded))
                    Text("これまでの出来事や、Mimoとの会話を振り返れます。")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.secondaryText)
                }

                Button { path.append(.reflection) } label: {
                    HStack {
                        Label("成長を振り返る", systemImage: "arrow.triangle.turn.up.right.diamond.fill")
                        Spacer()
                        Image(systemName: "chevron.right")
                    }
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.seaBlue)
                    .padding(.horizontal, 16).frame(height: 48)
                    .background(theme.adaptiveWhite.opacity(0.64), in: Capsule())
                }.buttonStyle(.plain)

                Picker("記録の種類", selection: $recordType) {
                    ForEach(RecordType.allCases) { type in Text(type.rawValue).tag(type) }
                }
                .pickerStyle(.segmented)
                filters
                if showsCalendar {
                    VStack(spacing: 8) {
                        DatePicker("日付", selection: $calendarDay, in: ...Date(), displayedComponents: .date)
                            .datePickerStyle(.graphical)
                            .environment(\.locale, Locale(identifier: "ja_JP"))
                            .onChange(of: calendarDay) { _, value in
                                selectedDay = value
                                showsCalendar = false
                            }
                        Button("この日を表示") { selectedDay = calendarDay; showsCalendar = false }
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(theme.seaBlue)
                    }
                    .padding(12).background(theme.adaptiveWhite.opacity(0.82), in: RoundedRectangle(cornerRadius: 20))
                }
                if groupedDays.isEmpty {
                    Text(appState.world.evidence.isEmpty && conversations.isEmpty ? "まだ記録はありません。" : "この条件に合う記録はありません。")
                        .font(.system(size: 15, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 24)
                } else {
                    LazyVStack(alignment: .leading, spacing: 23) {
                        ForEach(groupedDays, id: \.self) { day in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(day, format: .dateTime.year().month().day().weekday(.wide))
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(theme.text)
                                ForEach(items.filter { Calendar.current.isDate($0.date, inSameDayAs: day) }) { item in
                                    switch item {
                                    case .evidence(let evidence):
                                        let skill = appState.world.skill(id: evidence.skillId)
                                        HistoryEvidenceRow(
                                            evidence: evidence,
                                            skill: skill?.name,
                                            island: skill.flatMap { appState.world.domain(id: $0.domainId) }?.name,
                                            isExpanded: expandedIDs.contains(item.id),
                                            toggle: { toggle(item.id) }
                                        )
                                    case .conversation(let day):
                                        let messages = conversationMessages(for: day)
                                        NavigationLink {
                                            HistoryConversationDetail(messages: messages, date: item.date)
                                        } label: {
                                            HistoryConversationRow(messages: messages, summary: selectedIslandID == nil ? day.summary?.happened : nil)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, GrowMetrics.pagePadding).padding(.top, 18).padding(.bottom, 72)
            .frame(maxWidth: 620, alignment: .leading)
        }
        .foregroundStyle(theme.text)
        .background { GrowSeaBackground() }
        .navigationTitle("記録の履歴").navigationBarTitleDisplayMode(.inline)
        .onAppear {
            conversations = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1" ? [] : ReflectionChatStore.all()
        }
    }

    private var filters: some View {
        HStack(spacing: 9) {
            Button { showsCalendar.toggle() } label: {
                Label(selectedDay.map { $0.formatted(.dateTime.month().day()) } ?? "日付", systemImage: "calendar")
                    .lineLimit(1)
            }
            Menu {
                Button("すべての島") { selectedIslandID = nil }
                ForEach(appState.world.orderedDomains) { island in
                    Button(island.name) { selectedIslandID = island.id }
                }
            } label: {
                Label(selectedIslandID.flatMap { appState.world.domain(id: $0)?.name } ?? "すべての島", systemImage: "line.3.horizontal.decrease")
                    .lineLimit(1)
            }
            if selectedDay != nil || selectedIslandID != nil {
                Button("解除") { selectedDay = nil; selectedIslandID = nil; showsCalendar = false }
            }
            Spacer(minLength: 0)
        }
        .font(.system(size: 13, weight: .semibold, design: .rounded))
        .foregroundStyle(theme.seaBlue)
        .buttonStyle(.plain)
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(theme.adaptiveWhite.opacity(0.64), in: RoundedRectangle(cornerRadius: 16))
    }

    private func toggle(_ id: String) {
        withAnimation(.easeInOut(duration: 0.2)) {
            if expandedIDs.contains(id) { expandedIDs.remove(id) } else { expandedIDs.insert(id) }
        }
    }

    private func transcript(for evidenceID: String) -> [ReflectionChatMessage]? {
        guard let day = conversations.first(where: { $0.messages.contains(where: { $0.evidenceID == evidenceID }) }),
              let end = day.messages.firstIndex(where: { $0.evidenceID == evidenceID }) else { return nil }
        // Several records may be saved from the same summary in succession.
        // Skip that batch before finding the preceding conversation boundary.
        var batchStart = end
        while batchStart > 0 && day.messages[batchStart - 1].role == .savedRecord { batchStart -= 1 }
        let boundary = day.messages[..<batchStart].lastIndex(where: { $0.role == .savedRecord })
        return Array(day.messages[(boundary.map { $0 + 1 } ?? 0)...end])
    }

    private func conversationMessages(for day: ReflectionChatDay) -> [ReflectionChatMessage] {
        guard let selectedIslandID else { return day.messages }
        let matchingIDs = day.messages.compactMap(\.evidenceID).filter { id in
            guard let evidence = appState.world.evidence.first(where: { $0.id == id }) else { return false }
            return appState.world.skill(id: evidence.skillId)?.domainId == selectedIslandID
        }
        var seen = Set<String>()
        return matchingIDs.flatMap { transcript(for: $0) ?? [] }
            .filter { seen.insert($0.id).inserted }
            .sorted { $0.createdAt < $1.createdAt }
    }
}

private struct HistoryEvidenceRow: View {
    @Environment(\.growTheme) private var theme
    let evidence: GrowthEvidence
    let skill: String?
    let island: String?
    let isExpanded: Bool
    let toggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button(action: toggle) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "shoeprints.fill")
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(theme.seaBlue)
                        .frame(width: 32, height: 32).background(theme.softBlue.opacity(0.7), in: Circle())
                    VStack(alignment: .leading, spacing: 5) {
                        Text(verbatim: evidence.title.isEmpty ? (skill ?? "記録") : evidence.title)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .fixedSize(horizontal: false, vertical: true)
                        Text([island, skill].compactMap { $0 }.joined(separator: "  ·  "))
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                        if let minutes = evidence.durationMinutes {
                            Label("\(minutes)分", systemImage: "clock")
                                .font(.system(size: 11, weight: .medium)).foregroundStyle(theme.secondaryText)
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12, weight: .bold)).foregroundStyle(theme.seaBlue)
                }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain)
            if isExpanded {
                Text(verbatim: evidence.text).font(.system(size: 14, weight: .medium, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)
                if evidence.photoCount > 0 {
                    Label("写真 \(evidence.photoCount)枚", systemImage: "photo")
                        .font(.system(size: 11)).foregroundStyle(theme.secondaryText)
                }
            }
        }
        .padding(15).frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.adaptiveWhite.opacity(0.68), in: RoundedRectangle(cornerRadius: 17))
    }
}

private struct HistoryConversationRow: View {
    @Environment(\.growTheme) private var theme
    let messages: [ReflectionChatMessage]
    let summary: String?

    private var preview: String {
        let savedSummary = summary?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !savedSummary.isEmpty { return savedSummary }
        return messages.first(where: { $0.role == .person && !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })?.text ?? "会話を読み返す"
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "bubble.left.and.bubble.right.fill")
                .font(.system(size: 14)).foregroundStyle(theme.seaBlue)
                .frame(width: 32, height: 32).background(theme.softBlue.opacity(0.7), in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text("Mimoとの会話").font(.system(size: 15, weight: .bold, design: .rounded))
                Text(verbatim: preview).font(.system(size: 12)).foregroundStyle(theme.secondaryText).lineLimit(2)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 12, weight: .bold)).foregroundStyle(theme.seaBlue)
        }
        .padding(15).frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.adaptiveWhite.opacity(0.68), in: RoundedRectangle(cornerRadius: 17))
    }
}

private struct HistoryConversationDetail: View {
    @Environment(\.growTheme) private var theme
    let messages: [ReflectionChatMessage]
    let date: Date

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(date, format: .dateTime.year().month().day().weekday(.wide))
                    .font(.headline).foregroundStyle(theme.secondaryText)
                HistoryTranscript(messages: messages)
            }
            .padding(GrowMetrics.pagePadding)
            .frame(maxWidth: 620, alignment: .leading)
        }
        .foregroundStyle(theme.text)
        .background { GrowSeaBackground() }
        .navigationTitle("Mimoとの会話")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct HistoryTranscript: View {
    @Environment(\.growTheme) private var theme
    let messages: [ReflectionChatMessage]
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(messages) { message in
                VStack(alignment: .leading, spacing: 3) {
                    Text(message.role == .person ? "あなた" : (message.role == .mimo ? "Mimo" : "記録"))
                        .font(.system(size: 11, weight: .bold)).foregroundStyle(theme.seaBlue)
                    Text(verbatim: message.text).font(.system(size: 13, weight: .medium, design: .rounded))
                        .fixedSize(horizontal: false, vertical: true)
                    if message.photoCount > 0 {
                        Text("写真 \(message.photoCount)枚").font(.system(size: 11)).foregroundStyle(theme.secondaryText)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
        }.padding(.top, 4)
    }
}

struct GrowthOverTimeView: View {
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    @State private var selectedRange: GrowthReviewRange = .month
    @State private var customStart = Calendar.current.date(byAdding: .month, value: -1, to: .now) ?? .now
    @State private var customEnd = Date()
    @State private var interpretation: GrowthLetter?
    @State private var isLoadingInterpretation = false

    private var dates: (start: Date, end: Date) {
        if selectedRange == .custom {
            let calendar = Calendar.current
            let start = calendar.startOfDay(for: min(customStart, customEnd))
            let selectedEnd = calendar.startOfDay(for: max(customStart, customEnd))
            return (start, min(.now, (calendar.date(byAdding: .day, value: 1, to: selectedEnd) ?? selectedEnd).addingTimeInterval(-1)))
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

    private var factualNextStep: String {
        if let latest = evidenceInRange.first,
           let skill = appState.world.skill(id: latest.skillId)?.name {
            return "次は「\(skill)」で気づいたことを、ひとつだけ残してみましょう。"
        }
        return "気になった小さな変化を、ひとつだけ残してみましょう。"
    }

    private var taskID: String {
        "\(selectedRange.rawValue)-\(dates.start.timeIntervalSinceReferenceDate)-\(Calendar.current.startOfDay(for: dates.end).timeIntervalSinceReferenceDate)-\(appState.world.evidence.count)"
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
                    factsArea
                    interpretationArea
                    nextStepArea
                } else {
                    emptyState
                }
            }
            .padding(.horizontal, GrowMetrics.pagePadding)
            .padding(.top, 18)
            .padding(.bottom, 72)
            .frame(maxWidth: 620, alignment: .leading)
        }
        .foregroundStyle(theme.text)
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
                .foregroundStyle(theme.secondaryText)
        }
    }

    private var rangePicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 9) {
                ForEach(GrowthReviewRange.allCases) { range in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedRange = range
                        }
                    } label: {
                        Text(range.title)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(selectedRange == range ? .white : theme.text.opacity(0.76))
                            .padding(.horizontal, 14)
                            .frame(height: 36)
                            .background(selectedRange == range ? theme.primary : theme.adaptiveWhite.opacity(0.58), in: Capsule())
                            .overlay(Capsule().stroke(selectedRange == range ? .clear : theme.line))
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
                .foregroundStyle(theme.secondaryText)
            DatePicker("終了", selection: $customEnd, in: customStart...Date(), displayedComponents: .date)
                .labelsHidden()
        }
        .font(.system(size: 13, weight: .semibold, design: .rounded))
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(theme.adaptiveWhite.opacity(0.58), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
    }

    private var factsArea: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text("この期間の成長")
                .font(.system(size: 17, weight: .bold, design: .rounded))

            ForEach(facts.domainChanges) { change in
                ReflectionIslandChange(change: change, start: facts.start, end: facts.end)
                Divider().overlay(theme.line)
            }

            if !facts.milestones.isEmpty {
                Label(facts.milestones.joined(separator: "、"), systemImage: "sparkles")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.seaBlue)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let latest = facts.trail.last {
                Text("最近の取り組み：\(latest.title)")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private var interpretationArea: some View {
        // The database section above always remains available. This second
        // layer appears only when the real on-device model can interpret it.
        if GrowthOrganizer.canUseAI && facts.hasChanges {
            VStack(alignment: .leading, spacing: 10) {
                Label("見えてきた変化", systemImage: "sparkles")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.seaBlue)

                if isLoadingInterpretation {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("記録の流れを読んでいます…")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.secondaryText)
                    }
                    .padding(.vertical, 10)
                } else if let interpretation, interpretation.usedAI {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(verbatim: interpretation.changes)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .padding(16)
                    .background(theme.softBlue.opacity(0.48), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                } else {
                    Text("AIによる振り返りを生成できませんでした。記録から集計した変化はご覧いただけます。")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(theme.secondaryText)
                    Button("もう一度試す") { Task { await loadInterpretation() } }
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                }
            }
        }
    }

    private var nextStepArea: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("これからの一歩")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(theme.seaBlue)
            Text(verbatim: interpretation?.usedAI == true ? interpretation?.nextStep ?? factualNextStep : factualNextStep)
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(theme.adaptiveWhite.opacity(0.54), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 25, weight: .semibold))
                .foregroundStyle(theme.primary)
            Text("この期間には、まだ足跡がありません。")
                .font(.system(size: 17, weight: .bold, design: .rounded))
            Text("次の記録が、ここに新しい変化として現れます。")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(theme.secondaryText)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.adaptiveWhite.opacity(0.52), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func loadInterpretation() async {
        guard facts.hasChanges else {
            interpretation = nil
            isLoadingInterpretation = false
            return
        }
        interpretation = nil
        isLoadingInterpretation = true
        let snapshot = facts
        let result = await GrowthOrganizer.interpretGrowthReview(facts: snapshot, world: appState.world, outputLanguagePreference: appState.profile.aiOutputLanguage)
        guard !Task.isCancelled else { return }
        interpretation = result.usedAI ? result : nil
        isLoadingInterpretation = false
    }
}

/// The mailbox opens this view from Home or from one particular island. It is
/// intentionally a longer read than micro feedback, with four distinct time
/// horizons rather than one generic insight.
struct AILettersView: View {
    @Environment(\.growTheme) private var theme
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
    private var dailyLetterInOtherInbox: Bool {
        guard scope == .today, let domainID,
              let existing = appState.existingLetterForGeneration(scopeRawValue: scope.rawValue, domainID: domainID, periodStart: dates.start) else { return false }
        return existing.domainID != domainID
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
        if let levelUp = facts.levelUps.first {
            return "「\(levelUp.island)」がLv.\(levelUp.before)からLv.\(levelUp.after)になった節目"
        }
        return "まだレベルアップの記録はありません"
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
                            .foregroundStyle(theme.secondaryText)
                        if scope == .milestone {
                            Text(milestoneDescription)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(theme.seaBlue)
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
                                .foregroundStyle(theme.secondaryText)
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
                GeometryReader { proxy in
                    ZStack {
                        Color.black.opacity(0.28)
                            .ignoresSafeArea()
                            .contentShape(Rectangle())
                            .onTapGesture(perform: finishReadingLetter)
                        LetterPopupCard(
                            letter: saved,
                            hasNextLetter: isPresentingUnreadSequence && !unreadQueue.isEmpty,
                            maxHeight: max(200, proxy.size.height - 36),
                            onNext: finishReadingLetter
                        )
                        .padding(.horizontal, 16)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .transition(.opacity)
                .zIndex(5)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(theme.text)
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
                    .foregroundStyle(theme.text)
                    .frame(width: 48, height: 48)
                    .background(theme.adaptiveWhite.opacity(0.76), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("戻る")
            Spacer(minLength: 0)
            Text("AIからの手紙")
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(theme.text)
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
                .foregroundStyle(theme.text.opacity(0.84))

            ForEach(inboxLetters.prefix(12)) { saved in
                Button {
                    openLetter(saved)
                } label: {
                    HStack(spacing: 11) {
                        Image(systemName: saved.readAt == nil ? "envelope.badge.fill" : "envelope.open")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(saved.readAt == nil ? theme.seaBlue : theme.secondaryText)
                            .frame(width: 23)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(letterInboxTitle(for: saved))
                                .font(.system(size: 13, weight: saved.readAt == nil ? .bold : .semibold, design: .rounded))
                                .lineLimit(1)
                            Text(saved.createdAt, format: .dateTime.year().month().day())
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.secondaryText)
                        }
                        Spacer(minLength: 0)
                        if saved.readAt == nil {
                            Circle().fill(Color.red).frame(width: 7, height: 7)
                        }
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(theme.secondaryText.opacity(0.72))
                    }
                    .foregroundStyle(theme.text)
                    .padding(.horizontal, 13)
                    .frame(minHeight: 50)
                    .background(theme.adaptiveWhite.opacity(selectedSavedLetterID == saved.id ? 0.72 : 0.46), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
                    .background(theme.adaptiveWhite.opacity(0.60), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("前の期間")

            Text(periodLabel)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(theme.text.opacity(0.82))
                .frame(maxWidth: .infinity)

            Button { movePeriod(by: 1) } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .frame(width: 34, height: 34)
                    .background(theme.adaptiveWhite.opacity(canMoveForward ? 0.60 : 0.22), in: Circle())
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
                .foregroundStyle(theme.seaBlue)
            Text("この期間の手紙はありません。")
                .font(.system(size: 17, weight: .bold, design: .rounded))
            if dailyLetterInOtherInbox {
                Text("この日の手紙はすでに別の信箱に届いています。世界の信箱から確認できます。")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            } else if facts.hasChanges {
                VStack(alignment: .leading, spacing: 9) {
                    Text("この期間の足跡")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                    LetterFootprintPath(points: facts.trail)
                    Text("足跡 \(facts.totalEvidenceCount)件・活動 \(facts.activeDayCount)日")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.secondaryText)
                    if scope == .milestone { LevelUpMap(change: facts.levelUps.first, facts: facts) }
                }
                Text(generationUnavailable
                    ? "AIが利用できる状態で、もう一度お試しください。"
                    : "この期間の記録から、新しい手紙を作れます。")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
                Button(action: createHistoricalLetter) {
                    Label("この期間の手紙を書く", systemImage: "pencil.and.scribble")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16)
                        .frame(height: 43)
                        .background(theme.primary, in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(scope == .milestone && facts.levelUps.isEmpty)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.adaptiveWhite.opacity(0.52), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func movePeriod(by value: Int) {
        let component: Calendar.Component = scope == .today ? .day : (scope == .week ? .weekOfYear : .month)
        let next = Calendar.current.date(byAdding: component, value: value, to: anchorDate) ?? anchorDate
        anchorDate = min(next, .now)
        isLoading = false
        generationUnavailable = false
    }

    private func createHistoricalLetter() {
        Task { await generateAndSaveLetter() }
    }

    private func generateAndSaveLetter() async {
        guard !isLoading else { return }
        isLoading = true
        generationUnavailable = false
        let requestedScope = scope
        let requestedDates = dates
        let requestedTitle = milestoneDescription
        let result = await appState.generateLetter(scope: requestedScope, domainID: domainID, start: requestedDates.start, end: requestedDates.end, title: requestedTitle)
        guard !Task.isCancelled else { return }
        guard scope == requestedScope, abs(dates.start.timeIntervalSince(requestedDates.start)) < 1 else { return }
        isLoading = false
        guard let saved = result else {
            letter = nil
            generationUnavailable = true
            return
        }
        // A single daily letter may already belong to another inbox.
        guard domainID == nil || saved.domainID == domainID else { return }
        openLetter(saved)
        letter = saved.letter
    }
}

private struct GrowthShiftPath: View {
    @Environment(\.growTheme) private var theme
    let start: Date
    let end: Date
    let facts: GrowthReflectionFacts

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("この期間の成長軌跡")
                .font(.system(size: 16, weight: .bold, design: .rounded))
            if let change = facts.domainChanges.first {
                HStack(spacing: 12) {
                    snapshot(label: start.formatted(.dateTime.month().day()), level: change.levelBefore, energy: change.energyBefore)
                    Image(systemName: "arrow.right").foregroundStyle(theme.seaBlue)
                    snapshot(label: end.formatted(.dateTime.month().day()), level: change.levelAfter, energy: change.energyAfter)
                }.frame(maxWidth: .infinity)
                Text(change.domainName).font(.system(size: 13, weight: .bold, design: .rounded))
                    .frame(maxWidth: .infinity)
            }
            LetterFootprintPath(points: facts.trail)
        }
        .padding(16)
        .background(theme.adaptiveWhite.opacity(0.48), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func snapshot(label: String, level: Int, energy: Int) -> some View {
        VStack(spacing: 3) {
            Text(label).font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(theme.secondaryText)
            BundlePNGImage(name: IslandEnergyState(lifetimeEnergy: energy).islandImageName)
                .scaledToFit().frame(width: 100, height: 72)
            Text("Lv.\(level)").font(.system(size: 15, weight: .bold, design: .rounded))
        }
    }
}

private struct ReflectionIslandChange: View {
    @Environment(\.growTheme) private var theme
    let change: GrowthReflectionDomainChange
    let start: Date
    let end: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: change.domainName)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .center, spacing: 8) {
                snapshot(label: "期間前", date: start, energy: change.energyBefore, level: change.levelBefore)
                Image(systemName: "arrow.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(theme.seaBlue)
                    .accessibilityHidden(true)
                snapshot(label: "期間末", date: end, energy: change.energyAfter, level: change.levelAfter)
            }
            .frame(maxWidth: .infinity)
            Label("この期間の足跡 +\(change.addedEvidenceCount)", systemImage: "shoeprints.fill")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.seaBlue)
            if !change.newSkills.isEmpty {
                Text("新しいSkill")
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
                ReviewWrappingLayout(spacing: 7) {
                    ForEach(Array(change.newSkills.enumerated()), id: \.offset) { _, skill in
                        Text(verbatim: skill)
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(theme.text)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(theme.softBlue.opacity(0.72), in: Capsule())
                    }
                }
            }
        }
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func snapshot(label: String, date: Date, energy: Int, level: Int) -> some View {
        VStack(spacing: 3) {
            Text(label).font(.system(size: 12, weight: .bold, design: .rounded))
            Text(date, format: .dateTime.year().month().day())
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(theme.secondaryText)
            BundlePNGImage(name: IslandEnergyState(lifetimeEnergy: energy).islandImageName)
                .scaledToFit().frame(width: 100, height: 78)
            Text("Lv.\(level)").font(.system(size: 15, weight: .bold, design: .rounded))
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// The row widths come from the parent, while long individual names may wrap.
private struct ReviewWrappingLayout: Layout {
    var spacing: CGFloat = 7

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 320
        return arrange(subviews, width: width).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let arranged = arrange(subviews, width: bounds.width)
        for (index, position) in arranged.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), anchor: .topLeading,
                                  proposal: ProposedViewSize(width: min(bounds.width, arranged.sizes[index].width), height: arranged.sizes[index].height))
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> (size: CGSize, positions: [CGPoint], sizes: [CGSize]) {
        let available = max(1, width)
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var positions: [CGPoint] = []
        var sizes: [CGSize] = []
        for subview in subviews {
            let natural = subview.sizeThatFits(.unspecified)
            let size = natural.width > available ? subview.sizeThatFits(ProposedViewSize(width: available, height: nil)) : natural
            if x > 0 && x + size.width > available { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            positions.append(CGPoint(x: x, y: y))
            sizes.append(size)
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return (CGSize(width: available, height: y + rowHeight), positions, sizes)
    }
}

private struct FrequencyFact: View {
    @Environment(\.growTheme) private var theme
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
            .foregroundStyle(theme.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct FlowingTags: View {
    @Environment(\.growTheme) private var theme
    let items: [String]

    var body: some View {
        HStack(spacing: 7) {
            ForEach(Array(items.prefix(3).enumerated()), id: \.offset) { _, item in
                Text(verbatim: item)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.seaBlue)
                    .lineLimit(1)
                    .padding(.horizontal, 9)
                    .frame(height: 27)
                    .background(theme.softBlue.opacity(0.76), in: Capsule())
            }
        }
    }
}

private struct ReflectionEvidenceList: View {
    @Environment(\.growTheme) private var theme
    let evidence: [GrowthEvidence]
    let world: GrowthWorld

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(evidence) { item in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 7) {
                        Text(item.date, format: .dateTime.month().day())
                            .foregroundStyle(theme.secondaryText)
                        if let skill = world.skill(id: item.skillId)?.name {
                            Text(verbatim: skill)
                                .foregroundStyle(theme.seaBlue)
                        }
                    }
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    Text(verbatim: item.text)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 10)
                Divider().overlay(theme.line)
            }
        }
        .padding(15)
        .background(theme.adaptiveWhite.opacity(0.50), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct LetterScopePicker: View {
    @Environment(\.growTheme) private var theme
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
                            .foregroundStyle(scope == item ? .white : theme.text.opacity(0.76))
                            .padding(.horizontal, 13)
                            .frame(height: 35)
                            .background(scope == item ? theme.primary : theme.adaptiveWhite.opacity(0.58), in: Capsule())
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
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    let letter: SavedAILetter
    let hasNextLetter: Bool
    let maxHeight: CGFloat
    let onNext: () -> Void

    private var facts: GrowthReflectionFacts {
        appState.world.reflectionFacts(
            from: letter.periodStart,
            to: letter.periodEnd,
            domainID: letter.domainID,
            knownAt: letter.createdAt
        )
    }

    var body: some View {
        VStack(spacing: 9) {
            LetterPaper(scope: letter.scope, facts: facts, letter: letter.letter)
                .frame(maxHeight: max(150, maxHeight - (hasNextLetter ? 48 : 0)))
                .padding(1)

            if hasNextLetter {
                Button(action: onNext) {
                    Label("次の手紙", systemImage: "envelope.open")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(theme.text)
                        .frame(maxWidth: .infinity)
                        .frame(height: 38)
                        .background(theme.adaptiveWhite.opacity(0.9), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: 430)
        .background(Color.clear)
    }
}

private struct LetterPaper: View {
    @Environment(\.growTheme) private var theme
    let scope: AILetterScope
    let facts: GrowthReflectionFacts
    let letter: GrowthLetter

    private var changes: [GrowthReflectionDomainChange] {
        Array(facts.domainChanges.prefix(3))
    }

    private var levelChange: GrowthReflectionLevelUp? { facts.levelUps.first }

    private var dateLabel: String {
        switch scope {
        case .today:
            return facts.end.formatted(.dateTime.year().month().day())
        case .week:
            return "\(facts.start.formatted(.dateTime.month().day())) 〜 \(facts.end.formatted(.dateTime.month().day()))"
        case .month:
            return facts.start.formatted(.dateTime.year().month())
        case .milestone:
            return (facts.levelUps.first?.date ?? facts.end).formatted(.dateTime.year().month().day())
        }
    }

    private var keywordTags: [String] {
        let source = facts.trail.reversed().map(\.skill) + facts.activeDomains
        var unique: [String] = []
        for item in source where !unique.contains(item) && item.count <= 18 && item.rangeOfCharacter(from: CharacterSet(charactersIn: "。！？\n")) == nil {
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
        ScrollView(.vertical, showsIndicators: true) {
        VStack(alignment: .leading, spacing: 16) {
            LetterHeadline(scope: scope, dateLabel: dateLabel, summary: displaySummary)
            if !letter.changes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && letter.changes != letter.opening {
                Text(verbatim: letter.changes)
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.text)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !letter.remember.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(verbatim: letter.remember)
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.text)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
            }

            switch scope {
            case .today:
                LetterFootprintPath(points: facts.trail)
            case .week:
                IslandActivityMap(title: "今週の島", changes: changes.filter { $0.addedEvidenceCount > 0 })
                LetterFootprintPath(points: facts.trail)
            case .month:
                IslandActivityMap(title: "今月の島", changes: changes.filter { $0.addedEvidenceCount > 0 })
                LetterFootprintPath(points: facts.trail)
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
                    .foregroundStyle(theme.secondaryText.opacity(0.78))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(
            LinearGradient(
                // A letter must be readable on its own. Keep the sea only
                // outside the paper instead of letting the inbox show
                // through its content.
                colors: theme.isConstellation ? [theme.surface, theme.background, theme.surface] : [
                    Color(red: 0.96, green: 0.99, blue: 1.00),
                    Color(red: 0.84, green: 0.94, blue: 0.99),
                    Color(red: 0.94, green: 0.98, blue: 1.00)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 25, style: .continuous)
        )
        .clipShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 25, style: .continuous).stroke(theme.isConstellation ? theme.border : Color.white, lineWidth: 1.3))
        .shadow(color: theme.seaBlue.opacity(0.12), radius: 16, y: 8)
    }
}

private struct LetterHeadline: View {
    @Environment(\.growTheme) private var theme
    let scope: AILetterScope
    let dateLabel: String
    let summary: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                Image(systemName: scope == .milestone ? "sparkles" : "envelope.open.fill")
                    .foregroundStyle(theme.seaBlue)
                Text(scope.title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                Spacer()
                Text(dateLabel)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
            }
            Text(verbatim: summary)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(theme.text)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Actual recorded actions, in chronological order, rather than island ranking.
private struct LetterFootprintPath: View {
    @Environment(\.growTheme) private var theme
    let points: [GrowthReflectionTrailPoint]

    private var displayed: [GrowthReflectionTrailPoint] {
        guard points.count > 3 else { return points }
        return [points[0], points[points.count / 2], points[points.count - 1]]
    }

    var body: some View {
        if displayed.isEmpty {
            Text("この期間の足跡はまだありません。")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(theme.secondaryText)
        } else {
            HStack(alignment: .top, spacing: 0) {
                ForEach(Array(displayed.enumerated()), id: \.element.id) { index, point in
                    if index > 0 {
                        HStack(spacing: 3) {
                            ForEach(0..<3, id: \.self) { _ in
                                Circle().fill(theme.seaBlue.opacity(0.4)).frame(width: 4, height: 4)
                            }
                        }
                        .frame(maxWidth: .infinity).padding(.top, 13)
                    }
                    VStack(spacing: 4) {
                        Image(systemName: "shoeprints.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(theme.seaBlue)
                            .frame(width: 29, height: 29)
                            .background(theme.adaptiveWhite.opacity(0.78), in: Circle())
                        Text(point.title).font(.system(size: 10, weight: .bold, design: .rounded))
                            .lineLimit(2).multilineTextAlignment(.center)
                        Text(point.island).font(.system(size: 9, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.secondaryText).lineLimit(1)
                        Text(point.date, format: .dateTime.month().day())
                            .font(.system(size: 9, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.secondaryText)
                    }.frame(maxWidth: 76)
                }
            }.frame(maxWidth: .infinity, minHeight: 65)
        }
    }
}

private struct IslandActivityMap: View {
    @Environment(\.growTheme) private var theme
    let title: String
    let changes: [GrowthReflectionDomainChange]
    private let sizes: [CGFloat] = [82, 66, 52]

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(theme.seaBlue)
            if changes.isEmpty {
                Text("この期間の島の動きは、次の記録から見えてきます。")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: 70, alignment: .center)
            } else {
                HStack(alignment: .bottom, spacing: 12) {
                    ForEach(Array(changes.enumerated()), id: \.element.id) { index, change in
                        VStack(spacing: 2) {
                            BundlePNGImage(name: IslandEnergyState(lifetimeEnergy: change.energyAfter).islandImageName)
                                .scaledToFit()
                                .frame(width: sizes[index], height: sizes[index] * 0.72)
                                .shadow(color: theme.seaBlue.opacity(0.15), radius: 5, y: 3)
                            Text(change.domainName)
                                .font(.system(size: index == 0 ? 11 : 10, weight: .bold, design: .rounded))
                                .lineLimit(1)
                                .frame(maxWidth: sizes[index] + 16)
                            Text("足跡 \(change.addedEvidenceCount)")
                                .font(.system(size: 9, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.secondaryText)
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
    @Environment(\.growTheme) private var theme
    let tags: [String]

    var body: some View {
        guard !tags.isEmpty else { return AnyView(EmptyView()) }
        return AnyView(
            VStack(alignment: .leading, spacing: 7) {
                Text("今月のキーワード")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.seaBlue)
                HStack(spacing: 7) {
                    ForEach(tags, id: \.self) { tag in
                        Text(tag)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.text)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(theme.softBlue.opacity(0.54), in: Capsule())
                    }
                }
            }
        )
    }
}

private struct LevelUpMap: View {
    @Environment(\.growTheme) private var theme
    let change: GrowthReflectionLevelUp?
    let facts: GrowthReflectionFacts

    var body: some View {
        VStack(spacing: 7) {
            Text("ここまで積み重ねたもの")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(theme.seaBlue)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let change {
                HStack(alignment: .center, spacing: 12) {
                    VStack(spacing: 2) {
                        BundlePNGImage(name: IslandEnergyState(lifetimeEnergy: IslandEnergyState.levelThresholds[change.before - 1]).islandImageName)
                            .scaledToFit().frame(width: 62, height: 48)
                        LevelLabel(level: change.before, isNew: false)
                    }
                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(theme.seaBlue.opacity(0.72))
                    VStack(spacing: 1) {
                        BundlePNGImage(name: IslandEnergyState(lifetimeEnergy: IslandEnergyState.levelThresholds[change.after - 1]).islandImageName)
                            .scaledToFit()
                            .frame(width: 92, height: 66)
                            .shadow(color: theme.seaBlue.opacity(0.18), radius: 7, y: 3)
                        Text(change.island)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(theme.seaBlue.opacity(0.72))
                    LevelLabel(level: change.after, isNew: true)
                }
                .frame(maxWidth: .infinity)
            } else {
                Text("この期間に確認できるレベルアップはありません。")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
                    .frame(maxWidth: .infinity, minHeight: 60)
            }
        }
        .padding(.vertical, 5)
    }
}

private struct LevelLabel: View {
    @Environment(\.growTheme) private var theme
    let level: Int
    let isNew: Bool

    var body: some View {
        VStack(spacing: 1) {
            Text("Lv.")
                .font(.system(size: isNew ? 13 : 10, weight: .bold, design: .rounded))
            Text("\(level)")
                .font(.system(size: isNew ? 34 : 22, weight: .bold, design: .rounded))
        }
        .foregroundStyle(isNew ? theme.seaBlue : theme.secondaryText)
        .frame(width: isNew ? 48 : 38)
    }
}

private struct LetterFactHighlights: View {
    @Environment(\.growTheme) private var theme
    let changes: [GrowthReflectionDomainChange]
    let facts: GrowthReflectionFacts
    let scope: AILetterScope

    private var factLabels: [String] {
        var labels: [String] = []
        if facts.totalEvidenceCount > 0 { labels.append("＋\(facts.totalEvidenceCount)") }
        if facts.activeDayCount > 0 { labels.append("\(facts.activeDayCount)日活動") }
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
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(theme.secondaryText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(theme.adaptiveWhite.opacity(0.4), in: Capsule())
                }
            }
        }
    }
}

private struct LetterNextStep: View {
    @Environment(\.growTheme) private var theme
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(theme.seaBlue)
            Text(verbatim: message)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(theme.text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(15)
        .background(theme.softBlue.opacity(0.72), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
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
