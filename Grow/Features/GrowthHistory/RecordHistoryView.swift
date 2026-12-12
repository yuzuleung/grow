import SwiftUI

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
            }.buttonStyle(.plain).accessibilityIdentifier("history.evidence.\(evidence.id)")
            if isExpanded {
                HStack { Spacer(); EvidenceManagementMenu(item: evidence) }
                Text(verbatim: evidence.text).font(.system(size: 14, weight: .medium, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)
                if let ids = evidence.attachmentIDs, !ids.isEmpty {
                    EvidenceAttachments(ids: ids)
                    if let legacy = evidence.legacyPhotoCount, legacy > 0 {
                        Text("以前の写真 \(legacy)枚（画像データなし）").font(.caption2).foregroundStyle(.secondary)
                    }
                } else if let legacy = evidence.legacyPhotoCount, legacy > 0 {
                    Text("以前の写真 \(legacy)枚（画像データなし）").font(.caption2).foregroundStyle(.secondary)
                } else if evidence.photoCount > 0 {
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

