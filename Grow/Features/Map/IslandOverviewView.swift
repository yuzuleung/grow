import SwiftUI

struct IslandOverviewView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var appState: GrowAppState
    let domainID: String
    @Binding var path: [GrowRoute]
    @State private var selectedTab: IslandTab = .skills

    var body: some View {
        Group {
            if domainID == "domain-photography", let domain = appState.worldDomain(for: domainID) {
                PhotographyIslandOverviewView(domain: domain, path: $path) {
                    dismiss()
                }
            } else if domainID == "domain-projects", let domain = appState.worldDomain(for: domainID) {
                CareerIslandOverviewView(domain: domain, path: $path) {
                    dismiss()
                }
            } else if let domain = appState.worldDomain(for: domainID), let config = CozyIslandOverviewConfig(domain: domain) {
                CozyIslandOverviewView(domain: domain, config: config, path: $path) {
                    dismiss()
                }
            } else {
                ZStack {
                    GrowBackground()

                    if let domain = appState.worldDomain(for: domainID) {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 18) {
                                header(domain)
                                IllustrationPlaceholder(titleKey: "placeholder.illustration", icon: iconName(for: domain.id), tint: domain.color)
                                    .frame(height: 220)
                                tabPicker
                                tabContent(domain)
                            }
                            .padding(22)
                        }
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
    }

    private func header(_ domain: GrowthDomain) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: domain.localizedTitle)
                .font(.system(size: 36, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.text)

            Text(verbatim: domain.localizedSubtitle)
                .font(.system(size: 15))
                .foregroundStyle(GrowColors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                path.append(.addGrowth(domainID: domain.id))
            } label: {
                Label(L10n.string("island.addGrowth"), systemImage: "plus")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(Capsule().fill(domain.color))
            }
            .buttonStyle(.plain)
        }
    }

    private var tabPicker: some View {
        Picker("", selection: $selectedTab) {
            ForEach(IslandTab.allCases) { tab in
                Text(L10n.key(tab.titleKey)).tag(tab)
            }
        }
        .pickerStyle(.segmented)
    }

    @ViewBuilder private func tabContent(_ domain: GrowthDomain) -> some View {
        switch selectedTab {
        case .skills:
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 148), spacing: 12)], spacing: 12) {
                ForEach(domain.skills) { skill in
                    Button {
                        path.append(.detail(skill.id))
                    } label: {
                        SkillAreaCard(skill: skill, tint: domain.color)
                    }
                    .buttonStyle(.plain)
                }
            }
        case .timeline:
            TimelineList(records: appState.records(forDomainID: domain.id))
        case .notes:
            PlaceholderPanel(titleKey: "island.notes.title", bodyKey: "island.notes.body", icon: "note.text", tint: domain.color)
        case .insight:
            PlaceholderPanel(titleKey: "island.insight.title", bodyKey: "island.insight.body", icon: "sparkles", tint: domain.color)
        }
    }

    private func iconName(for id: String) -> String {
        switch id {
        case "domain-photography": return "camera.aperture"
        case "domain-health": return "figure.run"
        case "domain-projects": return "hammer"
        case "domain-mind": return "book.closed"
        case "domain-relationships": return "heart"
        default: return "leaf"
        }
    }
}

private struct CareerIslandOverviewView: View {
    let domain: GrowthDomain
    @Binding var path: [GrowRoute]
    let onBack: () -> Void
    @State private var selectedTab: PhotographyIslandTab = .skillTree
    @State private var isHeroCollapsed = false

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let heroHeight = isHeroCollapsed ? size.height * 0.245 : size.height * 0.515
            let panelTop = heroHeight - 28

            ZStack(alignment: .top) {
                Color.white.ignoresSafeArea()

                BundlePNGImage(name: "growth_career_island")
                    .scaledToFill()
                    .frame(width: size.width, height: heroHeight)
                    .clipped()
                    .ignoresSafeArea(edges: .top)

                VStack(spacing: 0) {
                    Spacer().frame(height: panelTop)
                    VStack(spacing: 0) {
                        careerTabs
                        Divider().background(GrowColors.line)
                        tabContent
                    }
                    .frame(width: size.width, alignment: .top)
                    .background(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(Color.white.opacity(0.97))
                            .shadow(color: Color.black.opacity(0.055), radius: 16, x: 0, y: -6)
                    )
                    .frame(minHeight: size.height - panelTop, alignment: .top)
                }

                heroOverlay(size: size)
            }
            .ignoresSafeArea(edges: .top)
            .simultaneousGesture(heroCollapseGesture)
            .animation(.spring(response: 0.34, dampingFraction: 0.86), value: isHeroCollapsed)
        }
    }

    private func heroOverlay(size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(careerBlue)
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(Color.white.opacity(0.92)))
                        .shadow(color: Color.black.opacity(0.07), radius: 10, x: 0, y: 5)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    path.append(.addGrowth(domainID: domain.id))
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(careerBlue)
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(Color.white.opacity(0.92)))
                        .shadow(color: Color.black.opacity(0.07), radius: 10, x: 0, y: 5)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 30)
            .padding(.top, 54)

            VStack(alignment: .leading, spacing: 9) {
                Text(L10n.key("island.career.title"))
                    .font(.system(size: isHeroCollapsed ? 23 : 34, weight: .regular, design: .rounded))
                    .foregroundStyle(careerBlue)

                Text("成長 Lv.10")
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .foregroundStyle(careerBlue)

                ProgressView(value: 0.82)
                    .tint(careerAccent)
                    .frame(width: 128)
                    .scaleEffect(x: 1, y: 1.35, anchor: .center)
            }
            .padding(.leading, 30)
            .padding(.top, isHeroCollapsed ? 94 : size.height * 0.145)
        }
    }

    private var heroCollapseGesture: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                if value.translation.height < -12 {
                    isHeroCollapsed = true
                } else if value.translation.height > 18 {
                    isHeroCollapsed = false
                }
            }
    }

    private var careerTabs: some View {
        HStack(spacing: 0) {
            ForEach(PhotographyIslandTab.allCases) { tab in
                Button {
                    selectedTab = tab
                } label: {
                    VStack(spacing: 8) {
                        HStack(spacing: 5) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 13, weight: .medium))
                            Text(L10n.key(tab.titleKey))
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                        }
                        .foregroundStyle(selectedTab == tab ? careerAccent : careerBlue)
                        Capsule()
                            .fill(selectedTab == tab ? careerAccent : Color.clear)
                            .frame(height: 3)
                            .padding(.horizontal, 16)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .background(selectedTab == tab ? Color.white.opacity(0.90) : Color.white.opacity(0.55))
                }
                .buttonStyle(.plain)

                if tab != .aiStats {
                    Rectangle()
                        .fill(GrowColors.line)
                        .frame(width: 1, height: 34)
                }
            }
        }
    }

    @ViewBuilder private var tabContent: some View {
        switch selectedTab {
        case .skillTree:
            CareerSkillTree {
                path.append(.detail($0))
            }
        case .timeline:
            IslandTimelineTab(domain: domain, tint: careerAccent) { skillID in
                path.append(.detail(skillID))
            }
        case .notes:
            IslandEvidenceTab(domain: domain, tint: careerAccent) { skillID in
                path.append(.detail(skillID))
            }
        case .aiStats:
            IslandInsightTab(domain: domain, tint: careerAccent) { skillID in
                path.append(.detail(skillID))
            }
        }
    }

    private var careerBlue: Color { Color(red: 0.08, green: 0.29, blue: 0.43) }
    private var careerAccent: Color { Color(red: 0.31, green: 0.61, blue: 0.79) }
}

private struct CareerSkillTree: View {
    let onSelectSkill: (String) -> Void

    var body: some View {
        VStack(spacing: 12) {
            CareerRootCard()

            PhotographyTreeLines()
                .stroke(careerAccent, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                .frame(width: 316, height: 52)
                .padding(.top, -2)
                .padding(.bottom, -14)

            HStack(alignment: .top, spacing: 16) {
                ForEach(CareerSkillMock.all) { skill in
                    Button {
                        onSelectSkill(skill.id)
                    } label: {
                        CareerSkillCard(skill: skill)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.top, 38)
        .padding(.bottom, 30)
    }

    private var careerAccent: Color { Color(red: 0.31, green: 0.61, blue: 0.79) }
}

private struct CareerRootCard: View {
    var body: some View {
        HStack(spacing: 15) {
            Image(systemName: "briefcase")
                .font(.system(size: 25, weight: .regular))
                .foregroundStyle(careerBlue)
                .frame(width: 56, height: 56)
                .background(Circle().fill(Color(red: 0.86, green: 0.94, blue: 0.98)))

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.key("island.career.title"))
                    .font(.system(size: 19, weight: .medium, design: .rounded))
                    .foregroundStyle(careerBlue)
                Text("成長記録 48件")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(careerBlue)
                ProgressView(value: 0.82)
                    .tint(careerAccent)
                    .frame(width: 104)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .background(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.06), radius: 15, x: 0, y: 7)
        )
    }

    private var careerBlue: Color { Color(red: 0.08, green: 0.29, blue: 0.43) }
    private var careerAccent: Color { Color(red: 0.31, green: 0.61, blue: 0.79) }
}

private struct CareerSkillCard: View {
    let skill: CareerSkillMock

    var body: some View {
        VStack(spacing: 13) {
            Image(systemName: skill.icon)
                .font(.system(size: 23, weight: .regular))
                .foregroundStyle(careerBlue)
                .frame(width: 52, height: 52)
                .background(Circle().fill(Color(red: 0.92, green: 0.96, blue: 0.985)))

            Text(L10n.key(skill.titleKey))
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(careerBlue)
                .lineLimit(1)
                .minimumScaleFactor(0.56)
                .multilineTextAlignment(.center)
                .frame(height: 18, alignment: .center)

            Text(L10n.format("home.island.level", skill.level))
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(careerBlue)
                .padding(.horizontal, 13)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color(red: 0.86, green: 0.95, blue: 0.99)))
        }
        .frame(width: 68, height: 146)
        .padding(.horizontal, 4)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.045), radius: 12, x: 0, y: 7)
        )
    }

    private var careerBlue: Color { Color(red: 0.08, green: 0.29, blue: 0.43) }
}

private struct CareerSkillMock: Identifiable {
    let id: String
    let titleKey: String
    let icon: String
    let level: Int

    static let all: [CareerSkillMock] = [
        CareerSkillMock(id: "strategy", titleKey: "island.career.skill.strategy", icon: "chart.pie.fill", level: 8),
        CareerSkillMock(id: "research", titleKey: "island.career.skill.research", icon: "person.2.fill", level: 7),
        CareerSkillMock(id: "data-analysis", titleKey: "island.career.skill.data", icon: "chart.bar.fill", level: 6),
        CareerSkillMock(id: "product-management", titleKey: "island.career.skill.delivery", icon: "flag.fill", level: 8)
    ]
}

private struct CozyIslandOverviewConfig {
    let heroImage: String
    let icon: String
    let level: Int
    let progress: Double
    let heroScale: CGFloat
    let heroX: CGFloat
    let heroY: CGFloat
    let tint: Color
    let skills: [CozySkillMock]

    init?(domain: GrowthDomain) {
        switch domain.id {
        case "domain-mind":
            heroImage = "growth_island_mind"
            icon = "book.closed"
            level = 12
            progress = 0.86
            heroScale = 0.62
            heroX = 0.63
            heroY = 0.64
            tint = Color(red: 0.38, green: 0.62, blue: 0.70)
            skills = [
                CozySkillMock(id: "reading", titleKey: "skill.reading", icon: "book.closed", level: 4),
                CozySkillMock(id: "reflection", titleKey: "skill.reflection", icon: "sparkles", level: 3),
                CozySkillMock(id: "presentation", titleKey: "skill.presentation", icon: "quote.bubble", level: 2),
                CozySkillMock(id: "prompt-design", titleKey: "skill.promptDesign", icon: "pencil.and.scribble", level: 3)
            ]
        case "domain-health":
            heroImage = "growth_island_health"
            icon = "figure.run"
            level = 8
            progress = 0.64
            heroScale = 0.58
            heroX = 0.64
            heroY = 0.62
            tint = Color(red: 0.48, green: 0.68, blue: 0.43)
            skills = [
                CozySkillMock(id: "running", titleKey: "skill.running", icon: "figure.run", level: 3),
                CozySkillMock(id: "strength", titleKey: "skill.strength", icon: "dumbbell", level: 1),
                CozySkillMock(id: "recovery", titleKey: "skill.recovery", icon: "leaf", level: 1),
                CozySkillMock(id: "pace", titleKey: "skill.pace", icon: "speedometer", level: 2)
            ]
        case "domain-design":
            heroImage = "growth_island_creativity"
            icon = "paintpalette"
            level = 6
            progress = 0.58
            heroScale = 0.58
            heroX = 0.62
            heroY = 0.63
            tint = Color(red: 0.63, green: 0.70, blue: 0.48)
            skills = [
                CozySkillMock(id: "ux-design", titleKey: "skill.uxDesign", icon: "rectangle.3.group", level: 5),
                CozySkillMock(id: "visual-prototyping", titleKey: "skill.visualPrototyping", icon: "square.on.square", level: 5),
                CozySkillMock(id: "photo-storytelling", titleKey: "skill.storytelling", icon: "bubble.left.and.bubble.right", level: 2),
                CozySkillMock(id: "composition", titleKey: "skill.composition", icon: "paintbrush", level: 3)
            ]
        case "domain-relationships":
            heroImage = "growth_island_relationships"
            icon = "heart"
            level = 7
            progress = 0.60
            heroScale = 0.58
            heroX = 0.62
            heroY = 0.63
            tint = Color(red: 0.78, green: 0.54, blue: 0.50)
            skills = [
                CozySkillMock(id: "helping-others", titleKey: "skill.helpingOthers", icon: "heart", level: 2),
                CozySkillMock(id: "speaking", titleKey: "skill.speaking", icon: "bubble.left", level: 3),
                CozySkillMock(id: "presentation", titleKey: "skill.presentation", icon: "person.2", level: 2),
                CozySkillMock(id: "storytelling", titleKey: "skill.storytelling", icon: "quote.bubble", level: 2)
            ]
        default:
            return nil
        }
    }
}

private struct CozyIslandOverviewView: View {
    let domain: GrowthDomain
    let config: CozyIslandOverviewConfig
    @Binding var path: [GrowRoute]
    let onBack: () -> Void
    @State private var selectedTab: PhotographyIslandTab = .skillTree
    @State private var isHeroCollapsed = false

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let heroHeight = isHeroCollapsed ? size.height * 0.245 : size.height * 0.515
            let panelTop = heroHeight - 28

            ZStack(alignment: .top) {
                Color.white.ignoresSafeArea()

                cozyHeroBackground(size: size, height: heroHeight)

                VStack(spacing: 0) {
                    Spacer().frame(height: panelTop)
                    VStack(spacing: 0) {
                        cozyTabs
                        Divider().background(GrowColors.line)
                        tabContent
                    }
                    .frame(width: size.width, alignment: .top)
                    .background(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(Color.white.opacity(0.97))
                            .shadow(color: Color.black.opacity(0.055), radius: 16, x: 0, y: -6)
                    )
                    .frame(minHeight: size.height - panelTop, alignment: .top)
                }

                heroOverlay(size: size)
            }
            .ignoresSafeArea(edges: .top)
            .simultaneousGesture(heroCollapseGesture)
            .animation(.spring(response: 0.34, dampingFraction: 0.86), value: isHeroCollapsed)
        }
    }

    private func cozyHeroBackground(size: CGSize, height: CGFloat) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.83, green: 0.94, blue: 0.99),
                    Color(red: 0.91, green: 0.97, blue: 0.99),
                    Color.white
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            BundlePNGImage(name: "growth_home_sea_bg")
                .scaledToFill()
                .frame(width: size.width, height: height)
                .opacity(0.34)
                .clipped()

            BundlePNGImage(name: config.heroImage)
                .scaledToFit()
                .frame(width: size.width * config.heroScale)
                .position(x: size.width * config.heroX, y: height * config.heroY)
                .shadow(color: Color.black.opacity(0.10), radius: 18, x: 0, y: 10)
        }
        .frame(width: size.width, height: height)
        .clipped()
        .ignoresSafeArea(edges: .top)
    }

    private func heroOverlay(size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(cozyBlue)
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(Color.white.opacity(0.92)))
                        .shadow(color: Color.black.opacity(0.07), radius: 10, x: 0, y: 5)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    path.append(.addGrowth(domainID: domain.id))
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(cozyBlue)
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(Color.white.opacity(0.92)))
                        .shadow(color: Color.black.opacity(0.07), radius: 10, x: 0, y: 5)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 30)
            .padding(.top, 54)

            VStack(alignment: .leading, spacing: 9) {
                Text(verbatim: domain.localizedTitle)
                    .font(.system(size: isHeroCollapsed ? 23 : 32, weight: .regular, design: .rounded))
                    .foregroundStyle(cozyBlue)

                HStack(spacing: 17) {
                    Text("成長 Lv.\(config.level)")
                }
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(cozyBlue)

                ProgressView(value: config.progress)
                    .tint(config.tint)
                    .frame(width: 126)
                    .scaleEffect(x: 1, y: 1.35, anchor: .center)
            }
            .padding(.leading, 30)
            .padding(.top, isHeroCollapsed ? 94 : size.height * 0.150)
        }
    }

    private var heroCollapseGesture: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                if value.translation.height < -12 {
                    isHeroCollapsed = true
                } else if value.translation.height > 18 {
                    isHeroCollapsed = false
                }
            }
    }

    private var cozyTabs: some View {
        HStack(spacing: 0) {
            ForEach(PhotographyIslandTab.allCases) { tab in
                Button {
                    selectedTab = tab
                } label: {
                    VStack(spacing: 8) {
                        HStack(spacing: 5) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 13, weight: .medium))
                            Text(L10n.key(tab.titleKey))
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                        }
                        .foregroundStyle(selectedTab == tab ? config.tint : cozyBlue)
                        Capsule()
                            .fill(selectedTab == tab ? config.tint : Color.clear)
                            .frame(height: 3)
                            .padding(.horizontal, 16)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .background(selectedTab == tab ? Color.white.opacity(0.90) : Color.white.opacity(0.55))
                }
                .buttonStyle(.plain)

                if tab != .aiStats {
                    Rectangle()
                        .fill(GrowColors.line)
                        .frame(width: 1, height: 34)
                }
            }
        }
    }

    @ViewBuilder private var tabContent: some View {
        switch selectedTab {
        case .skillTree:
            CozySkillTree(domain: domain, config: config) { skillID in
                path.append(.detail(skillID))
            }
        case .timeline:
            IslandTimelineTab(domain: domain, tint: config.tint) { skillID in
                path.append(.detail(skillID))
            }
        case .notes:
            IslandEvidenceTab(domain: domain, tint: config.tint) { skillID in
                path.append(.detail(skillID))
            }
        case .aiStats:
            IslandInsightTab(domain: domain, tint: config.tint) { skillID in
                path.append(.detail(skillID))
            }
        }
    }

    private var cozyBlue: Color { Color(red: 0.08, green: 0.29, blue: 0.43) }
}

private struct CozySkillTree: View {
    let domain: GrowthDomain
    let config: CozyIslandOverviewConfig
    let onSelectSkill: (String) -> Void

    var body: some View {
        VStack(spacing: 12) {
            CozyRootCard(domain: domain, config: config)

            CozyTreeLines(columnCount: config.skills.count)
                .stroke(config.tint, style: StrokeStyle(lineWidth: 1.45, lineCap: .round, lineJoin: .round))
                .frame(width: 316, height: 52)
                .padding(.top, -2)
                .padding(.bottom, -14)

            HStack(alignment: .top, spacing: 16) {
                ForEach(config.skills) { skill in
                    Button {
                        onSelectSkill(skill.id)
                    } label: {
                        CozySkillCard(skill: skill, tint: config.tint)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.top, 38)
        .padding(.bottom, 30)
    }
}

private struct CozyRootCard: View {
    let domain: GrowthDomain
    let config: CozyIslandOverviewConfig

    var body: some View {
        HStack(spacing: 15) {
            Image(systemName: config.icon)
                .font(.system(size: 25, weight: .regular))
                .foregroundStyle(cozyBlue)
                .frame(width: 56, height: 56)
                .background(Circle().fill(config.tint.opacity(0.16)))

            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: domain.localizedTitle)
                    .font(.system(size: 19, weight: .medium, design: .rounded))
                    .foregroundStyle(cozyBlue)
                Text("成長記録 \(config.level * 4)件")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(cozyBlue)
                ProgressView(value: config.progress)
                    .tint(config.tint)
                    .frame(width: 104)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .background(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.06), radius: 15, x: 0, y: 7)
        )
    }

    private var cozyBlue: Color { Color(red: 0.08, green: 0.29, blue: 0.43) }
}

private struct CozySkillCard: View {
    let skill: CozySkillMock
    let tint: Color

    var body: some View {
        VStack(spacing: 13) {
            Image(systemName: skill.icon)
                .font(.system(size: 23, weight: .regular))
                .foregroundStyle(cozyBlue)
                .frame(width: 52, height: 52)
                .background(Circle().fill(tint.opacity(0.14)))

            Text(L10n.key(skill.titleKey))
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(cozyBlue)
                .lineLimit(1)
                .minimumScaleFactor(0.50)
                .multilineTextAlignment(.center)
                .frame(height: 18, alignment: .center)

            Text(L10n.format("home.island.level", skill.level))
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(cozyBlue)
                .padding(.horizontal, 13)
                .padding(.vertical, 5)
                .background(Capsule().fill(tint.opacity(0.18)))
        }
        .frame(width: 68, height: 146)
        .padding(.horizontal, 4)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.045), radius: 12, x: 0, y: 7)
        )
    }

    private var cozyBlue: Color { Color(red: 0.08, green: 0.29, blue: 0.43) }
}

private struct CozySkillMock: Identifiable {
    let id: String
    let titleKey: String
    let icon: String
    let level: Int
}

private struct CozyTreeLines: Shape {
    let columnCount: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard columnCount > 0 else { return path }

        let root = CGPoint(x: rect.midX, y: rect.minY)
        let branchY = rect.height * 0.48
        let endY = rect.maxY
        let spacing = rect.width / CGFloat(max(columnCount - 1, 1))
        let xs = (0..<columnCount).map { index -> CGFloat in
            columnCount == 1 ? rect.midX : CGFloat(index) * spacing
        }

        path.move(to: root)
        path.addLine(to: CGPoint(x: rect.midX, y: branchY))
        path.move(to: CGPoint(x: xs.first ?? rect.midX, y: branchY))
        path.addLine(to: CGPoint(x: xs.last ?? rect.midX, y: branchY))
        for x in xs {
            path.move(to: CGPoint(x: x, y: branchY))
            path.addLine(to: CGPoint(x: x, y: endY))
            path.addEllipse(in: CGRect(x: x - 3.3, y: endY - 3.3, width: 6.6, height: 6.6))
        }
        return path
    }
}

private struct PhotographyIslandOverviewView: View {
    let domain: GrowthDomain
    @Binding var path: [GrowRoute]
    let onBack: () -> Void
    @State private var selectedTab: PhotographyIslandTab = .skillTree
    @State private var isHeroCollapsed = false

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let heroHeight = isHeroCollapsed ? size.height * 0.245 : size.height * 0.545
            let panelTop = heroHeight - 30

            ZStack(alignment: .top) {
                Color.white.ignoresSafeArea()

                BundlePNGImage(name: "growth_photography_island")
                    .scaledToFill()
                    .frame(width: size.width, height: heroHeight)
                    .clipped()
                    .ignoresSafeArea(edges: .top)

                VStack(spacing: 0) {
                    Spacer().frame(height: panelTop)
                    VStack(spacing: 0) {
                        photographyTabs
                        Divider().background(GrowColors.line)
                        tabContent
                    }
                    .frame(width: size.width, alignment: .top)
                    .background(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(Color.white.opacity(0.97))
                            .shadow(color: Color.black.opacity(0.055), radius: 16, x: 0, y: -6)
                    )
                    .frame(minHeight: size.height - panelTop, alignment: .top)
                }

                heroOverlay(size: size)
            }
            .ignoresSafeArea(edges: .top)
            .simultaneousGesture(heroCollapseGesture)
            .animation(.spring(response: 0.34, dampingFraction: 0.86), value: isHeroCollapsed)
        }
    }

    private func heroOverlay(size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            HStack {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(photographyBlue)
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(Color.white.opacity(0.92)))
                        .shadow(color: Color.black.opacity(0.07), radius: 10, x: 0, y: 5)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    path.append(.addGrowth(domainID: domain.id))
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(photographyBlue)
                        .frame(width: 42, height: 42)
                        .background(Circle().fill(Color.white.opacity(0.92)))
                        .shadow(color: Color.black.opacity(0.07), radius: 10, x: 0, y: 5)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 30)
            .padding(.top, 54)

            VStack(alignment: .leading, spacing: 9) {
                Text(L10n.key("island.photography.title"))
                    .font(.system(size: isHeroCollapsed ? 23 : 32, weight: .regular, design: .rounded))
                    .foregroundStyle(photographyBlue)

                Text("成長 Lv.3")
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(photographyBlue)

                ProgressView(value: 0.68)
                    .tint(photographyAccent)
                    .frame(width: 126)
                    .scaleEffect(x: 1, y: 1.35, anchor: .center)
            }
            .padding(.leading, 30)
            .padding(.top, isHeroCollapsed ? 94 : size.height * 0.150)
        }
    }

    private var heroCollapseGesture: some Gesture {
        DragGesture(minimumDistance: 10)
            .onChanged { value in
                if value.translation.height < -12 {
                    isHeroCollapsed = true
                } else if value.translation.height > 18 {
                    isHeroCollapsed = false
                }
            }
    }

    private var photographyTabs: some View {
        HStack(spacing: 0) {
            ForEach(PhotographyIslandTab.allCases) { tab in
                Button {
                    selectedTab = tab
                } label: {
                    VStack(spacing: 8) {
                        HStack(spacing: 5) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 13, weight: .medium))
                            Text(L10n.key(tab.titleKey))
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                                .lineLimit(1)
                                .minimumScaleFactor(0.72)
                        }
                        .foregroundStyle(selectedTab == tab ? photographyAccent : photographyBlue)
                        Capsule()
                            .fill(selectedTab == tab ? photographyAccent : Color.clear)
                            .frame(height: 3)
                            .padding(.horizontal, 16)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .background(selectedTab == tab ? Color.white.opacity(0.90) : Color.white.opacity(0.55))
                }
                .buttonStyle(.plain)

                if tab != .aiStats {
                    Rectangle()
                        .fill(GrowColors.line)
                        .frame(width: 1, height: 34)
                }
            }
        }
    }

    @ViewBuilder private var tabContent: some View {
        switch selectedTab {
        case .skillTree:
            PhotographySkillTree(domain: domain) { skillID in
                path.append(.detail(skillID))
            }
        case .timeline:
            IslandTimelineTab(domain: domain, tint: photographyAccent) { skillID in
                path.append(.detail(skillID))
            }
        case .notes:
            IslandEvidenceTab(domain: domain, tint: photographyAccent) { skillID in
                path.append(.detail(skillID))
            }
        case .aiStats:
            IslandInsightTab(domain: domain, tint: photographyAccent) { skillID in
                path.append(.detail(skillID))
            }
        }
    }

    private var photographyBlue: Color {
        Color(red: 0.08, green: 0.29, blue: 0.43)
    }

    private var photographyAccent: Color {
        Color(red: 0.31, green: 0.61, blue: 0.79)
    }
}

private enum PhotographyIslandTab: String, CaseIterable, Identifiable, Equatable {
    case skillTree
    case timeline
    case notes
    case aiStats

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .skillTree: return "island.photography.skillTree"
        case .timeline: return "island.tab.timeline"
        case .notes: return "island.tab.notes"
        case .aiStats: return "island.photography.aiStats"
        }
    }

    var icon: String {
        switch self {
        case .skillTree: return "camera.aperture"
        case .timeline: return "calendar"
        case .notes: return "list.bullet.rectangle"
        case .aiStats: return "sparkles"
        }
    }
}

private struct PhotographySkillTree: View {
    let domain: GrowthDomain
    let onSelectSkill: (String) -> Void

    private var skills: [GrowthSkill] {
        let preferred = ["composition", "lighting", "editing", "photo-storytelling"]
        return preferred.compactMap { id in domain.skills.first { $0.id == id } }
    }

    var body: some View {
        VStack(spacing: 12) {
            PhotographyRootCard(domain: domain)

            PhotographyTreeLines()
                .stroke(photographyAccent, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                .frame(width: 316, height: 52)
                .padding(.top, -2)
                .padding(.bottom, -14)

            HStack(alignment: .top, spacing: 16) {
                ForEach(skills) { skill in
                    Button {
                        onSelectSkill(skill.id)
                    } label: {
                        PhotographySkillCard(skill: skill)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.top, 38)
        .padding(.bottom, 30)
    }

    private var photographyAccent: Color {
        Color(red: 0.31, green: 0.61, blue: 0.79)
    }
}

private struct PhotographyRootCard: View {
    let domain: GrowthDomain

    var body: some View {
        HStack(spacing: 15) {
            Image(systemName: "camera")
                .font(.system(size: 25, weight: .regular))
                .foregroundStyle(photographyBlue)
                .frame(width: 56, height: 56)
                .background(Circle().fill(Color(red: 0.86, green: 0.94, blue: 0.98)))

            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.key("island.photography.title"))
                    .font(.system(size: 19, weight: .medium, design: .rounded))
                    .foregroundStyle(photographyBlue)
                Text("成長記録 26件")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(photographyBlue)
                ProgressView(value: 0.68)
                    .tint(photographyAccent)
                    .frame(width: 104)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .background(
            RoundedRectangle(cornerRadius: 17, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.06), radius: 15, x: 0, y: 7)
        )
    }

    private var photographyBlue: Color { Color(red: 0.08, green: 0.29, blue: 0.43) }
    private var photographyAccent: Color { Color(red: 0.31, green: 0.61, blue: 0.79) }
}

private struct PhotographySkillCard: View {
    let skill: GrowthSkill

    var body: some View {
        VStack(spacing: 13) {
            Image(systemName: iconName)
                .font(.system(size: 23, weight: .regular))
                .foregroundStyle(photographyBlue)
                .frame(width: 52, height: 52)
                .background(Circle().fill(Color(red: 0.92, green: 0.96, blue: 0.985)))

            Text(L10n.key(titleKey))
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(photographyBlue)
                .lineLimit(1)
                .minimumScaleFactor(0.56)
                .multilineTextAlignment(.center)
                .frame(height: 18, alignment: .center)

            Text(L10n.format("home.island.level", level))
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(photographyBlue)
                .padding(.horizontal, 13)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color(red: 0.86, green: 0.95, blue: 0.99)))
        }
        .frame(width: 68, height: 146)
        .padding(.horizontal, 4)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.045), radius: 12, x: 0, y: 7)
        )
    }

    private var level: Int {
        switch skill.id {
        case "composition": return 3
        case "lighting": return 2
        case "editing": return 3
        default: return 1
        }
    }

    private var iconName: String {
        switch skill.id {
        case "composition": return "photo"
        case "lighting": return "lightbulb"
        case "editing": return "photo.on.rectangle.angled"
        default: return "bubble.left.and.bubble.right.fill"
        }
    }

    private var titleKey: String {
        switch skill.id {
        case "composition": return "island.photography.skill.composition"
        case "lighting": return "island.photography.skill.lighting"
        case "editing": return "island.photography.skill.editing"
        default: return "island.photography.skill.storytelling"
        }
    }

    private var photographyBlue: Color { Color(red: 0.08, green: 0.29, blue: 0.43) }
}

private struct PhotographyTreeLines: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let root = CGPoint(x: rect.midX, y: rect.minY)
        let trunkBottom = CGPoint(x: rect.midX, y: rect.height * 0.48)
        let branchY = rect.height * 0.48
        let endY = rect.maxY
        let xs = [rect.width * 0.07, rect.width * 0.36, rect.width * 0.64, rect.width * 0.93]

        path.move(to: root)
        path.addLine(to: trunkBottom)
        path.move(to: CGPoint(x: xs[0], y: branchY))
        path.addLine(to: CGPoint(x: xs[3], y: branchY))
        for x in xs {
            path.move(to: CGPoint(x: x, y: branchY))
            path.addLine(to: CGPoint(x: x, y: endY))
            path.addEllipse(in: CGRect(x: x - 3.5, y: endY - 3.5, width: 7, height: 7))
        }
        return path
    }
}

private enum IslandTimelineRange: String, CaseIterable, Identifiable {
    case month = "今月"
    case threeMonths = "3か月"
    case year = "今年"
    case all = "すべて"

    var id: String { rawValue }
}

private enum EvidenceFilter: String, CaseIterable, Identifiable {
    case all = "すべて"
    case learning = "学習"
    case practice = "実践"
    case project = "プロジェクト"
    case output = "アウトプット"

    var id: String { rawValue }
}

private enum GrowthEventType {
    case newSkill
    case newSubskill
    case evidence
    case stageChange
    case project
    case output
    case goal

    var icon: String {
        switch self {
        case .newSkill: return "sparkle"
        case .newSubskill: return "leaf"
        case .evidence: return "doc.text"
        case .stageChange: return "arrow.up.forward"
        case .project: return "flag"
        case .output: return "square.and.arrow.up"
        case .goal: return "scope"
        }
    }

    var label: String {
        switch self {
        case .newSkill: return "新スキル"
        case .newSubskill: return "新しい分岐"
        case .evidence: return "新記録"
        case .stageChange: return "段階の変化"
        case .project: return "プロジェクト"
        case .output: return "アウトプット"
        case .goal: return "目標の進捗"
        }
    }
}

private struct IslandGrowthEvent: Identifiable {
    let id: String
    let date: String
    let title: String
    let skillTitle: String
    let skillID: String
    let badge: String
    let type: GrowthEventType
    let detail: String
}

private struct IslandEvidenceItem: Identifiable {
    let id: String
    let filter: EvidenceFilter
    let typeLabel: String
    let title: String
    let date: String
    let skillTags: [(title: String, id: String)]
    let note: String
    let attachmentIcon: String?
    let isFavorite: Bool
}

private struct IslandInsightItem: Identifiable {
    let id: String
    let title: String
    let message: String
    let why: String
    let icon: String
    let tint: Color
    let relatedSkills: [(title: String, id: String)]
}

private enum IslandDetailMockData {
    static func events(for domain: GrowthDomain) -> [IslandGrowthEvent] {
        switch domain.id {
        case "domain-photography":
            return [
                event("photo-1", "8月30日", "夜景撮影の練習", "ライティング", "lighting", "実践中", .project, "暗い環境で補助光を試し、比較用の写真を2枚残しました。"),
                event("photo-2", "8月22日", "成長記録を追加：街角の構図", "構図", "composition", "新しい証拠", .evidence, "街撮りでのフレーミングの選択を記録しました。"),
                event("photo-3", "8月18日", "ライティングが実践段階へ", "ライティング", "lighting", "学習中 → 実践中", .stageChange, "ライティングが読書メモから実際の撮影へ進み始めました。"),
                event("photo-4", "8月10日", "新しいサブスキルを解放：構図", "構図", "composition", "新しい分岐", .newSubskill, "写真の島に、より明確な構図の分岐が育ちました。")
            ]
        case "domain-projects":
            return [
                event("career-1", "8月30日", "プロダクトロードマップを更新", "プロダクト戦略", "strategy", "アウトプット", .output, "次の実装順序を、より見通しのよい流れに整理しました。"),
                event("career-2", "8月26日", "データの振り返りを完了", "データ分析", "data-analysis", "学習中 → 実践中", .stageChange, "データ分析が実際のプロジェクトに現れ始めました。"),
                event("career-3", "8月18日", "要件整理をリード", "プロジェクト推進", "product-management", "プロジェクト", .project, "散らばっていた要件を、実行できる次の一歩にまとめました。"),
                event("career-4", "8月12日", "5人のユーザーインタビューを完了", "ユーザーリサーチ", "research", "実践", .evidence, "インタビュー記録がプロダクト判断の根拠になりました。")
            ]
        case "domain-health":
            return [
                event("health-1", "8月28日", "5kmの軽いランを完了", "ランニング", "running", "実践", .project, "無理のないペースで走り、回復の感覚も記録しました。"),
                event("health-2", "8月21日", "回復記録を追加", "回復", "recovery", "新しい証拠", .evidence, "睡眠とストレッチの記録が安定して現れ始めました。"),
                event("health-3", "8月16日", "ランニングが学習中へ", "ランニング", "running", "触れ始め → 学習中", .stageChange, "たまに運動する状態から、計画的に記録する状態へ変わりました。"),
                event("health-4", "8月08日", "ペースの変化に注目", "ペース", "pace", "新しい分岐", .newSubskill, "健康の島に、より具体的なランニングの観察点が現れました。")
            ]
        case "domain-mind":
            return [
                event("mind-1", "8月29日", "今週の振り返りを書いた", "振り返り", "reflection", "アウトプット", .output, "散らばった感情を、後から見返せる記録に整理しました。"),
                event("mind-2", "8月20日", "振り返りが実践中へ", "振り返り", "reflection", "学習中 → 実践中", .stageChange, "振り返りが毎週の記録に、より安定して現れ始めました。"),
                event("mind-3", "8月14日", "成長テーマの記事を読んだ", "読書", "reading", "学習", .evidence, "読み終えたあと、選択に影響しそうな小さな問いをいくつか残しました。"),
                event("mind-4", "8月06日", "新しい分岐が育ちました", "読書", "reading", "新スキル", .newSkill, "内面の島が、記録から読書へ広がり始めました。")
            ]
        case "domain-relationships":
            return [
                event("rel-1", "8月27日", "友人のプロジェクト案を整理", "他者サポート", "helping-others", "実践", .project, "相手の散らばった考えを、続けて進められる小さなステップに整理しました。"),
                event("rel-2", "8月20日", "より明確なコミュニケーション", "表現", "speaking", "実践中", .stageChange, "表現がその場の反応から、意識的な組み立てへ変わり始めました。"),
                event("rel-3", "8月15日", "小さな共有をした", "発表", "presentation", "アウトプット", .output, "自分のプロセスを人に話しました。"),
                event("rel-4", "8月08日", "他者サポートの記録を追加", "他者サポート", "helping-others", "新しい証拠", .evidence, "関係性の島に、より具体的な伴走の記録が現れました。")
            ]
        default:
            return [
                event("creative-1", "8月27日", "ビジュアルプロトタイプを1版完成", "ビジュアルプロトタイプ", "visual-prototyping", "アウトプット", .output, "アイデアを実際に見られる画面に変えました。"),
                event("creative-2", "8月19日", "デザイン過程のスクリーンショットをアップロード", "UXデザイン", "ux-design", "新しい証拠", .evidence, "スケッチからページ構造までの変化を残しました。"),
                event("creative-3", "8月12日", "物語としての表現が見え始めた", "物語表現", "photo-storytelling", "学習中 → 実践中", .stageChange, "記録の中に、表現意図についての判断が増え始めました。"),
                event("creative-4", "8月04日", "創作の方向を追加", "構図", "composition", "新しい分岐", .newSubskill, "創作の島に、より具体的な構図の方向が育ちました。")
            ]
        }
    }

    static func evidence(for domain: GrowthDomain) -> [IslandEvidenceItem] {
        switch domain.id {
        case "domain-photography":
            return [
                evidence("photo-e1", .practice, "実践", "ゴールデンアワーの練習", "8月30日", [("ライティング", "lighting"), ("構図", "composition")], "自然光、補助光、画面の重心を初めて同時に観察しました。", "photo", true),
                evidence("photo-e2", .learning, "学習", "ライティングノートを読む", "8月18日", [("ライティング", "lighting")], "窓辺の自然光とレフ板を使う場面を整理しました。", "book.closed", false),
                evidence("photo-e3", .output, "アウトプット", "街撮りのセレクトを完成", "8月12日", [("構図", "composition"), ("物語表現", "photo-storytelling")], "40枚の写真から6枚を選び、小さなストーリーにしました。", "rectangle.stack", false)
            ]
        case "domain-projects":
            return [
                evidence("career-e1", .practice, "実践", "Mimo iOSプロトタイプを完成", "8月26日", [("SwiftUI", "visual-prototyping"), ("プロトタイピング", "visual-prototyping"), ("ナビゲーション", "product-management")], "初めてアイデアを実際にタップして操作できるiOSプロトタイプにしました。", "iphone", true),
                evidence("career-e2", .learning, "学習", "ユーザーインタビューの記事を読む", "8月18日", [("ユーザーリサーチ", "research")], "インタビュー質問の設計と誘導的な質問を避ける方法を整理しました。", "person.2", false),
                evidence("career-e3", .output, "アウトプット", "プロダクト案のプレゼンを実施", "8月12日", [("プレゼンテーション", "presentation"), ("プロダクト戦略", "strategy")], "チームに案、優先順位、次の計画を説明しました。", "display", false)
            ]
        case "domain-health":
            return [
                evidence("health-e1", .practice, "実践", "5kmの軽いランを完了", "8月28日", [("ランニング", "running"), ("ペース", "pace")], "無理のないペースで走り、終わった後に呼吸と脚の状態を記録しました。", "figure.run", true),
                evidence("health-e2", .learning, "学習", "回復に関する内容を読む", "8月21日", [("回復", "recovery")], "トレーニング後のストレッチと睡眠が翌日の状態に与える影響を整理しました。", "leaf", false),
                evidence("health-e3", .project, "プロジェクト", "10kmの小さな目標を設定", "8月10日", [("ランニング", "running")], "目標を毎週できる小さな練習に分けました。", "scope", false)
            ]
        case "domain-mind":
            return [
                evidence("mind-e1", .output, "アウトプット", "今週の振り返りを書く", "8月29日", [("振り返り", "reflection")], "最近繰り返し出てきた不安と、本当に進めたいことを分けて記録しました。", "quote.bubble", true),
                evidence("mind-e2", .learning, "学習", "成長テーマの記事を読む", "8月14日", [("読書", "reading")], "リズムと自分への期待について、3つの問いを残しました。", "book.closed", false),
                evidence("mind-e3", .practice, "実践", "寝る前10分の振り返り", "8月08日", [("振り返り", "reflection")], "短い時間で、今日できた小さなことを記録しました。", "moon", false)
            ]
        case "domain-relationships":
            return [
                evidence("rel-e1", .practice, "実践", "友人のプロジェクト案を整理", "8月27日", [("他者サポート", "helping-others"), ("表現", "speaking")], "相手が詰まっていた部分を、すぐ動ける小さなステップに分けました。", "heart", true),
                evidence("rel-e2", .output, "アウトプット", "小さな共有をした", "8月15日", [("発表", "presentation"), ("物語", "storytelling")], "自分の制作プロセスを友人に説明し、新しいフィードバックも受け取りました。", "person.2", false),
                evidence("rel-e3", .learning, "学習", "コミュニケーションメモを整理", "8月08日", [("表現", "speaking")], "相手が話し続けやすい質問の仕方を記録しました。", "bubble.left", false)
            ]
        default:
            return [
                evidence("creative-e1", .output, "アウトプット", "ビジュアルプロトタイプを1版完成", "8月27日", [("ビジュアルプロトタイプ", "visual-prototyping"), ("UXデザイン", "ux-design")], "ページ構造、イラスト、インタラクションのリズムを、1つの見せられる版にまとめました。", "square.on.square", true),
                evidence("creative-e2", .practice, "実践", "ホームの島レイアウトを調整", "8月19日", [("UXデザイン", "ux-design")], "ビジュアル参考に合わせて、階層と重なりを修正しました。", "rectangle.3.group", false),
                evidence("creative-e3", .learning, "学習", "物語表現の参考を整理", "8月12日", [("物語表現", "photo-storytelling")], "成長記録を小さな世界の変化として見せる方法を観察しました。", "bubble.left.and.bubble.right", false)
            ]
        }
    }

    static func insights(for domain: GrowthDomain) -> [IslandInsightItem] {
        let firstSkill = domain.skills.first?.localizedTitle ?? "この方向"
        let firstID = domain.skills.first?.id ?? "composition"
        return [
            IslandInsightItem(
                id: "active",
                title: "最近より活発な方向",
                message: "この1か月、「\(firstSkill)」に関する記録が多く出ています。",
                why: "過去30日間で、この島には関連記録が4件あり、そのうち3件は実際の練習やアウトプットに関係しています。",
                icon: "chart.line.uptrend.xyaxis",
                tint: Color(red: 0.40, green: 0.66, blue: 0.86),
                relatedSkills: [(firstSkill, firstID)]
            ),
            IslandInsightItem(
                id: "together",
                title: "一緒に育っているスキル",
                message: "最近の記録では、隣り合う2つのスキルがよく同時に現れています。お互いを支え合っている可能性があります。",
                why: "直近6件の証拠のうち、3件が2つ以上のスキルに関連しています。",
                icon: "point.3.connected.trianglepath.dotted",
                tint: Color(red: 0.48, green: 0.72, blue: 0.54),
                relatedSkills: Array(domain.skills.prefix(2)).map { ($0.localizedTitle, $0.id) }
            ),
            IslandInsightItem(
                id: "practice",
                title: "実際に使い始めています",
                message: "この期間、学習記録が実際のプロジェクトや練習へ移り始めています。注目してよい変化です。",
                why: "過去3件の関連記録のうち、2件は実際の練習、プロジェクト推進、作品のアウトプットから来ています。",
                icon: "arrow.triangle.branch",
                tint: Color(red: 0.56, green: 0.50, blue: 0.82),
                relatedSkills: [(firstSkill, firstID)]
            ),
            IslandInsightItem(
                id: "next",
                title: "次に試せること",
                message: "次に余裕があれば、「この成長が具体的にどの判断を変えたか」を一度記録してみてもよさそうです。",
                why: "すでに行動の証拠は十分にあります。判断の変化も少し足すと、成長の道筋をより振り返りやすくなります。",
                icon: "lightbulb",
                tint: Color(red: 0.88, green: 0.64, blue: 0.25),
                relatedSkills: [(firstSkill, firstID)]
            )
        ]
    }

    private static func event(_ id: String, _ date: String, _ title: String, _ skillTitle: String, _ skillID: String, _ badge: String, _ type: GrowthEventType, _ detail: String) -> IslandGrowthEvent {
        IslandGrowthEvent(id: id, date: date, title: title, skillTitle: skillTitle, skillID: skillID, badge: badge, type: type, detail: detail)
    }

    private static func evidence(_ id: String, _ filter: EvidenceFilter, _ typeLabel: String, _ title: String, _ date: String, _ tags: [(String, String)], _ note: String, _ attachmentIcon: String?, _ favorite: Bool) -> IslandEvidenceItem {
        IslandEvidenceItem(id: id, filter: filter, typeLabel: typeLabel, title: title, date: date, skillTags: tags.map { (title: $0.0, id: $0.1) }, note: note, attachmentIcon: attachmentIcon, isFavorite: favorite)
    }
}

private struct IslandTimelineTab: View {
    let domain: GrowthDomain
    let tint: Color
    let onSelectSkill: (String) -> Void
    @State private var selectedRange: IslandTimelineRange = .month
    @State private var selectedEvent: IslandGrowthEvent?

    private var events: [IslandGrowthEvent] {
        IslandDetailMockData.events(for: domain)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                rangePicker
                organicTimeline
            }
            .padding(.horizontal, 22)
            .padding(.top, 22)
            .padding(.bottom, 34)
        }
        .sheet(item: $selectedEvent) { event in
            GrowthEventDetailSheet(event: event, tint: tint, onSelectSkill: onSelectSkill)
                .presentationDetents([.height(300)])
        }
    }

    private var rangePicker: some View {
        HStack(spacing: 10) {
            ForEach(IslandTimelineRange.allCases) { range in
                Button {
                    selectedRange = range
                } label: {
                    Text(range.rawValue)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(selectedRange == range ? Color.white : GrowColors.text.opacity(0.72))
                        .padding(.horizontal, 15)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(selectedRange == range ? tint : GrowColors.softBlue.opacity(0.40)))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var organicTimeline: some View {
        ZStack(alignment: .topLeading) {
            GrowthBranchPath()
                .stroke(tint.opacity(0.64), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 84, height: 438)
                .offset(x: 20, y: 18)

            VStack(spacing: 18) {
                ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                    HStack(alignment: .center, spacing: 14) {
                        GrowthEventNode(event: event, tint: tint)
                            .offset(x: index.isMultiple(of: 2) ? 0 : 12)

                        Button {
                            selectedEvent = event
                        } label: {
                            GrowthEventCard(event: event, tint: tint)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.leading, index.isMultiple(of: 2) ? 0 : 18)
                }
            }
        }
    }
}

private struct GrowthBranchPath: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addCurve(
            to: CGPoint(x: rect.midX - 10, y: rect.height * 0.33),
            control1: CGPoint(x: rect.minX, y: rect.height * 0.13),
            control2: CGPoint(x: rect.maxX, y: rect.height * 0.22)
        )
        path.addCurve(
            to: CGPoint(x: rect.midX + 12, y: rect.height * 0.66),
            control1: CGPoint(x: rect.minX, y: rect.height * 0.44),
            control2: CGPoint(x: rect.maxX, y: rect.height * 0.54)
        )
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.maxY),
            control1: CGPoint(x: rect.minX, y: rect.height * 0.77),
            control2: CGPoint(x: rect.maxX, y: rect.height * 0.88)
        )
        return path
    }
}

private struct GrowthEventNode: View {
    let event: IslandGrowthEvent
    let tint: Color

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Image(systemName: event.type.icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 54, height: 54)
                .background(Circle().fill(Color.white.opacity(0.86)))
                .overlay(Circle().stroke(tint.opacity(0.22), lineWidth: 1))
                .shadow(color: GrowColors.shadow.opacity(0.12), radius: 9, x: 0, y: 5)

            Image(systemName: "leaf.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color(red: 0.55, green: 0.72, blue: 0.58))
                .offset(x: 8, y: -2)
        }
        .frame(width: 72)
    }
}

private struct GrowthEventCard: View {
    let event: IslandGrowthEvent
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(event.date)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(GrowColors.secondaryText)

            Text(event.title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(GrowColors.text)
                .lineLimit(2)

            HStack(spacing: 7) {
                smallBadge(event.skillTitle, color: tint)
                smallBadge(event.badge, color: badgeColor)
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white.opacity(0.84))
                .shadow(color: GrowColors.shadow.opacity(0.09), radius: 12, x: 0, y: 7)
        )
    }

    private var badgeColor: Color {
        switch event.type {
        case .stageChange: return Color(red: 0.52, green: 0.67, blue: 0.90)
        case .output: return Color(red: 0.55, green: 0.48, blue: 0.78)
        case .project: return Color(red: 0.48, green: 0.70, blue: 0.54)
        default: return tint
        }
    }

    private func smallBadge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(color)
            .lineLimit(1)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Capsule().fill(color.opacity(0.14)))
    }
}

private struct GrowthEventDetailSheet: View {
    let event: IslandGrowthEvent
    let tint: Color
    let onSelectSkill: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: event.type.icon)
                    .foregroundStyle(tint)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(tint.opacity(0.14)))
                VStack(alignment: .leading, spacing: 3) {
                    Text(event.type.label)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(tint)
                    Text(event.title)
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(GrowColors.text)
                }
            }
            Text(event.detail)
                .font(.system(size: 15))
                .foregroundStyle(GrowColors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                onSelectSkill(event.skillID)
            } label: {
                Label(event.skillTitle, systemImage: "arrow.right.circle")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(tint)
                    .padding(.horizontal, 13)
                    .padding(.vertical, 9)
                    .background(Capsule().fill(tint.opacity(0.14)))
            }
            .buttonStyle(.plain)
            Spacer()
        }
        .padding(24)
        .background(GrowColors.background)
    }
}

private struct IslandEvidenceTab: View {
    let domain: GrowthDomain
    let tint: Color
    let onSelectSkill: (String) -> Void
    @State private var selectedFilter: EvidenceFilter = .all
    @State private var selectedEvidence: IslandEvidenceItem?

    private var items: [IslandEvidenceItem] {
        let all = IslandDetailMockData.evidence(for: domain)
        guard selectedFilter != .all else { return all }
        return all.filter { $0.filter == selectedFilter }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                filterPicker

                ForEach(items) { item in
                    EvidenceLibraryCard(item: item, tint: tint, onSelectSkill: onSelectSkill) {
                        selectedEvidence = item
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 22)
            .padding(.bottom, 34)
        }
        .sheet(item: $selectedEvidence) { evidence in
            EvidenceDetailSheet(item: evidence, tint: tint, onSelectSkill: onSelectSkill)
                .presentationDetents([.height(330)])
        }
    }

    private var filterPicker: some View {
        HStack(spacing: 9) {
            ForEach(EvidenceFilter.allCases) { filter in
                Button {
                    selectedFilter = filter
                } label: {
                    Text(filter.rawValue)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(selectedFilter == filter ? Color.white : GrowColors.text.opacity(0.72))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(Capsule().fill(selectedFilter == filter ? tint : GrowColors.softBlue.opacity(0.40)))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct EvidenceLibraryCard: View {
    let item: IslandEvidenceItem
    let tint: Color
    let onSelectSkill: (String) -> Void
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            HStack(alignment: .top, spacing: 13) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 11, weight: .semibold))
                        Text(item.typeLabel)
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(tint)

                    Text(item.title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(GrowColors.text)
                        .lineLimit(2)

                    FlowTags(tags: item.skillTags, tint: tint, onSelectSkill: onSelectSkill)

                    Text(item.note)
                        .font(.system(size: 13))
                        .foregroundStyle(GrowColors.secondaryText)
                        .lineLimit(2)

                    HStack {
                        Text(item.date)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(GrowColors.secondaryText)
                        Spacer()
                        Image(systemName: item.isFavorite ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(item.isFavorite ? tint : GrowColors.secondaryText.opacity(0.7))
                    }
                }

                if let attachmentIcon = item.attachmentIcon {
                    Image(systemName: attachmentIcon)
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(tint)
                        .frame(width: 58, height: 58)
                        .background(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(GrowColors.softBlue.opacity(0.52))
                        )
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.white.opacity(0.84))
                    .shadow(color: GrowColors.shadow.opacity(0.08), radius: 13, x: 0, y: 7)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(GrowColors.line.opacity(0.72), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct FlowTags: View {
    let tags: [(title: String, id: String)]
    let tint: Color
    let onSelectSkill: (String) -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 6) { tagButtons }
            VStack(alignment: .leading, spacing: 6) { tagButtons }
        }
    }

    private var tagButtons: some View {
        ForEach(tags, id: \.id) { tag in
            Button {
                onSelectSkill(tag.id)
            } label: {
                Text(tag.title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(tint)
                    .lineLimit(1)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(tint.opacity(0.13)))
            }
            .buttonStyle(.plain)
        }
    }
}

private struct EvidenceDetailSheet: View {
    let item: IslandEvidenceItem
    let tint: Color
    let onSelectSkill: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text(item.typeLabel)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(tint)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(tint.opacity(0.13)))

            Text(item.title)
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(GrowColors.text)
            Text(item.note)
                .font(.system(size: 15))
                .foregroundStyle(GrowColors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            FlowTags(tags: item.skillTags, tint: tint, onSelectSkill: onSelectSkill)
            Text(item.date)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(GrowColors.secondaryText)
            Spacer()
        }
        .padding(24)
        .background(GrowColors.background)
    }
}

private struct IslandInsightTab: View {
    let domain: GrowthDomain
    let tint: Color
    let onSelectSkill: (String) -> Void
    @State private var expandedIDs: Set<String> = []

    private var insights: [IslandInsightItem] {
        IslandDetailMockData.insights(for: domain)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                ForEach(insights) { insight in
                    InsightCard(
                        insight: insight,
                        isExpanded: expandedIDs.contains(insight.id),
                        onToggle: {
                            if expandedIDs.contains(insight.id) {
                                expandedIDs.remove(insight.id)
                            } else {
                                expandedIDs.insert(insight.id)
                            }
                        },
                        onSelectSkill: onSelectSkill
                    )
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 22)
            .padding(.bottom, 34)
        }
    }
}

private struct InsightCard: View {
    let insight: IslandInsightItem
    let isExpanded: Bool
    let onToggle: () -> Void
    let onSelectSkill: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(insight.title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(GrowColors.text)
                    Text(insight.message)
                        .font(.system(size: 13))
                        .foregroundStyle(GrowColors.text.opacity(0.74))
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                InsightMiniVisual(icon: insight.icon, tint: insight.tint)
            }

            FlowTags(tags: insight.relatedSkills, tint: insight.tint, onSelectSkill: onSelectSkill)

            Button(action: onToggle) {
                HStack(spacing: 5) {
                    Text("なぜそう言える？")
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(insight.tint)
            }
            .buttonStyle(.plain)

            if isExpanded {
                Text(insight.why)
                    .font(.system(size: 12))
                    .foregroundStyle(GrowColors.secondaryText)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .fill(Color.white.opacity(0.58))
                    )
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(insight.tint.opacity(0.10))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.72), lineWidth: 1)
        )
    }
}

private struct InsightMiniVisual: View {
    let icon: String
    let tint: Color

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.70))
                .frame(width: 62, height: 62)
            Image(systemName: icon)
                .font(.system(size: 25, weight: .semibold))
                .foregroundStyle(tint)
        }
    }
}

private enum IslandTab: String, CaseIterable, Identifiable {
    case skills
    case timeline
    case notes
    case insight

    var id: String { rawValue }

    var titleKey: String {
        switch self {
        case .skills: return "island.tab.skills"
        case .timeline: return "island.tab.timeline"
        case .notes: return "island.tab.notes"
        case .insight: return "island.tab.insight"
        }
    }
}

struct IllustrationPlaceholder: View {
    let titleKey: String
    let icon: String
    let tint: Color

    var body: some View {
        RoundedRectangle(cornerRadius: 28, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [tint.opacity(0.18), GrowColors.mist.opacity(0.35), Color.white.opacity(0.58)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay {
                VStack(spacing: 12) {
                    Image(systemName: icon)
                        .font(.system(size: 42, weight: .light))
                        .foregroundStyle(tint)
                    Text(L10n.key(titleKey))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(GrowColors.secondaryText)
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(Color.white.opacity(0.72)))
    }
}

private struct SkillAreaCard: View {
    let skill: GrowthSkill
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: "leaf")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 38, height: 38)
                .background(Circle().fill(tint.opacity(0.16)))

            Text(verbatim: skill.localizedTitle)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(GrowColors.text)
                .lineLimit(2)
                .minimumScaleFactor(0.8)

            Text(L10n.key(skill.stage.rawValue))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(GrowColors.secondaryText)

            if !skill.subskills.isEmpty {
                Text(L10n.format("island.skill.subskillCount", skill.subskills.count))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(tint)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 130, alignment: .topLeading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(GrowColors.surface))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(GrowColors.line))
    }
}

private struct TimelineList: View {
    let records: [GrowthRecord]

    var body: some View {
        VStack(spacing: 10) {
            ForEach(records.prefix(5)) { record in
                HStack(spacing: 12) {
                    Circle()
                        .fill(GrowColors.primary)
                        .frame(width: 10, height: 10)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.key(record.title))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(GrowColors.text)
                        Text(verbatim: record.date.monthDayText)
                            .font(.system(size: 12))
                            .foregroundStyle(GrowColors.secondaryText)
                    }
                    Spacer()
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(GrowColors.surface))
            }
        }
    }
}

private struct PlaceholderPanel: View {
    let titleKey: String
    let bodyKey: String
    let icon: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(tint)
            Text(L10n.key(titleKey))
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(GrowColors.text)
            Text(L10n.key(bodyKey))
                .font(.system(size: 15))
                .foregroundStyle(GrowColors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(GrowColors.surface))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(GrowColors.line))
    }
}

private struct IslandOverviewView_Previews: PreviewProvider {
    static var previews: some View {
        GrowPreviewHost { path in
            IslandOverviewView(domainID: "domain-photography", path: path)
        }
        .environment(\.locale, Locale(identifier: "ja"))
        .previewDisplayName("Photography Detail")
    }
}
