import SwiftUI
import PhotosUI
import UIKit

struct IslandOverviewView: View {
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    let domainID: String
    @Binding var path: [GrowRoute]
    @State private var showsCalendar = false
    @State private var showsRecordPrompt = false
    @State private var recordDraftText = ""
    @State private var rewardStorageScenario = DemoStorage.activeScenario
    @State private var showsAllSkills = false
    @State private var pendingRewards: [IslandReward] = []
    @State private var rewardCelebrates = false

    private var domain: GrowthDomain? { appState.world.domain(id: domainID) }
    private var evidence: [GrowthEvidence] { appState.world.evidence(for: domainID) }
    private var spots: [GrowthSpotSnapshot] { appState.world.growthSpots(for: domainID) }
    private var energy: IslandEnergyState { appState.world.energyState(for: domainID) }
    private var isConstellation: Bool { theme.style == .constellation }
    private var constellationColor: Color { domain.map { ConstellationDetailPalette.color(for: $0) } ?? .white }
    private var hasUnreadLetter: Bool {
        appState.unreadLetterCount(domainID: domainID) > 0
    }
    @State private var selectedEvidenceID: String?

    var body: some View {
        ZStack {
            if domain != nil {
              ScrollViewReader { scrollProxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                    if isConstellation, let domain {
                        ConstellationDetailContent(domain: domain, evidence: evidence, energy: energy, world: appState.world, selectedEvidenceID: $selectedEvidenceID, onSelectStar: { id in
                            DispatchQueue.main.async {
                                withAnimation(.easeInOut(duration: 0.3)) { scrollProxy.scrollTo("constellation-skill-\(id)", anchor: .top) }
                            }
                        })
                    } else {
                        IslandExplorationScene(domain: domain, evidence: evidence, energy: energy, rewardFloor: appState.world.rewardFloors?[domainID] ?? 0)
                        IslandSkillOverview(
                            evidence: evidence,
                            world: appState.world,
                            selectedEvidenceID: $selectedEvidenceID,
                            showsAllSkills: $showsAllSkills
                        )
                    }
                    }
                    .padding(.horizontal, GrowMetrics.pagePadding)
                    .padding(.top, 18)
                    .padding(.bottom, 20)
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if isConstellation && !showsCalendar && !showsRecordPrompt {
                        constellationFooter
                    } else {
                        Color.clear.frame(height: 64).allowsHitTesting(false)
                    }
                }
              }
            } else {
                Text("この島は見つかりませんでした。")
                    .padding(24)
            }

            if !isConstellation && !showsCalendar && !showsRecordPrompt {
                HStack(alignment: .bottom) {
                    Button { showsCalendar = true } label: {
                        Image(systemName: "calendar")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(isConstellation ? constellationColor : theme.seaBlue)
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
                    .onTapGesture(perform: dismissRecordPrompt)
                    .transition(.opacity)
                GeometryReader { geometry in
                    ScrollView {
                        VStack(spacing: 0) {
                            recordDismissArea.frame(minHeight: 16, maxHeight: .infinity)
                            HStack(spacing: 0) {
                                recordDismissArea.frame(minWidth: 24, maxWidth: .infinity)
                                DailyPromptModal(
                                    isPresented: $showsRecordPrompt,
                                    preferredDomainID: domainID,
                                    marksDailyPromptSeen: false,
                                    initialText: recordDraftText,
                                    onInputUpdated: { recordDraftText = $0 },
                                    onRecordSaved: { _, _ in recordDraftText = "" }
                                )
                                .frame(width: max(0, min(360, geometry.size.width - 48)))
                                recordDismissArea.frame(minWidth: 24, maxWidth: .infinity)
                            }
                            recordDismissArea.frame(minHeight: 16, maxHeight: .infinity)
                        }
                        .frame(minHeight: geometry.size.height)
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .background { recordDismissArea }
                }
                .transition(.scale(scale: 0.96).combined(with: .opacity))
                .zIndex(2)
            } else if showsCalendar, let domain {
                IslandCalendarOverlay(
                    title: domain.name,
                    evidence: evidence,
                    world: appState.world,
                    onDismiss: { showsCalendar = false }
                )
                .foregroundStyle(theme.text)
                .tint(isConstellation ? theme.seaBlue : nil)
                .zIndex(1)
            }

            if !showsCalendar && !showsRecordPrompt, let reward = pendingRewards.first {
                Color.black.opacity(0.22)
                    .ignoresSafeArea()
                    .onTapGesture { dismissReward() }
                    .zIndex(3)
                IslandRewardCelebration(reward: reward, isAnimated: rewardCelebrates, onDismiss: dismissReward)
                    .padding(.horizontal, 36)
                    .zIndex(4)
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.84), value: showsCalendar)
        .animation(.easeInOut(duration: 0.2), value: showsRecordPrompt)
        .foregroundStyle(isConstellation ? Color.white : theme.text)
        .background {
            if isConstellation {
                LinearGradient(colors: [Color(red: 0.07, green: 0.11, blue: 0.20), Color(red: 0.025, green: 0.045, blue: 0.10)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            } else { GrowSeaBackground() }
        }
        .tint(isConstellation ? constellationColor : nil)
        .toolbarColorScheme(isConstellation ? .dark : nil, for: .navigationBar)
        .toolbar(.visible, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 1) {
                    Text(domain?.name ?? "Island")
                        .font(.system(size: 21, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                    if !isConstellation {
                        Text("Level \(energy.level)")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.secondaryText)
                    }
                }
                .padding(.top, 10)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showsRecordPrompt = true
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(isConstellation ? constellationColor : theme.seaBlue)
                        .frame(width: 42, height: 42)
                }
                .accessibilityLabel("記録を追加")
            }
        }
        .onAppear { checkRewardUnlocks() }
        .onChange(of: energy.lifetimeEnergy) { _, _ in checkRewardUnlocks() }
        .onChange(of: pendingRewards.first?.id) { _, id in
            rewardCelebrates = false
            guard id != nil else { return }
            withAnimation(.spring(response: 0.55, dampingFraction: 0.65)) { rewardCelebrates = true }
        }
    }

    private var constellationFooter: some View {
        HStack {
            Button { showsCalendar = true } label: {
                Image(systemName: "calendar").font(.system(size: 22, weight: .medium)).frame(width: 52, height: 52)
            }.accessibilityLabel("記録のカレンダー")
            Spacer()
            Button { path.append(.aiLetters(domainID: domainID)) } label: {
                Image(systemName: "envelope.fill").font(.system(size: 22, weight: .medium))
                    .frame(width: 52, height: 52)
                    .overlay(alignment: .topTrailing) {
                        if hasUnreadLetter { Circle().fill(Color.red).frame(width: 8, height: 8).padding(7) }
                    }
            }.accessibilityLabel("AIからの手紙")
                .accessibilityHint("この島の振り返りの手紙を開きます")
        }
        .buttonStyle(.plain).foregroundStyle(constellationColor)
        .padding(.horizontal, 20)
        .background(Color(red: 0.025, green: 0.045, blue: 0.10))
    }

    private var recordDismissArea: some View {
        Color.clear.contentShape(Rectangle()).onTapGesture(perform: dismissRecordPrompt)
    }

    private func dismissRecordPrompt() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        showsRecordPrompt = false
    }

    private func checkRewardUnlocks() {
        guard ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1" else { return }
        let key = DemoStorage.key("grow.island.rewardHighWater.v2.\(domainID)", scenario: rewardStorageScenario)
        let defaults = UserDefaults.standard
        let current = max(0, energy.lifetimeEnergy)
        let priorFloor: Int
        if let id = appState.lastEvidenceID, evidence.contains(where: { $0.id == id }),
           let beforeSave = appState.lastRewardFloorBeforeSave {
            priorFloor = beforeSave
        } else {
            priorFloor = max(current, appState.world.rewardFloors?[domainID] ?? 0)
        }
        let previous = max(priorFloor, defaults.object(forKey: key) == nil ? 0 : defaults.integer(forKey: key))
        pendingRewards.append(contentsOf: IslandReward.unlocked(between: previous, and: current))
        defaults.set(max(previous, current), forKey: key)
    }

    private func dismissReward() {
        guard !pendingRewards.isEmpty else { return }
        withAnimation(.easeInOut(duration: 0.22)) { _ = pendingRewards.removeFirst() }
    }

}

private enum ConstellationDetailPalette {
    static func color(for domain: GrowthDomain) -> Color {
        let colors: [Color] = [Color(red: 235/255, green: 211/255, blue: 147/255), Color(red: 145/255, green: 185/255, blue: 231/255), Color(red: 146/255, green: 210/255, blue: 177/255), Color(red: 195/255, green: 166/255, blue: 226/255), Color(red: 227/255, green: 160/255, blue: 188/255), Color(red: 232/255, green: 172/255, blue: 124/255)]
        return colors[ConstellationLayout.sector(for: domain)]
    }
}

private struct ConstellationDetailContent: View {
    let domain: GrowthDomain
    let evidence: [GrowthEvidence]
    let energy: IslandEnergyState
    let world: GrowthWorld
    @Binding var selectedEvidenceID: String?
    let onSelectStar: (String) -> Void
    @State private var selectedSkillID: String?
    @State private var showsAllSkills = false
    private var color: Color { ConstellationDetailPalette.color(for: domain) }
    private var skills: [GrowthSkill] {
        world.skills.filter { $0.domainId == domain.id }.sorted { $0.id < $1.id }
    }
    private var selection: GrowthSkill? { skills.first { $0.id == selectedSkillID } }
    private var milestoneIDs: Set<String> {
        var ids = Set<String>(), total = 0
        for item in evidence.sorted(by: { $0.createdAt == $1.createdAt ? $0.id < $1.id : $0.createdAt < $1.createdAt }) {
            let before = total
            total += max(0, item.energyValue)
            if IslandEnergyState(lifetimeEnergy: before).level < IslandEnergyState(lifetimeEnergy: total).level || !IslandReward.unlocked(between: before, and: total).isEmpty { ids.insert(item.id) }
        }
        return ids
    }
    private var beforeDate: Date { max(domain.createdAt, Calendar.current.date(byAdding: .month, value: -3, to: .now) ?? domain.createdAt) }
    private var beforeEvidence: [GrowthEvidence] {
        domain.createdAt >= beforeDate ? [] : evidence.filter { $0.createdAt <= beforeDate }
    }

    var body: some View {
        let milestoneRecords = milestoneIDs
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Lv. \(energy.level)").foregroundStyle(color)
                    Spacer()
                    Text(energy.nextLevelThreshold == nil ? "今の景色を楽しもう" : "次のステージ：Lv. \(energy.level + 1)")
                        .foregroundStyle(.white.opacity(0.78))
                }.font(.system(size: 14, weight: .semibold, design: .rounded))
                if energy.nextLevelThreshold != nil {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.14))
                        Capsule().fill(color.opacity(0.85)).frame(width: proxy.size.width * energy.progress)
                    }
                }.frame(height: 7).accessibilityLabel("次のステージへの進み具合").accessibilityValue("\(Int(energy.progress * 100))パーセント")
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("成長の星座").font(.system(size: 18, weight: .bold, design: .rounded))
                if skills.isEmpty {
                    Text("足跡を残すと、ここに星座が生まれます。")
                        .font(.system(size: 14)).foregroundStyle(.white.opacity(0.7)).frame(maxWidth: .infinity, minHeight: 120)
                } else {
                    DetailStarField(skills: skills, evidence: evidence, milestones: milestoneRecords, color: color, selectedID: selection?.id, interactive: true) { id in
                        guard evidence.contains(where: { $0.skillId == id }) else { return }
                        selectedSkillID = selectedSkillID == id ? nil : id
                        selectedEvidenceID = nil
                        let ordered = skills.filter { skill in evidence.contains { $0.skillId == skill.id } }.sorted { a, b in
                            (evidence.filter { $0.skillId == a.id }.map(\.date).max() ?? .distantPast) >
                            (evidence.filter { $0.skillId == b.id }.map(\.date).max() ?? .distantPast)
                        }
                        if selectedSkillID != nil && !ordered.prefix(4).contains(where: { $0.id == id }) { showsAllSkills = true }
                        if selectedSkillID != nil { onSelectStar(id) }
                    }
                    .frame(height: CGFloat(max(1, (skills.count + 1) / 2)) * 138)
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("星の変化").font(.system(size: 16, weight: .bold, design: .rounded))
                HStack(alignment: .top, spacing: 10) {
                    comparison(label: domain.createdAt >= beforeDate ? "はじまり" : "3ヶ月前", records: beforeEvidence, milestones: milestoneRecords)
                    Image(systemName: "arrow.right").foregroundStyle(color.opacity(0.75)).padding(.top, 53)
                    comparison(label: "今", records: evidence, milestones: milestoneRecords)
                }
            }

            IslandSkillOverview(evidence: evidence, world: world, selectedEvidenceID: $selectedEvidenceID,
                                showsAllSkills: $showsAllSkills, constellationSelection: $selectedSkillID,
                                constellationColor: color, milestoneIDs: milestoneRecords)
        }
    }

    private func comparison(label: String, records: [GrowthEvidence], milestones: Set<String>) -> some View {
        let level = IslandEnergyState(lifetimeEnergy: records.reduce(0) { $0 + max(0, $1.energyValue) }).level
        return VStack(spacing: 4) {
            Text(label).font(.system(size: 12, weight: .semibold))
            DetailStarField(skills: skills, evidence: records, milestones: milestones, color: color, selectedID: nil, interactive: false) { _ in }
                .frame(height: 110).clipped().accessibilityHidden(true)
            Text("Lv. \(level) · 足跡 \(records.count)").font(.system(size: 11))
        }.foregroundStyle(.white.opacity(0.72)).frame(maxWidth: .infinity)
            .accessibilityElement(children: .ignore).accessibilityLabel("\(label)、レベル\(level)、足跡\(records.count)件")
    }
}

private struct DetailStarField: View {
    let skills: [GrowthSkill]
    let evidence: [GrowthEvidence]
    let milestones: Set<String>
    let color: Color
    let selectedID: String?
    let interactive: Bool
    let onSelect: (String) -> Void

    private var rows: Int { max(1, (skills.count + 1) / 2) }

    private func anchor(index: Int) -> CGPoint {
        let hash = ConstellationLayout.stableHash(skills[index].id + ".detail-anchor")
        let jitterX = (CGFloat(hash % 1000) / 1000 - 0.5) * 0.07
        let jitterY = (CGFloat((hash >> 12) % 1000) / 1000 - 0.5) * 0.14
        return CGPoint(x: (index.isMultiple(of: 2) ? 0.25 : 0.75) + jitterX,
                       y: (CGFloat(index / 2) + 0.42 + jitterY) / CGFloat(rows))
    }

    private func position(for item: GrowthEvidence, skillIndex: Int) -> CGPoint {
        let hash = ConstellationLayout.stableHash(item.id + ".detail-star")
        let center = anchor(index: skillIndex)
        let angle = Double(hash % 10000) / 10000 * 2 * Double.pi
        let radius = sqrt(Double((hash >> 18) % 10000) / 10000)
        let x = CGFloat(cos(angle) * radius) * 0.16
        let y = CGFloat(sin(angle) * radius) * 0.24 / CGFloat(rows)
        return CGPoint(x: center.x + x, y: center.y + y)
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                Canvas { context, _ in
                    var arc = Path()
                    arc.move(to: CGPoint(x: -size.width * 0.04, y: size.height * 0.32))
                    arc.addCurve(to: CGPoint(x: size.width * 1.04, y: size.height * 0.70),
                                 control1: CGPoint(x: size.width * 0.35, y: size.height * 0.07),
                                 control2: CGPoint(x: size.width * 0.68, y: size.height * 0.94))
                    context.stroke(arc, with: .color(color.opacity(0.10)), lineWidth: 0.6)
                    for (index, skill) in skills.enumerated() {
                        let records = evidence.filter { $0.skillId == skill.id }
                        let chosen = Array(records.sorted { ConstellationLayout.stableHash($0.id + ".outline") < ConstellationLayout.stableHash($1.id + ".outline") }.prefix(3))
                        let outlineIDs = Set(chosen.map(\.id))
                        func absolute(_ item: GrowthEvidence) -> CGPoint {
                            let p = position(for: item, skillIndex: index)
                            return CGPoint(x: p.x * size.width, y: p.y * size.height)
                        }
                        let points = chosen.map(absolute).sorted { $0.x < $1.x }
                        if points.count > 1 {
                            var line = Path(); line.move(to: points[0]); for point in points.dropFirst() { line.addLine(to: point) }
                            context.stroke(line, with: .color(color.opacity(interactive && selectedID == skill.id ? 0.75 : 0.38)), lineWidth: interactive ? 0.8 : 0.5)
                        }
                        if interactive && selectedID == skill.id && !records.isEmpty {
                            let a = anchor(index: index)
                            let r: CGFloat = min(size.width * 0.16, size.height / CGFloat(rows) * 0.35)
                            context.fill(Path(ellipseIn: CGRect(x: a.x*size.width-r, y: a.y*size.height-r, width: r*2, height: r*2)),
                                         with: .radialGradient(Gradient(colors: [color.opacity(0.10), .clear]), center: CGPoint(x: a.x*size.width, y: a.y*size.height), startRadius: 0, endRadius: r))
                        }
                        for item in records {
                            let p = absolute(item)
                            let isMilestone = milestones.contains(item.id), isOutline = outlineIDs.contains(item.id)
                            let radius: CGFloat = interactive ? (isMilestone ? 3 : isOutline ? 2 : 0.8) : (isMilestone ? 1.6 : 0.6)
                            context.fill(Path(ellipseIn: CGRect(x: p.x-radius, y: p.y-radius, width: radius*2, height: radius*2)), with: .color(color.opacity(isOutline || isMilestone ? 0.95 : 0.3)))
                            if isMilestone && interactive {
                                var rays = Path(); rays.move(to: CGPoint(x: p.x-5, y: p.y)); rays.addLine(to: CGPoint(x: p.x+5, y: p.y)); rays.move(to: CGPoint(x: p.x, y: p.y-5)); rays.addLine(to: CGPoint(x: p.x, y: p.y+5))
                                context.stroke(rays, with: .color(color.opacity(0.7)), lineWidth: 0.6)
                            }
                        }
                    }
                }.allowsHitTesting(false).accessibilityHidden(true)
                if interactive {
                    ForEach(Array(skills.enumerated()), id: \.element.id) { index, skill in
                        let p = anchor(index: index)
                        Button { onSelect(skill.id) } label: {
                            VStack {
                                Spacer(minLength: 0)
                                Text(verbatim: skill.name).font(.system(size: 12, weight: selectedID == skill.id ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(selectedID == skill.id ? color : .white.opacity(0.76))
                                    .lineLimit(2).multilineTextAlignment(.center)
                            }
                            .frame(width: size.width * 0.43, height: size.height / CGFloat(rows) * 0.82)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .position(x: p.x * size.width, y: (p.y + 0.08 / CGFloat(rows)) * size.height)
                        .accessibilityLabel("\(skill.name)、足跡\(evidence.filter { $0.skillId == skill.id }.count)件")
                        .accessibilityAddTraits(selectedID == skill.id ? .isSelected : [])
                    }
                }
            }
        }
    }
}

private struct IslandExplorationScene: View {
    let domain: GrowthDomain?
    let evidence: [GrowthEvidence]
    let energy: IslandEnergyState
    let rewardFloor: Int

    var body: some View {
        VStack(spacing: 14) {
            IslandEnergyHeader(state: energy, rewardFloor: rewardFloor)
            if let domain {
                IslandBeforeNowComparison(domain: domain, evidence: evidence, current: energy)
            }
        }
        .frame(maxWidth: .infinity)
    }

}

private struct IslandEnergyHeader: View {
    @Environment(\.growTheme) private var theme
    let state: IslandEnergyState
    let rewardFloor: Int

    private var nextReward: IslandReward? {
        IslandReward.all.first { $0.threshold > max(state.lifetimeEnergy, rewardFloor) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Lv. \(state.level)")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
                Spacer()
                Text(state.nextLevelThreshold == nil ? "今の景色を楽しもう" : "次のステージ：Lv. \(state.level + 1)")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(theme.text)
            }
            if state.nextLevelThreshold != nil {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.7))
                    Capsule()
                        .fill(LinearGradient(colors: [theme.energyStart, theme.sand], startPoint: .leading, endPoint: .trailing))
                        .frame(width: proxy.size.width * state.progress)
                }
            }
            .frame(height: 13)
            .accessibilityLabel("次のステージへの進み具合")
            .accessibilityValue("\(Int(state.progress * 100))パーセント")
            }
            if let reward = nextReward {
                HStack(spacing: 9) {
                    BundlePNGImage(name: reward.imageName).scaledToFit().frame(width: 42, height: 42).opacity(0.72)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("次に生まれる景色")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(theme.secondaryText)
                        Text(verbatim: reward.title)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                    }
                }
            }
        }
    }
}

private struct IslandRewardCelebration: View {
    @Environment(\.growTheme) private var theme
    let reward: IslandReward
    let isAnimated: Bool
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 20, weight: .semibold)).foregroundStyle(theme.seaBlue)
            Text("新しい景色が生まれました")
                .font(.system(size: 17, weight: .bold, design: .rounded))
            BundlePNGImage(name: reward.imageName)
                .scaledToFit()
                .frame(height: 145)
                .scaleEffect(isAnimated ? 1 : 0.82)
                .opacity(isAnimated ? 1 : 0.45)
            Text(verbatim: reward.title)
                .font(.system(size: 16, weight: .bold, design: .rounded))
            Button("うれしい！", action: onDismiss)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 42)
                .background(theme.primary, in: Capsule())
                .padding(.top, 4)
        }
        .padding(22)
        .frame(maxWidth: 330)
        .background(theme.adaptiveWhite.opacity(0.96), in: RoundedRectangle(cornerRadius: 25))
        .overlay(RoundedRectangle(cornerRadius: 25).stroke(Color.white, lineWidth: 1))
        .shadow(color: theme.seaBlue.opacity(0.18), radius: 18, y: 8)
        .accessibilityElement(children: .contain)
    }
}

private struct IslandCalendarOverlay: View {
    @Environment(\.growTheme) private var theme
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
                            .foregroundStyle(theme.secondaryText)
                            .frame(width: 30, height: 30)
                            .background(theme.adaptiveWhite.opacity(0.56), in: Circle())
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
                            .foregroundStyle(theme.text)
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
                            .foregroundStyle(theme.secondaryText)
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
                                        .fill(entries.isEmpty ? Color.clear : theme.seaBlue)
                                        .frame(width: 5, height: 5)
                                }
                                .frame(maxWidth: .infinity, minHeight: 34)
                                .foregroundStyle(isSelected ? (theme.isConstellation ? theme.background : Color.white) : theme.text)
                                .background(
                                    isSelected ? theme.seaBlue.opacity(0.68) : Color.clear,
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
                            .foregroundStyle(theme.seaBlue)
                        if selectedEntries.isEmpty {
                            Text("この日の記録はありません。")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(theme.secondaryText)
                        } else {
                            ScrollView(showsIndicators: false) {
                                VStack(alignment: .leading, spacing: 8) {
                                    ForEach(selectedEntries) { item in
                                        Text("\(!item.title.isEmpty ? item.title : (world.skill(id: item.skillId)?.name ?? "記録")) — \(item.text)")
                                            .font(.system(size: 12, weight: .medium, design: .rounded))
                                            .foregroundStyle(theme.text.opacity(0.80))
                                            .lineLimit(2)
                                    }
                                }
                            }
                            .frame(maxHeight: 86)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(theme.adaptiveWhite.opacity(0.52), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            .padding(22)
            .frame(width: min(340, max(276, proxy.size.width - 40)))
            .background(theme.isConstellation ? theme.surface : Color(red: 0.90, green: 0.97, blue: 0.99).opacity(0.97), in: RoundedRectangle(cornerRadius: 25, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 25, style: .continuous).stroke(Color.white.opacity(0.90), lineWidth: 1.3))
            .shadow(color: theme.shadow.opacity(0.82), radius: 24, y: 13)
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
    @Environment(\.growTheme) private var theme
    var body: some View {
        ZStack {
            Capsule()
                .stroke(Color.white.opacity(0.38), lineWidth: 1.2)
            Capsule()
                .stroke(theme.primary.opacity(0.12), lineWidth: 1)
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
    @Environment(\.growTheme) private var theme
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
                        .shadow(color: theme.primary.opacity(0.32), radius: 12)
                }
            }
            .scaleEffect(selected ? 1.12 : 1)
    }
}

private struct IslandLantern: View {
    @Environment(\.growTheme) private var theme
    let stage: GrowthSpotStage
    let size: CGFloat

    var body: some View {
        ZStack(alignment: .bottom) {
            Capsule()
                .fill(theme.text.opacity(0.42))
                .frame(width: size * 0.10, height: size * 0.66)
            ZStack {
                Circle()
                    .fill(Color.yellow.opacity(stage == .seed ? 0.18 : 0.34))
                    .frame(width: size * 0.72, height: size * 0.72)
                    .blur(radius: 5)
                RoundedRectangle(cornerRadius: size * 0.12, style: .continuous)
                    .fill(stage == .seed ? theme.warmWhite.opacity(0.88) : Color.yellow.opacity(0.86))
                    .frame(width: size * 0.36, height: size * 0.42)
                    .overlay(RoundedRectangle(cornerRadius: size * 0.12).stroke(theme.text.opacity(0.26), lineWidth: 1))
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
    @Environment(\.growTheme) private var theme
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
                    .foregroundStyle(theme.primary)
                    .offset(x: -size * 0.26, y: -size * 0.04)
            }
        }
        .frame(width: size, height: size)
    }
}

private struct IslandMarker: View {
    @Environment(\.growTheme) private var theme
    let stage: GrowthSpotStage
    let size: CGFloat

    var body: some View {
        ZStack(alignment: .bottom) {
            Ellipse()
                .fill(theme.text.opacity(0.12))
                .frame(width: size * 0.82, height: size * 0.24)
            Image(systemName: stage == .blooming ? "camera.macro" : stage == .seed ? "circle.fill" : "leaf.circle.fill")
                .font(.system(size: size * 0.63, weight: .semibold))
                .foregroundStyle(stage == .seed ? theme.seaBlue.opacity(0.68) : theme.primary)
                .offset(y: -size * 0.12)
                .shadow(color: Color.white.opacity(0.8), radius: 3)
        }
        .frame(width: size, height: size)
    }
}

private struct AIMessageObject: View {
    @Environment(\.growTheme) private var theme
    let isLoading: Bool
    let selected: Bool

    var body: some View {
        Image(systemName: isLoading ? "sparkles" : "envelope.fill")
            .font(.system(size: 26, weight: .medium))
            .foregroundStyle(theme.seaBlue)
            .shadow(color: Color.white.opacity(0.90), radius: 5)
            .frame(width: 52, height: 52)
        .scaleEffect(selected ? 1.08 : 1)
        .opacity(isLoading ? 0.70 : 1)
    }
}

private struct AIConversationBubble: View {
    @Environment(\.growTheme) private var theme
    let text: String
    let isUnread: Bool
    @State private var isPulsing = false

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Text(verbatim: text)
                .font(.system(size: 10, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.seaBlue)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(theme.adaptiveWhite.opacity(0.94), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).stroke(theme.softBlue.opacity(0.92), lineWidth: 1))
            SpeechBubbleTail()
                .fill(Color.white.opacity(0.94))
                .frame(width: 10, height: 8)
                .offset(x: -12, y: 6)
        }
        .shadow(color: theme.seaBlue.opacity(0.10), radius: 5, y: 2)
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
    @Environment(\.growTheme) private var theme
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(theme.primary)
                .padding(.top, 2)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: title)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                Text(verbatim: message)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
                    .lineLimit(3)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.adaptiveWhite.opacity(0.48), in: Capsule(style: .continuous))
        .overlay(Capsule(style: .continuous).stroke(Color.white.opacity(0.68), lineWidth: 1))
    }
}

private struct IslandSkillOverview: View {
    @Environment(\.growTheme) private var theme
    let evidence: [GrowthEvidence]
    let world: GrowthWorld
    @Binding var selectedEvidenceID: String?
    @Binding var showsAllSkills: Bool
    @State private var selectedSkillID: String?
    var constellationSelection: Binding<String?>? = nil
    var constellationColor: Color? = nil
    var milestoneIDs: Set<String> = []
    private var activeSkillID: String? { constellationSelection?.wrappedValue ?? selectedSkillID }

    private var skills: [GrowthSkill] {
        world.skills.filter { skill in evidence.contains { $0.skillId == skill.id } }
            .sorted { a, b in
                (evidence.filter { $0.skillId == a.id }.map(\.date).max() ?? .distantPast) >
                (evidence.filter { $0.skillId == b.id }.map(\.date).max() ?? .distantPast)
            }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("成長の軌跡", systemImage: "leaf")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(constellationColor == nil ? theme.text : Color.white)
            if skills.isEmpty {
                Text("足跡が増えると、ここにSkillが並びます。")
                    .font(.system(size: 13)).foregroundStyle(constellationColor == nil ? theme.secondaryText : Color.white.opacity(0.7))
            }
            ForEach(showsAllSkills ? skills : Array(skills.prefix(4))) { skill in
                let items = evidence.filter { $0.skillId == skill.id }.sorted { $0.date > $1.date }
                let duration = GrowthDurationText.total(items.map(\.durationMinutes))
                VStack(alignment: .leading, spacing: 6) {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            selectedEvidenceID = nil
                            let next = activeSkillID == skill.id ? nil : skill.id
                            if let constellationSelection { constellationSelection.wrappedValue = next }
                            else { selectedSkillID = next }
                        }
                    } label: {
                        HStack(spacing: 10) {
                            if let constellationColor {
                                SkillConstellationThumbnail(evidence: items, color: constellationColor, milestones: milestoneIDs)
                                    .frame(width: 42, height: 32).accessibilityHidden(true)
                            } else {
                                Image(systemName: "sparkle").foregroundStyle(theme.seaBlue)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(verbatim: skill.name).font(.system(size: 14, weight: .bold, design: .rounded))
                                Text(verbatim: "足跡 \(items.count)" + (duration.map { " · \($0)" } ?? ""))
                                    .font(.system(size: 11)).foregroundStyle(constellationColor == nil ? theme.secondaryText : Color.white.opacity(0.64))
                            }
                            Spacer()
                            Image(systemName: activeSkillID == skill.id ? "chevron.up" : "chevron.down")
                                .font(.system(size: 11, weight: .bold)).foregroundStyle(constellationColor ?? theme.seaBlue)
                        }
                        .padding(12)
                        .foregroundStyle(constellationColor == nil ? theme.text : Color.white)
                        .background(constellationColor == nil ? Color.white.opacity(0.60) : Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 15))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("skill.\(skill.name)")
                    .accessibilityValue(activeSkillID == skill.id ? "expanded" : "collapsed")
                    if activeSkillID == skill.id {
                        if let constellationColor {
                            ConstellationGrowthTrail(evidence: items, color: constellationColor, milestoneIDs: milestoneIDs, selectedEvidenceID: $selectedEvidenceID)
                        } else {
                            FootstepPathView(evidence: items, world: world, selectedEvidenceID: $selectedEvidenceID)
                        }
                    }
                }
                .id("constellation-skill-\(skill.id)")
            }
            if skills.count > 4 {
                Button(showsAllSkills ? "閉じる" : "すべてのSkillを見る（\(skills.count)）") { showsAllSkills.toggle() }
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(constellationColor ?? theme.seaBlue)
            }
        }
    }

}

private struct SkillConstellationThumbnail: View {
    let evidence: [GrowthEvidence]
    let color: Color
    let milestones: Set<String>

    var body: some View {
        Canvas { context, size in
            func point(_ item: GrowthEvidence) -> CGPoint {
                let hash = ConstellationLayout.stableHash(item.id + ".detail-star")
                let angle = Double(hash % 10000) / 10000 * 2 * Double.pi
                let radius = sqrt(Double((hash >> 18) % 10000) / 10000)
                return CGPoint(x: size.width * (0.5 + CGFloat(cos(angle) * radius) * 0.42),
                               y: size.height * (0.5 + CGFloat(sin(angle) * radius) * 0.38))
            }
            let chosen = Array(evidence.sorted { ConstellationLayout.stableHash($0.id + ".outline") < ConstellationLayout.stableHash($1.id + ".outline") }.prefix(3))
            let outline = chosen.map(point).sorted { $0.x < $1.x }
            if outline.count > 1 {
                var path = Path(); path.move(to: outline[0]); for p in outline.dropFirst() { path.addLine(to: p) }
                context.stroke(path, with: .color(color.opacity(0.65)), lineWidth: 0.65)
            }
            let outlineIDs = Set(chosen.map(\.id))
            for item in evidence {
                let p = point(item)
                let prominent = milestones.contains(item.id) || outlineIDs.contains(item.id)
                let radius: CGFloat = milestones.contains(item.id) ? 1.8 : outlineIDs.contains(item.id) ? 1.25 : 0.4
                context.fill(Path(ellipseIn: CGRect(x: p.x-radius, y: p.y-radius, width: radius*2, height: radius*2)), with: .color(color.opacity(prominent ? 0.95 : 0.3)))
            }
        }
    }
}

/// One node per saved record, ordered by the date the action occurred.
private struct ConstellationGrowthTrail: View {
    let evidence: [GrowthEvidence]
    let color: Color
    let milestoneIDs: Set<String>
    @Binding var selectedEvidenceID: String?
    @State private var showsAll = false

    private var orderedEvidence: [GrowthEvidence] {
        evidence.sorted { a, b in
            if a.occurredAt != b.occurredAt { return a.occurredAt < b.occurredAt }
            if a.createdAt != b.createdAt { return a.createdAt < b.createdAt }
            return a.id < b.id
        }
    }

    private func nodeX(_ item: GrowthEvidence) -> CGFloat {
        let hash = ConstellationLayout.stableHash(item.id + ".timeline")
        return 20 + CGFloat(hash % 6000) / 100
    }

    var body: some View {
        let ordered = orderedEvidence
        let records = showsAll ? ordered : Array(ordered.suffix(6))
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(records.enumerated()), id: \.element.id) { index, item in
                    let expanded = selectedEvidenceID == item.id
                    let milestone = milestoneIDs.contains(item.id)
                    let title = item.title.isEmpty ? item.text : item.title
                    let x = nodeX(item)
                    HStack(alignment: .top, spacing: 8) {
                        ZStack(alignment: .topLeading) {
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) { selectedEvidenceID = expanded ? nil : item.id }
                            } label: {
                                ZStack {
                                    if milestone {
                                        Image(systemName: "sparkle").font(.system(size: 16, weight: .medium)).foregroundStyle(color)
                                    } else {
                                        Circle().fill(color.opacity(expanded ? 1 : 0.86)).frame(width: 7, height: 7)
                                            .shadow(color: color.opacity(0.55), radius: expanded ? 6 : 3)
                                    }
                                    if expanded { Circle().stroke(color.opacity(0.68), lineWidth: 0.8).frame(width: 22, height: 22) }
                                }.frame(width: 36, height: 36).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .anchorPreference(key: TrailNodeAnchors.self, value: .center) { [item.id: $0] }
                            .position(x: x, y: 18)
                            .accessibilityLabel("\(title)、\(item.occurredAt.monthDayText)")
                            .accessibilityHint("触れると記録を開きます")
                        }.frame(width: 100, height: 36)
                        EvidenceDisclosure(item: item, title: title, selectedEvidenceID: $selectedEvidenceID, accent: color, dark: true, milestone: milestone)
                    }
                    .foregroundStyle(Color.white.opacity(0.92))
                    .padding(.bottom, index == records.count - 1 ? 0 : 18)
                }
            }
            .backgroundPreferenceValue(TrailNodeAnchors.self) { anchors in
                GeometryReader { proxy in
                    Path { path in
                        for (index, item) in records.enumerated() {
                            guard let anchor = anchors[item.id] else { continue }
                            let point = proxy[anchor]
                            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                        }
                    }.stroke(color.opacity(0.55), style: StrokeStyle(lineWidth: 0.9, lineCap: .round, lineJoin: .round))
                }.allowsHitTesting(false)
            }
            if ordered.count > 6 {
                Button(showsAll ? "最近の6件に戻す" : "すべて見る（\(ordered.count)）") {
                    withAnimation(.easeInOut(duration: 0.2)) { showsAll.toggle(); selectedEvidenceID = nil }
                }
                .font(.system(size: 12, weight: .semibold)).foregroundStyle(color)
                .padding(.leading, 108).padding(.top, 12)
            }
        }.padding(.vertical, 8)
    }
}

private struct TrailNodeAnchors: PreferenceKey {
    static var defaultValue: [String: Anchor<CGPoint>] = [:]
    static func reduce(value: inout [String: Anchor<CGPoint>], nextValue: () -> [String: Anchor<CGPoint>]) { value.merge(nextValue(), uniquingKeysWith: { _, new in new }) }
}

struct EditablePhoto: Identifiable {
    let id: String
    let image: UIImage?
}

struct PhotoRemovalStrip: View {
    let photos: [EditablePhoto]
    let remove: (String) -> Void
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(photos) { photo in
                    ZStack(alignment: .topTrailing) {
                        Group {
                            if let image = photo.image { Image(uiImage: image).resizable().scaledToFill() }
                            else { Image(systemName: "photo.badge.exclamationmark").foregroundStyle(.secondary) }
                        }.frame(width: 54, height: 54).clipped().clipShape(RoundedRectangle(cornerRadius: 8))
                        Button { remove(photo.id) } label: {
                            Image(systemName: "xmark.circle.fill").foregroundStyle(.white, .black.opacity(0.65))
                        }.buttonStyle(.plain).accessibilityLabel("写真を削除").accessibilityIdentifier("photo.remove.\(photo.id)")
                    }
                }
            }
        }.frame(height: 54)
    }
}

struct EvidenceAttachments: View {
    @EnvironmentObject private var appState: GrowAppState
    let ids: [String]
    @State private var selected = 0
    @State private var showingGallery = false

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Array(ids.enumerated()), id: \.element) { index, id in
                    Button {
                        selected = index
                        showingGallery = true
                    } label: {
                        thumbnail(id).frame(width: 64, height: 64).clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 9))
                    }.buttonStyle(.plain).accessibilityLabel("写真 \(index + 1)")
                }
            }
        }
        .fullScreenCover(isPresented: $showingGallery) {
            ZStack(alignment: .topTrailing) {
                Color.black.ignoresSafeArea()
                TabView(selection: $selected) {
                    ForEach(Array(ids.enumerated()), id: \.element) { index, id in
                        fullImage(id).tag(index)
                    }
                }.tabViewStyle(.page)
                Button("閉じる") { showingGallery = false }
                    .accessibilityIdentifier("evidence.gallery.close")
                    .foregroundStyle(.white).padding(20)
            }
        }
    }

    @ViewBuilder private func thumbnail(_ id: String) -> some View {
        if let url = appState.attachmentURL(id), let image = UIImage(contentsOfFile: url.path) {
            Image(uiImage: image).resizable().scaledToFill()
        } else {
            Image(systemName: "photo.badge.exclamationmark").foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private func fullImage(_ id: String) -> some View {
        if let url = appState.attachmentURL(id), let image = UIImage(contentsOfFile: url.path) {
            Image(uiImage: image).resizable().scaledToFit().padding()
                .accessibilityIdentifier("evidence.gallery.image.\(id)")
        } else {
            Text("写真を読み込めませんでした").foregroundStyle(.white)
        }
    }
}

struct EvidenceManagementMenu: View {
    @EnvironmentObject private var appState: GrowAppState
    let item: GrowthEvidence
    @State private var editing = false
    @State private var confirmsDeletion = false
    @State private var errorMessage: String?

    var body: some View {
        Menu {
            Button("編集する") { editing = true }
            Button("削除する", role: .destructive) { confirmsDeletion = true }
        } label: { Image(systemName: "ellipsis").padding(8).contentShape(Rectangle()) }
        .accessibilityLabel("記録の操作")
        .confirmationDialog("この足跡を削除しますか？", isPresented: $confirmsDeletion, titleVisibility: .visible) {
            Button("削除する", role: .destructive) {
                do { try appState.removeEvidence(id: item.id) }
                catch { errorMessage = "記録を削除できませんでした。データを確認してもう一度お試しください。" }
            }
            Button("キャンセル", role: .cancel) {}
        }
        .alert("記録の操作", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("閉じる") { errorMessage = nil }
        } message: { Text(errorMessage ?? "") }
        .sheet(isPresented: $editing) { EvidenceEditor(item: item) }
    }
}

private struct EvidenceEditor: View {
    @EnvironmentObject private var appState: GrowAppState
    @Environment(\.growTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    let item: GrowthEvidence
    @State private var title: String
    @State private var detail: String
    @State private var date: Date
    @State private var duration: Int?
    @State private var domainID = ""
    @State private var skillID: String
    @State private var retainedIDs: [String]
    @State private var picked: [PhotosPickerItem] = []
    @State private var photos: [Data] = []
    @State private var errorMessage: String?
    @State private var loading = false
    @State private var photoLoadingFailed = false

    init(item: GrowthEvidence) {
        self.item = item
        _title = State(initialValue: item.title)
        _detail = State(initialValue: item.text)
        _date = State(initialValue: item.occurredAt)
        _duration = State(initialValue: item.durationMinutes)
        _skillID = State(initialValue: item.skillId)
        _retainedIDs = State(initialValue: item.attachmentIDs ?? [])
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("経験", text: $title)
                TextField("詳細", text: $detail, axis: .vertical).lineLimit(2...8)
                Picker("島", selection: $domainID) {
                    ForEach(appState.world.orderedDomains) { domain in Text(domain.name).tag(domain.id) }
                }.onChange(of: domainID) { _, id in
                    if appState.world.skill(id: skillID)?.domainId != id {
                        skillID = appState.world.skills.first(where: { $0.domainId == id })?.id ?? ""
                    }
                }
                Picker("Skill", selection: $skillID) {
                    ForEach(appState.world.skills.filter { $0.domainId == domainID }) { skill in
                        Text(skill.name).tag(skill.id)
                    }
                }
                DatePicker("実施日", selection: $date, displayedComponents: .date)
                HStack { Text("行動時間"); Spacer(); TextField("未設定", text: GrowthRecordFields.durationText($duration)).keyboardType(.numberPad).multilineTextAlignment(.trailing); Text("分") }
                PhotoRemovalStrip(photos: retainedIDs.map { id in
                    EditablePhoto(id: id, image: appState.attachmentURL(id).flatMap { UIImage(contentsOfFile: $0.path) })
                } + photos.enumerated().map { EditablePhoto(id: "new.\($0.offset)", image: UIImage(data: $0.element)) }) { id in
                    if id.hasPrefix("new."), let index = Int(id.dropFirst(4)), photos.indices.contains(index) { photos.remove(at: index) }
                    else { retainedIDs.removeAll { $0 == id } }
                }
                PhotosPicker(selection: $picked, maxSelectionCount: max(1, 8 - retainedIDs.count), matching: .images) {
                    Label("写真を追加・置換", systemImage: "photo")
                }.disabled(retainedIDs.count >= 8 || loading)
                if !photos.isEmpty { Text("新しい写真 \(photos.count)枚") }
                if let errorMessage { Text(errorMessage).foregroundStyle(.red) }
            }
            .scrollContentBackground(.hidden)
            .background { GrowSeaBackground() }
            .navigationTitle("足跡を編集")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }.disabled(loading || photoLoadingFailed || skillID.isEmpty || detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || retainedIDs.count + photos.count > 8)
                }
            }
            .onAppear { domainID = appState.world.skill(id: item.skillId)?.domainId ?? "" }
            .onChange(of: picked) { _, items in
                loading = true
                Task {
                    var loaded: [Data] = []
                    for photo in items { if let data = try? await photo.loadTransferable(type: Data.self) { loaded.append(data) } }
                    photos = loaded
                    loading = false
                    photoLoadingFailed = loaded.count != items.count
                    if photoLoadingFailed { errorMessage = "写真を読み込めませんでした。もう一度選択してください。" }
                }
            }
        }
    }

    private func save() {
        do {
            try appState.editEvidence(id: item.id, skillID: skillID, title: title, text: detail, date: date,
                                     durationMinutes: duration, retainedIDs: retainedIDs, newPhotos: photos)
            dismiss()
        } catch { errorMessage = "処理を完了できませんでした。アプリを再起動して状態を確認してください。" }
    }
}

private struct EvidenceDisclosure: View {
    @Environment(\.growTheme) private var theme
    let item: GrowthEvidence
    let title: String
    @Binding var selectedEvidenceID: String?
    let accent: Color
    let dark: Bool
    var milestone = false
    private var expanded: Bool { selectedEvidenceID == item.id }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { selectedEvidenceID = expanded ? nil : item.id }
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: title).font(.system(size: 13, weight: .semibold, design: .rounded)).lineLimit(1)
                        Spacer(minLength: 0)
                        Image(systemName: expanded ? "chevron.up" : "chevron.down").font(.system(size: 10)).foregroundStyle(accent.opacity(0.8))
                    }
                    HStack(spacing: 6) {
                        Text(item.occurredAt, style: .date)
                        if let duration = GrowthDurationText.total([item.durationMinutes]) { Text("· \(duration)") }
                        if milestone { Text("· 節目").foregroundStyle(accent) }
                    }.font(.system(size: 11)).foregroundStyle(dark ? Color.white.opacity(0.68) : theme.secondaryText)
                }.frame(maxWidth: .infinity, minHeight: 36, alignment: .leading).contentShape(Rectangle())
            }.buttonStyle(.plain)
                .accessibilityIdentifier("evidence.toggle.\(item.id)")
                .accessibilityValue(expanded ? "expanded" : "collapsed")
                .accessibilityHint(expanded ? "触れると記録を閉じます" : "触れると記録を開きます")
            if expanded {
                HStack { Spacer(); EvidenceManagementMenu(item: item) }
                Text(verbatim: item.text).accessibilityIdentifier("evidence.detail.\(item.id)").font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(dark ? Color.white.opacity(0.86) : theme.text.opacity(0.86))
                    .lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                if let ids = item.attachmentIDs, !ids.isEmpty {
                    EvidenceAttachments(ids: ids)
                    if let legacy = item.legacyPhotoCount, legacy > 0 {
                        Text("以前の写真 \(legacy)枚（画像データなし）").font(.caption2).foregroundStyle(.secondary)
                    }
                } else if let legacy = item.legacyPhotoCount, legacy > 0 {
                    Text("以前の写真 \(legacy)枚（画像データなし）").font(.caption2).foregroundStyle(.secondary)
                } else if item.photoCount > 0 {
                    Label("写真 \(item.photoCount)枚", systemImage: "photo")
                        .font(.system(size: 11)).foregroundStyle(dark ? Color.white.opacity(0.65) : theme.secondaryText)
                }
            }
        }.foregroundStyle(dark ? Color.white.opacity(0.92) : theme.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct IslandBeforeNowComparison: View {
    @Environment(\.growTheme) private var theme
    let domain: GrowthDomain
    let evidence: [GrowthEvidence]
    let current: IslandEnergyState

    private var calendar: Calendar { .current }
    private var beforeDate: Date {
        let threeMonthsAgo = calendar.date(byAdding: .month, value: -3, to: .now) ?? domain.createdAt
        return max(domain.createdAt, threeMonthsAgo)
    }
    private var beforeEvidence: [GrowthEvidence] {
        guard beforeLabel != "はじまり" else { return [] }
        return evidence.filter { $0.createdAt <= beforeDate }
    }
    private var beforeState: IslandEnergyState {
        IslandEnergyState(lifetimeEnergy: beforeEvidence.reduce(0) { $0 + max(0, $1.energyValue) })
    }
    private var beforeLabel: String {
        domain.createdAt > (calendar.date(byAdding: .month, value: -3, to: .now) ?? .distantPast) ? "はじまり" : "3ヶ月前"
    }

    var body: some View {
        VStack(spacing: 8) {
            Text("島の変化")
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(theme.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 4) {
                milestone(label: beforeLabel, state: beforeState, footprints: beforeEvidence.count, dimmed: true)
                Image(systemName: "arrow.right")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(theme.seaBlue.opacity(0.72))
                milestone(label: "今", state: current, footprints: evidence.count, dimmed: false)
            }
        }
        .padding(.vertical, 12)
    }

    private func milestone(label: String, state: IslandEnergyState, footprints: Int, dimmed: Bool) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.secondaryText)
            BundlePNGImage(name: state.islandImageName)
                .scaledToFit()
                .frame(maxWidth: 130, maxHeight: 112)
                .opacity(dimmed ? 0.78 : 1)
            Text("Lv. \(state.level)")
                .font(.system(size: 18, weight: .bold, design: .rounded))
            Text("足跡 \(footprints)")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(theme.secondaryText)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct FootstepPathView: View {
    @Environment(\.growTheme) private var theme
    private static let recentEvidenceLimit = 20
    let evidence: [GrowthEvidence]
    let world: GrowthWorld
    @Binding var selectedEvidenceID: String?

    private var orderedEvidence: [GrowthEvidence] {
        // The island is the path that is still being walked. Keep it calm
        // even after years of use; older memories remain available in Calendar.
        Array(evidence.sorted { $0.date > $1.date }.prefix(Self.recentEvidenceLimit))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(orderedEvidence.enumerated()), id: \.element.id) { index, item in
                let selected = selectedEvidenceID == item.id
                HStack(alignment: .top, spacing: 12) {
                    Button {
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                            selectedEvidenceID = selected ? nil : item.id
                        }
                    } label: {
                        ZStack {
                            Circle()
                                .fill(selected ? theme.seaBlue : theme.warmWhite.opacity(0.94))
                                .frame(width: 40, height: 40)
                                .overlay(Circle().stroke(theme.seaBlue.opacity(0.58), lineWidth: 1.5))
                            Image(systemName: "shoeprints.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(selected ? .white : theme.seaBlue)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(shortTitle(for: item))、\(item.date.monthDayText)")
                    .accessibilityHint("触れると記録を開きます")

                    EvidenceDisclosure(item: item, title: shortTitle(for: item), selectedEvidenceID: $selectedEvidenceID,
                                       accent: theme.seaBlue, dark: false)
                }
                .padding(.leading, index.isMultiple(of: 2) ? 10 : 28)
                .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                .background(alignment: .topLeading) {
                    if index + 1 < orderedEvidence.count {
                        GeometryReader { proxy in
                            let startX: CGFloat = index.isMultiple(of: 2) ? 30 : 48
                            let endX: CGFloat = index.isMultiple(of: 2) ? 48 : 30
                            Path { path in
                                path.move(to: CGPoint(x: startX, y: 20))
                                path.addLine(to: CGPoint(x: endX, y: proxy.size.height + 34))
                            }
                            .stroke(theme.seaBlue.opacity(0.55), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [3, 8]))
                        }
                        .allowsHitTesting(false)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func shortTitle(for item: GrowthEvidence) -> String {
        // A single Skill can contain several different experiences. Prefer
        // the AI-organized occurrence title, keeping older worlds compatible.
        !item.title.isEmpty ? item.title : (world.skill(id: item.skillId)?.name ?? item.text)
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
