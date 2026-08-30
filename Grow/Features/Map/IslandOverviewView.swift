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
                .font(.system(size: 36, weight: .semibold, design: .serif))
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

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let heroHeight = size.height * 0.515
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
                    .font(.system(size: 34, weight: .regular, design: .serif))
                    .foregroundStyle(careerBlue)

                HStack(spacing: 18) {
                    Text("Lv.10")
                    Text("82%")
                }
                .font(.system(size: 17, weight: .medium, design: .serif))
                .foregroundStyle(careerBlue)

                ProgressView(value: 0.82)
                    .tint(careerAccent)
                    .frame(width: 128)
                    .scaleEffect(x: 1, y: 1.35, anchor: .center)
            }
            .padding(.leading, 30)
            .padding(.top, size.height * 0.145)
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
                                .font(.system(size: 13, weight: .medium, design: .serif))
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
                    .font(.system(size: 19, weight: .medium, design: .serif))
                    .foregroundStyle(careerBlue)
                HStack(spacing: 14) {
                    Text("Lv.10")
                    Text("82%")
                }
                .font(.system(size: 14, weight: .medium, design: .serif))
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
                .font(.system(size: 13, weight: .medium, design: .serif))
                .foregroundStyle(careerBlue)
                .lineLimit(1)
                .minimumScaleFactor(0.56)
                .multilineTextAlignment(.center)
                .frame(height: 18, alignment: .center)

            Text(L10n.format("home.island.level", skill.level))
                .font(.system(size: 12, weight: .medium, design: .serif))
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

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let heroHeight = size.height * 0.515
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
                    .font(.system(size: 32, weight: .regular, design: .serif))
                    .foregroundStyle(cozyBlue)

                HStack(spacing: 17) {
                    Text("Lv.\(config.level)")
                    Text("\(Int(config.progress * 100))%")
                }
                .font(.system(size: 16, weight: .medium, design: .serif))
                .foregroundStyle(cozyBlue)

                ProgressView(value: config.progress)
                    .tint(config.tint)
                    .frame(width: 126)
                    .scaleEffect(x: 1, y: 1.35, anchor: .center)
            }
            .padding(.leading, 30)
            .padding(.top, size.height * 0.150)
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
                                .font(.system(size: 13, weight: .medium, design: .serif))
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
                    .font(.system(size: 19, weight: .medium, design: .serif))
                    .foregroundStyle(cozyBlue)
                HStack(spacing: 14) {
                    Text("Lv.\(config.level)")
                    Text("\(Int(config.progress * 100))%")
                }
                .font(.system(size: 14, weight: .medium, design: .serif))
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
                .font(.system(size: 13, weight: .medium, design: .serif))
                .foregroundStyle(cozyBlue)
                .lineLimit(1)
                .minimumScaleFactor(0.50)
                .multilineTextAlignment(.center)
                .frame(height: 18, alignment: .center)

            Text(L10n.format("home.island.level", skill.level))
                .font(.system(size: 12, weight: .medium, design: .serif))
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

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let heroHeight = size.height * 0.545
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
                    .font(.system(size: 32, weight: .regular, design: .serif))
                    .foregroundStyle(photographyBlue)

                HStack(spacing: 17) {
                    Text("Lv.3")
                    Text("68%")
                }
                .font(.system(size: 16, weight: .medium, design: .serif))
                .foregroundStyle(photographyBlue)

                ProgressView(value: 0.68)
                    .tint(photographyAccent)
                    .frame(width: 126)
                    .scaleEffect(x: 1, y: 1.35, anchor: .center)
            }
            .padding(.leading, 30)
            .padding(.top, size.height * 0.150)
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
                                .font(.system(size: 13, weight: .medium, design: .serif))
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
                    .font(.system(size: 19, weight: .medium, design: .serif))
                    .foregroundStyle(photographyBlue)
                HStack(spacing: 14) {
                    Text("Lv.3")
                    Text("68%")
                }
                .font(.system(size: 14, weight: .medium, design: .serif))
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
                .font(.system(size: 13, weight: .medium, design: .serif))
                .foregroundStyle(photographyBlue)
                .lineLimit(1)
                .minimumScaleFactor(0.56)
                .multilineTextAlignment(.center)
                .frame(height: 18, alignment: .center)

            Text(L10n.format("home.island.level", level))
                .font(.system(size: 12, weight: .medium, design: .serif))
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
    case month = "本月"
    case threeMonths = "3个月"
    case year = "今年"
    case all = "全部"

    var id: String { rawValue }
}

private enum EvidenceFilter: String, CaseIterable, Identifiable {
    case all = "全部"
    case learning = "学习"
    case practice = "实践"
    case project = "项目"
    case output = "输出"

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
        case .newSkill: return "新技能"
        case .newSubskill: return "新分支"
        case .evidence: return "新记录"
        case .stageChange: return "阶段变化"
        case .project: return "项目"
        case .output: return "输出"
        case .goal: return "目标进展"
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
                event("photo-1", "8月30日", "夜景摄影练习", "布光", "lighting", "实践中", .project, "在低光环境里尝试补光，并保留了两张对比照片。"),
                event("photo-2", "8月22日", "新增成长记录：街角构图", "构图", "composition", "新 Evidence", .evidence, "记录了一次街拍里的取景选择。"),
                event("photo-3", "8月18日", "布光升级到 Lv.2", "布光", "lighting", "学习中 → 实践中", .stageChange, "布光开始从阅读笔记进入实际拍摄。"),
                event("photo-4", "8月10日", "解锁新子技能：构图", "构图", "composition", "新分支", .newSubskill, "摄影岛上长出了一个更明确的构图分支。")
            ]
        case "domain-projects":
            return [
                event("career-1", "8月30日", "更新产品路线图", "产品策略", "strategy", "输出", .output, "把接下来的实现顺序整理成更清楚的路径。"),
                event("career-2", "8月26日", "完成数据复盘", "数据分析", "data-analysis", "学习中 → 实践中", .stageChange, "数据分析开始出现在真实项目里。"),
                event("career-3", "8月18日", "主导需求整理", "项目推进", "product-management", "项目", .project, "把分散需求收束成可执行的下一步。"),
                event("career-4", "8月12日", "完成 5 位用户访谈", "用户研究", "research", "实践", .evidence, "访谈记录成为产品判断的依据。")
            ]
        case "domain-health":
            return [
                event("health-1", "8月28日", "完成一次 5km 慢跑", "跑步", "running", "实践", .project, "用轻松配速完成训练，并记录恢复感受。"),
                event("health-2", "8月21日", "新增恢复记录", "恢复", "recovery", "新 Evidence", .evidence, "睡眠和拉伸记录开始稳定出现。"),
                event("health-3", "8月16日", "跑步进入学习中", "跑步", "running", "开始接触 → 学习中", .stageChange, "从偶尔运动变成有计划地记录。"),
                event("health-4", "8月08日", "关注配速变化", "配速", "pace", "新分支", .newSubskill, "健康岛上出现了更具体的跑步观察点。")
            ]
        case "domain-mind":
            return [
                event("mind-1", "8月29日", "写下本周反思", "反思", "reflection", "输出", .output, "把零散感受整理成一段可以回看的记录。"),
                event("mind-2", "8月20日", "反思进入实践中", "反思", "reflection", "学习中 → 实践中", .stageChange, "反思开始更稳定地出现在每周记录里。"),
                event("mind-3", "8月14日", "阅读成长主题文章", "阅读", "reading", "学习", .evidence, "读完后保留了几个影响选择的小问题。"),
                event("mind-4", "8月06日", "新的分支长出来了", "阅读", "reading", "新技能", .newSkill, "内心岛开始从记录扩展到阅读。")
            ]
        case "domain-relationships":
            return [
                event("rel-1", "8月27日", "帮朋友梳理项目想法", "支持他人", "helping-others", "实践", .project, "把对方分散的想法整理成可以继续推进的小步骤。"),
                event("rel-2", "8月20日", "一次更清楚的沟通", "表达", "speaking", "实践中", .stageChange, "表达开始从临场反应变成有意识的组织。"),
                event("rel-3", "8月15日", "做了一次小分享", "展示", "presentation", "输出", .output, "把自己的过程讲给别人听。"),
                event("rel-4", "8月08日", "新增支持他人记录", "支持他人", "helping-others", "新 Evidence", .evidence, "关系岛上出现了更具体的陪伴记录。")
            ]
        default:
            return [
                event("creative-1", "8月27日", "完成一版视觉 prototype", "视觉原型", "visual-prototyping", "输出", .output, "把想法变成可以真实查看的界面。"),
                event("creative-2", "8月19日", "上传设计过程截图", "UX 设计", "ux-design", "新 Evidence", .evidence, "保留了从草图到页面结构的变化。"),
                event("creative-3", "8月12日", "叙事表达开始变明显", "叙事", "photo-storytelling", "学习中 → 实践中", .stageChange, "记录里开始出现更多关于表达意图的判断。"),
                event("creative-4", "8月04日", "新增创作方向", "构图", "composition", "新分支", .newSubskill, "创作岛上长出了一个更具体的构图方向。")
            ]
        }
    }

    static func evidence(for domain: GrowthDomain) -> [IslandEvidenceItem] {
        switch domain.id {
        case "domain-photography":
            return [
                evidence("photo-e1", .practice, "实践", "黄金时刻练习", "8月30日", [("布光", "lighting"), ("构图", "composition")], "第一次同时观察自然光、补光和画面重心。", "photo", true),
                evidence("photo-e2", .learning, "学习", "阅读布光笔记", "8月18日", [("布光", "lighting")], "整理了窗边自然光和反光板的使用场景。", "book.closed", false),
                evidence("photo-e3", .output, "输出", "完成一组街拍选择", "8月12日", [("构图", "composition"), ("叙事", "photo-storytelling")], "从 40 张照片里选出 6 张，形成一组小故事。", "rectangle.stack", false)
            ]
        case "domain-projects":
            return [
                evidence("career-e1", .practice, "实践", "完成 Mimo iOS prototype", "8月26日", [("SwiftUI", "visual-prototyping"), ("Prototyping", "visual-prototyping"), ("Navigation", "product-management")], "第一次把想法做成一个真正可以点击操作的 iOS prototype。", "iphone", true),
                evidence("career-e2", .learning, "学习", "阅读用户访谈文章", "8月18日", [("用户研究", "research")], "整理了如何设计访谈问题以及避免诱导性提问。", "person.2", false),
                evidence("career-e3", .output, "输出", "做了一次产品方案 presentation", "8月12日", [("Presentation", "presentation"), ("Product Strategy", "strategy")], "向团队说明方案、优先级和下一步计划。", "display", false)
            ]
        case "domain-health":
            return [
                evidence("health-e1", .practice, "实践", "完成 5km 慢跑", "8月28日", [("跑步", "running"), ("配速", "pace")], "保持轻松配速完成训练，结束后记录了呼吸和腿部状态。", "figure.run", true),
                evidence("health-e2", .learning, "学习", "阅读恢复相关内容", "8月21日", [("恢复", "recovery")], "整理了训练后拉伸和睡眠对第二天状态的影响。", "leaf", false),
                evidence("health-e3", .project, "项目", "制定 10km 小目标", "8月10日", [("跑步", "running")], "把目标拆成每周可以完成的小训练。", "scope", false)
            ]
        case "domain-mind":
            return [
                evidence("mind-e1", .output, "输出", "写下本周反思", "8月29日", [("反思", "reflection")], "把最近反复出现的焦虑感和真正想推进的事分开记录。", "quote.bubble", true),
                evidence("mind-e2", .learning, "学习", "阅读成长主题文章", "8月14日", [("阅读", "reading")], "留下了三个关于节奏和自我期待的问题。", "book.closed", false),
                evidence("mind-e3", .practice, "实践", "睡前 10 分钟复盘", "8月08日", [("反思", "reflection")], "用很短的时间记录今天做成的一件小事。", "moon", false)
            ]
        case "domain-relationships":
            return [
                evidence("rel-e1", .practice, "实践", "帮朋友梳理项目想法", "8月27日", [("支持他人", "helping-others"), ("表达", "speaking")], "把对方困住的部分拆成几个能马上行动的小步骤。", "heart", true),
                evidence("rel-e2", .output, "输出", "做了一次小分享", "8月15日", [("展示", "presentation"), ("叙事", "storytelling")], "向朋友说明自己的制作过程，也听到了新的反馈。", "person.2", false),
                evidence("rel-e3", .learning, "学习", "整理沟通笔记", "8月08日", [("表达", "speaking")], "记录了怎样提问更容易让对方继续说下去。", "bubble.left", false)
            ]
        default:
            return [
                evidence("creative-e1", .output, "输出", "完成一版视觉 prototype", "8月27日", [("视觉原型", "visual-prototyping"), ("UX 设计", "ux-design")], "把页面结构、插画和交互节奏放到同一个可演示版本里。", "square.on.square", true),
                evidence("creative-e2", .practice, "实践", "调整首页岛屿布局", "8月19日", [("UX 设计", "ux-design")], "根据视觉参考修正层级和遮挡问题。", "rectangle.3.group", false),
                evidence("creative-e3", .learning, "学习", "整理叙事参考", "8月12日", [("叙事", "photo-storytelling")], "观察如何让一个成长记录更像小世界变化。", "bubble.left.and.bubble.right", false)
            ]
        }
    }

    static func insights(for domain: GrowthDomain) -> [IslandInsightItem] {
        let firstSkill = domain.skills.first?.localizedTitle ?? "这个方向"
        let firstID = domain.skills.first?.id ?? "composition"
        return [
            IslandInsightItem(
                id: "active",
                title: "最近更活跃的方向",
                message: "过去一个月，你在「\(firstSkill)」相关的记录出现得比较多。",
                why: "过去 30 天内，这个岛屿有 4 条相关记录，其中 3 条和真实练习或输出有关。",
                icon: "chart.line.uptrend.xyaxis",
                tint: Color(red: 0.40, green: 0.66, blue: 0.86),
                relatedSkills: [(firstSkill, firstID)]
            ),
            IslandInsightItem(
                id: "together",
                title: "一起成长的技能",
                message: "最近几次记录里，两个相邻技能经常同时出现，说明它们可能正在互相支撑。",
                why: "最近 6 条 Evidence 里，有 3 条同时关联了两个以上 Skill。",
                icon: "point.3.connected.trianglepath.dotted",
                tint: Color(red: 0.48, green: 0.72, blue: 0.54),
                relatedSkills: Array(domain.skills.prefix(2)).map { ($0.localizedTitle, $0.id) }
            ),
            IslandInsightItem(
                id: "practice",
                title: "开始真正用起来了",
                message: "这段时间，学习记录开始转向真实项目或练习，这可能是一个值得留意的变化。",
                why: "过去 3 次相关记录中，有 2 次来自真实练习、项目推进或作品输出。",
                icon: "arrow.triangle.branch",
                tint: Color(red: 0.56, green: 0.50, blue: 0.82),
                relatedSkills: [(firstSkill, firstID)]
            ),
            IslandInsightItem(
                id: "next",
                title: "下一个可以试试",
                message: "下次如果愿意，可以试着记录一次：这次成长具体改变了你的哪个判断。",
                why: "目前记录里已经有不少行动证据，补上一点判断变化，会让成长路径更容易回看。",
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
                    Text("为什么这样说？")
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
