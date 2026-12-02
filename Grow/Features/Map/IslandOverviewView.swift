import SwiftUI

struct IslandOverviewView: View {
    @EnvironmentObject private var appState: GrowAppState
    let domainID: String
    @Binding var path: [GrowRoute]
    @State private var showsCalendar = false
    @State private var showsRecordPrompt = false
    @State private var showsAllSkills = false

    private var domain: GrowthDomain? { appState.world.domain(id: domainID) }
    private var evidence: [GrowthEvidence] { appState.world.evidence(for: domainID) }
    private var spots: [GrowthSpotSnapshot] { appState.world.growthSpots(for: domainID) }
    private var energy: IslandEnergyState { appState.world.energyState(for: domainID) }
    private var hasUnreadLetter: Bool {
        appState.unreadLetterCount(domainID: domainID) > 0
    }
    @State private var selectedEvidenceID: String?

    private var recentEvidence: [GrowthEvidence] {
        Array(evidence.sorted { $0.date > $1.date }.prefix(20))
    }

    private var skillTrails: [IslandSkillTrail] {
        let grouped = Dictionary(grouping: recentEvidence) { item in
            appState.world.skill(id: item.skillId)?.id ?? "other"
        }
        return grouped.map { id, items in
            let skill = id == "other" ? nil : appState.world.skill(id: id)
            return IslandSkillTrail(
                id: id,
                name: skill?.name ?? "その他",
                evidence: items.sorted { $0.date > $1.date },
                latestDate: items.map(\.date).max() ?? .distantPast
            )
        }
        .sorted { $0.latestDate > $1.latestDate }
    }

    var body: some View {
        ZStack {
            if domain != nil {
                VStack(spacing: 0) {
                    IslandExplorationScene(domain: domain, evidence: evidence, energy: energy)
                    .padding(.horizontal, GrowMetrics.pagePadding)
                    .padding(.top, 30)

                    ScrollView {
                        if evidence.isEmpty {
                            Text("最初の記録から、ここに道が生まれます。")
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .foregroundStyle(GrowColors.secondaryText)
                                .padding(.top, 28)
                        } else {
                            SkillTrailList(
                                trails: skillTrails,
                                world: appState.world,
                                selectedEvidenceID: $selectedEvidenceID,
                                showsAllSkills: $showsAllSkills
                            )
                            // Keep the first footprint comfortably below the
                            // fixed energy area as the path scrolls under it.
                            .padding(.top, 52)
                            .padding(.horizontal, GrowMetrics.pagePadding)
                            .padding(.bottom, 120)
                        }
                    }
                    // The path can scroll behind this edge, but it must never
                    // visually run into the fixed Energy meter.
                    .mask(alignment: .top) {
                        VStack(spacing: 0) {
                            Color.clear.frame(height: 46)
                            LinearGradient(
                                colors: [.clear, .black],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(height: 20)
                            Color.black
                        }
                    }
                }
            } else {
                Text("この島は見つかりませんでした。")
                    .padding(24)
            }

            if !showsCalendar && !showsRecordPrompt {
                HStack(alignment: .bottom) {
                    Button { showsCalendar = true } label: {
                        Image(systemName: "calendar")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(GrowColors.seaBlue)
                            .frame(width: 52, height: 52)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("記録のカレンダー")

                    Spacer(minLength: 0)

                    Button {
                        path.append(.aiLetters(domainID: domainID))
                    } label: {
                        AILetterInboxControl(
                            unreadCount: hasUnreadLetter ? 1 : 0,
                            bubbleText: "AIからの手紙"
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("AIからの手紙")
                    .accessibilityHint("この島の振り返りの手紙を開きます")
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 0)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                .zIndex(1)
            }

            if showsRecordPrompt {
                Color.black.opacity(0.12)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { showsRecordPrompt = false }
                    .transition(.opacity)
                DailyPromptModal(
                    isPresented: $showsRecordPrompt,
                    preferredDomainID: domainID,
                    marksDailyPromptSeen: false
                )
                .padding(.horizontal, 24)
                .transition(.scale(scale: 0.96).combined(with: .opacity))
                .zIndex(2)
            } else if showsCalendar, let domain {
                IslandCalendarOverlay(
                    title: domain.name,
                    evidence: evidence,
                    world: appState.world,
                    onDismiss: { showsCalendar = false }
                )
                .zIndex(1)
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.84), value: showsCalendar)
        .animation(.easeInOut(duration: 0.2), value: showsRecordPrompt)
        .foregroundStyle(GrowColors.text)
        .background { GrowSeaBackground() }
        .toolbar(.visible, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 1) {
                    Text(domain?.name ?? "Island")
                        .font(.system(size: 21, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                    Text("Level \(energy.level)")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(GrowColors.seaBlue)
                }
                .padding(.top, 10)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showsRecordPrompt = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(GrowColors.seaBlue)
                        .frame(width: 42, height: 42)
                }
                .accessibilityLabel("記録を追加")
            }
        }
    }

}

private struct IslandExplorationScene: View {
    let domain: GrowthDomain?
    let evidence: [GrowthEvidence]
    let energy: IslandEnergyState

    var body: some View {
        VStack(spacing: 14) {
            GrowthEnergyBar(state: energy)
                .padding(.horizontal, 6)
            if let domain {
                IslandBeforeNowComparison(domain: domain, evidence: evidence, current: energy)
            }
        }
        .frame(maxWidth: .infinity)
    }

}

private struct IslandCalendarOverlay: View {
    let title: String
    let evidence: [GrowthEvidence]
    let world: GrowthWorld
    let onDismiss: () -> Void
    @State private var selectedDate: Date?
    @State private var displayMonth = Date()

    private var calendar: Calendar { .current }
    private var selectableMonths: [Date] {
        let months = evidence.map { monthStart($0.date) } + [monthStart(.now)]
        return Array(Set(months)).sorted(by: >)
    }
    private var days: [Date?] {
        let weekday = calendar.component(.weekday, from: displayMonth)
        let range = calendar.range(of: .day, in: .month, for: displayMonth) ?? 1..<2
        let leading = Array<Date?>(repeating: nil, count: weekday - 1)
        let monthDays = range.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: displayMonth) }
        return leading + monthDays
    }
    private var selectedEntries: [GrowthEvidence] {
        guard let selectedDate else { return [] }
        return evidence.filter { calendar.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private func monthStart(_ date: Date) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
    }

    private func shiftMonth(_ amount: Int) {
        displayMonth = calendar.date(byAdding: .month, value: amount, to: displayMonth) ?? displayMonth
    }

    var body: some View {
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Spacer()
                    Button(action: onDismiss) {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(GrowColors.secondaryText)
                            .frame(width: 30, height: 30)
                            .background(Color.white.opacity(0.56), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("カレンダーを閉じる")
                }

                HStack(spacing: 12) {
                    Button { shiftMonth(-1) } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .buttonStyle(.plain)

                    Menu {
                        ForEach(selectableMonths, id: \.self) { month in
                            Button(month.formatted(.dateTime.year().month(.wide))) {
                                displayMonth = month
                            }
                        }
                    } label: {
                        Text(displayMonth.formatted(.dateTime.year().month(.wide)))
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(GrowColors.text)
                            .frame(minWidth: 128)
                    }

                    Button { shiftMonth(1) } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity, alignment: .center)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 8) {
                    ForEach(["日", "月", "火", "水", "木", "金", "土"], id: \.self) { weekday in
                        Text(weekday)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundStyle(GrowColors.secondaryText)
                    }

                    ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                        if let day {
                            let entries = evidence.filter { calendar.isDate($0.date, inSameDayAs: day) }
                            Button {
                                selectedDate = day
                            } label: {
                                let isSelected = calendar.isDate(day, inSameDayAs: selectedDate ?? .distantPast)
                                VStack(spacing: 3) {
                                    Text("\(calendar.component(.day, from: day))")
                                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                                    Circle()
                                        .fill(entries.isEmpty ? Color.clear : GrowColors.seaBlue)
                                        .frame(width: 5, height: 5)
                                }
                                .frame(maxWidth: .infinity, minHeight: 34)
                                .foregroundStyle(isSelected ? Color.white : GrowColors.text)
                                .background(
                                    isSelected ? GrowColors.seaBlue.opacity(0.68) : Color.clear,
                                    in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(calendar.component(.month, from: day))月\(calendar.component(.day, from: day))日、記録\(entries.count)件")
                        } else {
                            Color.clear.frame(height: 34)
                        }
                    }
                }

                if let selectedDate {
                    VStack(alignment: .leading, spacing: 7) {
                        Text(selectedDate.formatted(.dateTime.month().day()))
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(GrowColors.seaBlue)
                        if selectedEntries.isEmpty {
                            Text("この日の記録はありません。")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(GrowColors.secondaryText)
                        } else {
                            ScrollView(showsIndicators: false) {
                                VStack(alignment: .leading, spacing: 8) {
                                    ForEach(selectedEntries) { item in
                                        Text("\(!item.title.isEmpty ? item.title : (world.skill(id: item.skillId)?.name ?? "記録")) — \(item.text)")
                                            .font(.system(size: 12, weight: .medium, design: .rounded))
                                            .foregroundStyle(GrowColors.text.opacity(0.80))
                                            .lineLimit(2)
                                    }
                                }
                            }
                            .frame(maxHeight: 86)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.52), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            .padding(22)
            .frame(width: min(340, max(276, proxy.size.width - 40)))
            .background(Color(red: 0.90, green: 0.97, blue: 0.99).opacity(0.97), in: RoundedRectangle(cornerRadius: 25, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 25, style: .continuous).stroke(Color.white.opacity(0.90), lineWidth: 1.3))
            .shadow(color: GrowColors.shadow.opacity(0.82), radius: 24, y: 13)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            displayMonth = monthStart(.now)
            selectedDate = .now
        }
        .transition(.scale(scale: 0.94).combined(with: .opacity))
    }
}

private struct IslandWaterRings: View {
    var body: some View {
        ZStack {
            Capsule()
                .stroke(Color.white.opacity(0.38), lineWidth: 1.2)
            Capsule()
                .stroke(GrowColors.primary.opacity(0.12), lineWidth: 1)
                .padding(.horizontal, 24)
                .padding(.vertical, 22)
            Capsule()
                .stroke(Color.white.opacity(0.28), lineWidth: 1)
                .padding(.horizontal, 48)
                .padding(.vertical, 43)
        }
        .accessibilityHidden(true)
    }
}

private enum GrowthSpotArtifactStyle: CaseIterable {
    case plant
    case lantern
    case signpost
    case marker
}

private struct GrowthSpotArtifact: View {
    let spot: GrowthSpotSnapshot
    let style: GrowthSpotArtifactStyle
    let selected: Bool
    let size: CGFloat

    @ViewBuilder
    private var artifact: some View {
        switch style {
        case .plant:
            GrowthSpotPlant(stage: spot.stage, size: size, highlighted: selected)
        case .lantern:
            IslandLantern(stage: spot.stage, size: size)
        case .signpost:
            IslandSignpost(stage: spot.stage, size: size)
        case .marker:
            IslandMarker(stage: spot.stage, size: size)
        }
    }

    var body: some View {
        artifact
            .frame(width: size * 1.35, height: size * 1.35)
            .background {
                if selected {
                    Circle()
                        .fill(Color.white.opacity(0.36))
                        .overlay(Circle().stroke(Color.white.opacity(0.82), lineWidth: 1.5))
                        .shadow(color: GrowColors.primary.opacity(0.32), radius: 12)
                }
            }
            .scaleEffect(selected ? 1.12 : 1)
    }
}

private struct IslandLantern: View {
    let stage: GrowthSpotStage
    let size: CGFloat

    var body: some View {
        ZStack(alignment: .bottom) {
            Capsule()
                .fill(GrowColors.text.opacity(0.42))
                .frame(width: size * 0.10, height: size * 0.66)
            ZStack {
                Circle()
                    .fill(Color.yellow.opacity(stage == .seed ? 0.18 : 0.34))
                    .frame(width: size * 0.72, height: size * 0.72)
                    .blur(radius: 5)
                RoundedRectangle(cornerRadius: size * 0.12, style: .continuous)
                    .fill(stage == .seed ? GrowColors.warmWhite.opacity(0.88) : Color.yellow.opacity(0.86))
                    .frame(width: size * 0.36, height: size * 0.42)
                    .overlay(RoundedRectangle(cornerRadius: size * 0.12).stroke(GrowColors.text.opacity(0.26), lineWidth: 1))
            }
            .offset(y: -size * 0.36)
            if stage == .blooming {
                Image(systemName: "sparkle")
                    .font(.system(size: size * 0.24, weight: .bold))
                    .foregroundStyle(Color.yellow)
                    .offset(x: size * 0.35, y: -size * 0.78)
            }
        }
        .frame(width: size, height: size)
    }
}

private struct IslandSignpost: View {
    let stage: GrowthSpotStage
    let size: CGFloat

    var body: some View {
        ZStack(alignment: .bottom) {
            Capsule()
                .fill(Color.brown.opacity(0.55))
                .frame(width: size * 0.11, height: size * 0.72)
            RoundedRectangle(cornerRadius: size * 0.10, style: .continuous)
                .fill(Color.orange.opacity(0.52))
                .frame(width: size * 0.74, height: size * 0.31)
                .overlay(
                    Image(systemName: "arrow.right")
                        .font(.system(size: size * 0.17, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.88))
                )
                .offset(y: -size * 0.46)
            if stage != .seed {
                Image(systemName: stage == .blooming ? "camera.macro" : "leaf.fill")
                    .font(.system(size: size * 0.24, weight: .semibold))
                    .foregroundStyle(GrowColors.primary)
                    .offset(x: -size * 0.26, y: -size * 0.04)
            }
        }
        .frame(width: size, height: size)
    }
}

private struct IslandMarker: View {
    let stage: GrowthSpotStage
    let size: CGFloat

    var body: some View {
        ZStack(alignment: .bottom) {
            Ellipse()
                .fill(GrowColors.text.opacity(0.12))
                .frame(width: size * 0.82, height: size * 0.24)
            Image(systemName: stage == .blooming ? "camera.macro" : stage == .seed ? "circle.fill" : "leaf.circle.fill")
                .font(.system(size: size * 0.63, weight: .semibold))
                .foregroundStyle(stage == .seed ? GrowColors.seaBlue.opacity(0.68) : GrowColors.primary)
                .offset(y: -size * 0.12)
                .shadow(color: Color.white.opacity(0.8), radius: 3)
        }
        .frame(width: size, height: size)
    }
}

private struct AIMessageObject: View {
    let isLoading: Bool
    let selected: Bool

    var body: some View {
        Image(systemName: isLoading ? "sparkles" : "envelope.fill")
            .font(.system(size: 26, weight: .medium))
            .foregroundStyle(GrowColors.seaBlue)
            .shadow(color: Color.white.opacity(0.90), radius: 5)
            .frame(width: 52, height: 52)
        .scaleEffect(selected ? 1.08 : 1)
        .opacity(isLoading ? 0.70 : 1)
    }
}

private struct AIConversationBubble: View {
    let text: String
    let isUnread: Bool
    @State private var isPulsing = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Text(verbatim: text)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.seaBlue)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.94), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(GrowColors.softBlue.opacity(0.92), lineWidth: 1))
            SpeechBubbleTail()
                .fill(Color.white.opacity(0.94))
                .frame(width: 10, height: 8)
                .offset(x: -12, y: 6)
        }
        .shadow(color: GrowColors.seaBlue.opacity(0.10), radius: 5, y: 2)
        .opacity(isUnread && isPulsing ? 0.55 : 1)
        .scaleEffect(isUnread && isPulsing ? 1.035 : 1)
        .onAppear {
            guard isUnread else { return }
            withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) {
                isPulsing = true
            }
        }
        .onChange(of: isUnread) { _, unread in
            isPulsing = false
            guard unread else { return }
            withAnimation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true)) {
                isPulsing = true
            }
        }
    }
}

private struct SpeechBubbleTail: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.32, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

private struct IslandDiscoveryBubble: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(GrowColors.primary)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                Text(verbatim: message)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.secondaryText)
                    .lineLimit(3)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.48), in: Capsule(style: .continuous))
        .overlay(Capsule(style: .continuous).stroke(Color.white.opacity(0.68), lineWidth: 1))
    }
}

struct ParchmentLetterSection: Identifiable {
    let title: String
    let message: String

    var id: String { "\(title)-\(message)" }
}

/// A small piece of the world that comes forward when a mailbox or a
/// footprint is opened. It deliberately overlays the scene so discovering a
/// message never changes the island's layout or pushes the trail off-screen.
struct ParchmentLetterOverlay: View {
    let title: String
    let subtitle: String
    let sections: [ParchmentLetterSection]
    let closing: String?
    var letterDate: Binding<Date>? = nil
    let onDismiss: () -> Void

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                VStack(alignment: .leading, spacing: 0) {
                    paperHeader
                    paperBody
                }
                .padding(23)
                .frame(
                    width: min(332, max(270, proxy.size.width - 42)),
                    alignment: .topLeading
                )
                .frame(maxHeight: min(500, max(260, proxy.size.height - 74)), alignment: .topLeading)
                .background(ParchmentPaperBackground())
                .shadow(color: Color.black.opacity(0.25), radius: 28, y: 14)
                .accessibilityElement(children: .contain)
                .accessibilityAddTraits(.isModal)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .transition(.scale(scale: 0.92).combined(with: .opacity))
    }

    private var paperHeader: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: title)
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .foregroundStyle(GrowColors.text.opacity(0.90))
                Text(verbatim: subtitle)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.text.opacity(0.56))

                if let letterDate {
                    HStack(spacing: 8) {
                        Button {
                            letterDate.wrappedValue = Calendar.current.date(byAdding: .day, value: -1, to: letterDate.wrappedValue) ?? letterDate.wrappedValue
                        } label: {
                            Image(systemName: "chevron.left")
                        }
                        .buttonStyle(.plain)

                        DatePicker(
                            "手紙の日付",
                            selection: letterDate,
                            in: ...Calendar.current.startOfDay(for: .now),
                            displayedComponents: .date
                        )
                            .labelsHidden()
                            .font(.system(size: 11, weight: .medium, design: .rounded))

                        Button {
                            letterDate.wrappedValue = Calendar.current.date(byAdding: .day, value: 1, to: letterDate.wrappedValue) ?? letterDate.wrappedValue
                        } label: {
                            Image(systemName: "chevron.right")
                        }
                        .buttonStyle(.plain)
                        .disabled(Calendar.current.startOfDay(for: letterDate.wrappedValue) >= Calendar.current.startOfDay(for: .now))
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(GrowColors.seaBlue)
                }
            }

            Spacer(minLength: 0)

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(GrowColors.text.opacity(0.56))
                    .frame(width: 30, height: 30)
                    .background(Color.white.opacity(0.24), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("手紙を閉じる")
        }
    }

    private var paperBody: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 17) {
                ForEach(sections) { section in
                    ParchmentLetterParagraph(section: section)
                }

                if let closing, !closing.isEmpty {
                    Text(verbatim: closing)
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(GrowColors.text.opacity(0.66))
                        .lineSpacing(3)
                        .padding(.top, 2)
                }

                Text("Grow")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(GrowColors.text.opacity(0.42))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.top, 4)
            }
            .padding(.top, 22)
            .padding(.bottom, 4)
        }
    }
}

private struct ParchmentLetterParagraph: View {
    let section: ParchmentLetterSection

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: section.title)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.seaBlue.opacity(0.86))
            Text(verbatim: section.message)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundStyle(GrowColors.text.opacity(0.84))
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ParchmentPaperBackground: View {
    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)

        shape
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.82, green: 0.95, blue: 0.98),
                        Color(red: 0.96, green: 0.99, blue: 1.00),
                        Color(red: 0.80, green: 0.92, blue: 0.97)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(alignment: .topLeading) {
                Circle()
                    .fill(Color.white.opacity(0.46))
                    .frame(width: 154, height: 154)
                    .blur(radius: 14)
                    .offset(x: -54, y: -64)
            }
            .overlay(alignment: .bottomTrailing) {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                    Image(systemName: "drop.fill")
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.74))
                .padding(20)
            }
            .overlay {
                shape.stroke(Color.white.opacity(0.72), lineWidth: 1)
            }
            .clipShape(shape)
    }
}

private struct FootstepDetailCard: View {
    let title: String
    let date: Date
    let message: String
    let photoCount: Int
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: title)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                    Text(date, style: .date)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(GrowColors.secondaryText)
                }

                Spacer(minLength: 0)

                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(GrowColors.secondaryText)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("記録を閉じる")
            }

            Text(verbatim: message)
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(GrowColors.text.opacity(0.86))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)

            if photoCount > 0 {
                Image(systemName: "photo")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(GrowColors.secondaryText)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.84), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.white.opacity(0.76), lineWidth: 1))
        .shadow(color: GrowColors.primary.opacity(0.16), radius: 14, y: 7)
        .transition(.opacity.combined(with: .scale(scale: 0.96, anchor: .top)))
    }
}

private struct IslandSkillTrail: Identifiable {
    let id: String
    let name: String
    let evidence: [GrowthEvidence]
    let latestDate: Date
}

private struct SkillTrailList: View {
    let trails: [IslandSkillTrail]
    let world: GrowthWorld
    @Binding var selectedEvidenceID: String?
    @Binding var showsAllSkills: Bool

    private var visibleTrails: [IslandSkillTrail] {
        showsAllSkills ? trails : Array(trails.prefix(3))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            ForEach(visibleTrails) { trail in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "point.topleft.down.curvedto.point.bottomright.up")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(GrowColors.seaBlue)
                        Text(verbatim: trail.name)
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                        Spacer(minLength: 0)
                        Text("足跡 \(trail.evidence.count)")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(GrowColors.secondaryText)
                    }
                    FootstepPathView(
                        evidence: trail.evidence,
                        world: world,
                        selectedEvidenceID: $selectedEvidenceID
                    )
                }
            }

            if trails.count > 3 {
                Button(showsAllSkills ? "活躍中のSkillだけ見る" : "ほかのSkillも見る（\(trails.count - 3)）") {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                        showsAllSkills.toggle()
                    }
                }
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.seaBlue)
                .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct IslandBeforeNowComparison: View {
    let domain: GrowthDomain
    let evidence: [GrowthEvidence]
    let current: IslandEnergyState

    private var calendar: Calendar { .current }
    private var beforeDate: Date {
        let threeMonthsAgo = calendar.date(byAdding: .month, value: -3, to: .now) ?? domain.createdAt
        return max(domain.createdAt, threeMonthsAgo)
    }
    private var beforeEvidence: [GrowthEvidence] {
        evidence.filter { $0.date < beforeDate }
    }
    private var beforeState: IslandEnergyState {
        IslandEnergyState(lifetimeEnergy: beforeEvidence.reduce(0) { $0 + max(0, $1.energyValue) })
    }
    private var beforeLabel: String {
        domain.createdAt > (calendar.date(byAdding: .month, value: -3, to: .now) ?? .distantPast) ? "はじまり" : "3ヶ月前"
    }

    var body: some View {
        HStack(spacing: 12) {
            milestone(label: beforeLabel, state: beforeState, footprints: beforeEvidence.count, dimmed: true)
            Image(systemName: "arrow.right")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(GrowColors.seaBlue.opacity(0.72))
            milestone(label: "今", state: current, footprints: evidence.count, dimmed: false)
        }
        .padding(.horizontal, 6)
    }

    private func milestone(label: String, state: IslandEnergyState, footprints: Int, dimmed: Bool) -> some View {
        HStack(spacing: 7) {
            BundlePNGImage(name: state.islandImageName)
                .scaledToFit()
                .frame(width: 48, height: 48)
                .opacity(dimmed ? 0.62 : 1)
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(GrowColors.secondaryText)
                Text("Lv. \(state.level)")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                Text("足跡 \(footprints)")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(GrowColors.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct FootstepPathView: View {
    private static let recentEvidenceLimit = 20
    let evidence: [GrowthEvidence]
    let world: GrowthWorld
    @Binding var selectedEvidenceID: String?

    private var orderedEvidence: [GrowthEvidence] {
        // The island is the path that is still being walked. Keep it calm
        // even after years of use; older memories remain available in Calendar.
        Array(evidence.sorted { $0.date > $1.date }.prefix(Self.recentEvidenceLimit))
    }

    private var contentHeight: CGFloat {
        max(272, CGFloat(max(orderedEvidence.count, 1)) * 120 + 54) + (selectedEvidenceID == nil ? 0 : 132)
    }

    private var selectedItem: GrowthEvidence? {
        guard let selectedEvidenceID else { return nil }
        return orderedEvidence.first { $0.id == selectedEvidenceID }
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                VerticalFootstepRouteShape(count: orderedEvidence.count)
                    .stroke(
                        Color.white.opacity(0.64),
                        style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [3, 8])
                    )
                VerticalFootstepRouteShape(count: orderedEvidence.count)
                    .stroke(
                        GrowColors.seaBlue.opacity(0.70),
                        style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [3, 8])
                    )

                if selectedEvidenceID != nil {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture { selectedEvidenceID = nil }
                }

                ForEach(Array(orderedEvidence.enumerated()), id: \.element.id) { index, item in
                    let point = VerticalFootstepRouteShape.point(for: index, in: proxy.size)
                    let labelWidth = min(178, proxy.size.width * 0.54)

                    Button {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                            selectedEvidenceID = selectedEvidenceID == item.id ? nil : item.id
                        }
                    } label: {
                        ZStack {
                            Circle()
                                .fill(selectedEvidenceID == item.id ? GrowColors.seaBlue : GrowColors.warmWhite.opacity(0.94))
                                .frame(width: 40, height: 40)
                                .overlay(Circle().stroke(GrowColors.seaBlue.opacity(0.58), lineWidth: 1.5))
                            Image(systemName: "shoeprints.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(selectedEvidenceID == item.id ? .white : GrowColors.seaBlue)
                        }
                    }
                    .buttonStyle(.plain)
                    .position(point)
                    .accessibilityLabel("\(shortTitle(for: item))、\(item.date.monthDayText)")
                    .accessibilityHint("触れると記録を開きます")

                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.date.monthDayText)
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                        Text(verbatim: shortTitle(for: item))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundStyle(GrowColors.secondaryText)
                    .frame(width: labelWidth, alignment: .leading)
                    .position(
                        x: min(proxy.size.width - labelWidth / 2 - 4, point.x + labelWidth / 2 + 27),
                        y: point.y
                    )
                    .allowsHitTesting(false)
                }

                if let selectedItem,
                   let index = orderedEvidence.firstIndex(where: { $0.id == selectedItem.id }) {
                    let point = VerticalFootstepRouteShape.point(for: index, in: proxy.size)
                    FootstepDetailCard(
                        title: shortTitle(for: selectedItem),
                        date: selectedItem.date,
                        message: selectedItem.text,
                        photoCount: selectedItem.photoCount,
                        onDismiss: { selectedEvidenceID = nil }
                    )
                    .frame(maxWidth: min(220, proxy.size.width - 72))
                    .position(
                        x: min(proxy.size.width - 118, point.x + 110),
                        y: min(contentHeight - 82, point.y + 94)
                    )
                    .zIndex(2)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: contentHeight)
    }

    private func shortTitle(for item: GrowthEvidence) -> String {
        // A single Skill can contain several different experiences. Prefer
        // the AI-organized occurrence title, keeping older worlds compatible.
        !item.title.isEmpty ? item.title : (world.skill(id: item.skillId)?.name ?? item.text)
    }

}

private struct VerticalFootstepRouteShape: Shape {
    let count: Int

    static func point(for index: Int, in size: CGSize) -> CGPoint {
        let xPattern: [CGFloat] = [0.25, 0.42, 0.29, 0.46]
        return CGPoint(x: size.width * xPattern[index % xPattern.count], y: 48 + CGFloat(index) * 120)
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard count > 0 else { return path }
        path.move(to: Self.point(for: 0, in: rect.size))
        guard count > 1 else { return path }
        for index in 1..<count {
            let previous = Self.point(for: index - 1, in: rect.size)
            let next = Self.point(for: index, in: rect.size)
            path.addCurve(
                to: next,
                control1: CGPoint(x: previous.x, y: previous.y + 46),
                control2: CGPoint(x: next.x, y: next.y - 46)
            )
        }
        return path
    }
}

#Preview("Island exploration") {
    GrowPreviewHost { path in
        IslandOverviewView(
            domainID: GrowthWorld.canvas.orderedDomains[1].id,
            path: path
        )
    }
}
