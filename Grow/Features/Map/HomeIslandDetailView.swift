import SwiftUI
import UIKit

struct HomeIslandDetailView: View {
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    @State private var insight: HomeGrowthInsight?
    @State private var showsMimoChat = false

    var body: some View {
        HomeRoomScene(
            // The Home sentence is authored by the on-device model when it is
            // available. A local sentence is intentionally reserved for a
            // failed/unavailable response, not shown ahead of the AI result.
            aiFeedback: insight?.usedAI == true
                ? [insight?.recentState, insight?.letter].compactMap { $0 }.filter { !$0.isEmpty }
                : [],
            world: appState.world,
            todayOneGoal: appState.profile.todayOneGoal,
            unreadLetterCount: appState.unreadLetterCount,
            onHistory: { path.append(.history) },
            onLetter: { path.append(.aiLetters()) },
            onChat: { showsMimoChat = true },
            onSettings: { path.append(.me) }
        )
        .foregroundStyle(theme.text)
        .navigationTitle("Home")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .task(id: "\(appState.world.evidence.count)-\(appState.world.skills.count)") {
            let result = await GrowthOrganizer.reflectHome(
                world: appState.world,
                outputLanguagePreference: appState.profile.aiOutputLanguage
            )
            guard !Task.isCancelled else { return }
            insight = result
        }
        .fullScreenCover(isPresented: $showsMimoChat) {
            ReflectionChatView()
                .environmentObject(appState)
        }
    }
}

/// Home is a quiet base inside the world. The four illustrated possessions are
/// the navigation — there is no enclosing panel or app-style icon grid.
private struct HomeRoomScene: View {
    @Environment(\.growTheme) private var theme
    let aiFeedback: [String]
    let world: GrowthWorld
    let todayOneGoal: String?
    let unreadLetterCount: Int
    let onHistory: () -> Void
    let onLetter: () -> Void
    let onChat: () -> Void
    let onSettings: () -> Void
    @State private var celebrateMilestone = false

    private var feedbackLines: [String] {
        HomeAchievementFeed.lines(
            world: world,
            aiFeedback: aiFeedback,
            todayOneGoal: todayOneGoal
        )
    }

    var body: some View {
        GeometryReader { proxy in
            let size = entrySize(in: proxy.size)
            ZStack {
                if theme.isConstellation { GrowSeaBackground() } else { HomeBackground() }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        HomeDynamicFeedback(lines: feedbackLines)
                            .frame(maxWidth: 360)
                            .padding(.horizontal, 18)
                            .padding(.top, 22)
                            .overlay(alignment: .bottom) {
                                if celebrateMilestone {
                                    HomeMilestoneSparkles().offset(y: 20).allowsHitTesting(false)
                                }
                            }
                        Spacer(minLength: 36)
                        HStack(alignment: .center, spacing: 12) {
                            entry(image: "growth_homeDiary", title: "記録の履歴", size: size, action: onHistory)
                                .offset(y: 7)
                            entry(image: "growth_homeLetter", title: "AIからの手紙", size: size, unread: unreadLetterCount, action: onLetter)
                                .offset(y: -7)
                        }
                        .padding(.horizontal, 15)
                        Spacer(minLength: 36)
                        HStack(alignment: .center, spacing: 12) {
                            entry(image: "growth_homeLamp", title: "AIと話す", size: size, glow: true, action: onChat)
                                .offset(y: -7)
                            entry(image: "growth_homeChest", title: "自分と設定", size: size, action: onSettings)
                                .offset(y: 7)
                        }
                        .padding(.horizontal, 15)
                        Spacer(minLength: 32)
                    }
                    .frame(maxWidth: 540)
                    .frame(minHeight: proxy.size.height)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .onAppear {
            guard HomeAchievementFeed.hasRecentLevelUp(in: world) else { return }
            withAnimation(.easeOut(duration: 0.22)) { celebrateMilestone = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                withAnimation(.easeOut(duration: 0.30)) { celebrateMilestone = false }
            }
        }
    }

    private func entry(image: String, title: String, size: CGFloat, unread: Int = 0, glow: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            if theme.isConstellation {
                VStack(spacing: 12) {
                    ZStack(alignment: .topTrailing) {
                        Image(systemName: image == "growth_homeDiary" ? "book.closed" : image == "growth_homeLetter" ? "envelope" : image == "growth_homeLamp" ? "bubble.left.and.bubble.right" : "person.crop.circle")
                            .font(.system(size: 40, weight: .ultraLight)).foregroundStyle(theme.accent)
                            .frame(width: size, height: size * 0.75)
                        if unread > 0 { Circle().fill(Color.red).frame(width: 9, height: 9).padding(12) }
                    }
                    Text(verbatim: title).font(.system(size: 14, weight: .semibold, design: .rounded)).foregroundStyle(theme.text)
                }.frame(maxWidth: .infinity)
            } else {
                HomeEntryItem(imageName: image, title: title, size: size, unreadCount: unread, hasConversationGlow: glow)
                    .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(HomeEntryButtonStyle())
        .accessibilityLabel(title)
    }

    private func entrySize(in size: CGSize) -> CGFloat {
        min(164, max(105, min(size.width * 0.36, size.height * 0.22)))
    }

}

private struct HomeBackground: View {
    var body: some View {
        GeometryReader { proxy in
            BundlePNGImage(name: "growth_homeSeaBg")
                .scaledToFill()
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
                .overlay(Color.white.opacity(0.05))
                .ignoresSafeArea()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

private struct HomeDynamicFeedback: View {
    @Environment(\.growTheme) private var theme
    let lines: [String]

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            let index = Int(context.date.timeIntervalSinceReferenceDate / 30) % max(lines.count, 1)
            Text(verbatim: lines[index])
                .id(index)
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.text)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 17)
                .padding(.vertical, 11)
                .shadow(color: theme.isConstellation ? Color.clear : Color.white.opacity(0.9), radius: 5)
                .transition(.opacity)
                .animation(.easeInOut(duration: 0.55), value: index)
        }
    }
}

private enum HomeAchievementFeed {
    static func lines(world: GrowthWorld, aiFeedback: [String], todayOneGoal: String?) -> [String] {
        let local = GrowthFeedbackFeed.lines(world: world)
        return (aiFeedback.filter { local.contains($0) } + local).reduce(into: []) { if !$0.contains($1) { $0.append($1) } }

    }

    static func hasRecentLevelUp(in world: GrowthWorld) -> Bool {
        recentLevelUp(in: world) != nil
    }

    private static func recentLevelUp(in world: GrowthWorld) -> (name: String, level: Int)? {
        let cutoff = Date().addingTimeInterval(-60 * 60 * 24)
        for domain in world.orderedDomains {
            let domainEvidence = world.evidence(for: domain.id)
            guard let latest = domainEvidence.first, latest.date >= cutoff else { continue }
            if let migratedAt = world.suppressCelebrationsBefore, latest.createdAt <= migratedAt { continue }
            let state = world.energyState(for: domain.id)
            if state.crossedLevel(byAdding: latest.energyValue) {
                return (domain.name, state.level)
            }
        }
        return nil
    }

    private static func displayTitle(for item: GrowthEvidence, world: GrowthWorld) -> String {
        if !item.title.isEmpty { return item.title }
        return world.skill(id: item.skillId)?.name ?? "新しい経験"
    }
}

private struct HomeMilestoneSparkles: View {
    @Environment(\.growTheme) private var theme
    var body: some View {
        HStack(spacing: 26) {
            ForEach(0..<7, id: \.self) { index in
                Image(systemName: index.isMultiple(of: 2) ? "sparkle" : "star.fill")
                    .font(.system(size: index.isMultiple(of: 2) ? 11 : 7, weight: .bold))
                    .foregroundStyle(index.isMultiple(of: 2) ? theme.sand : theme.seaBlue.opacity(0.72))
                    .offset(y: index.isMultiple(of: 2) ? -7 : 5)
            }
        }
        .transition(.opacity.combined(with: .scale(scale: 0.86)))
    }
}

private struct HomeEntryItem: View {
    @Environment(\.growTheme) private var theme
    let imageName: String
    let title: String
    let size: CGFloat
    var unreadCount: Int = 0
    var hasConversationGlow = false

    var body: some View {
        VStack(spacing: 5) {
            ZStack {
                if hasConversationGlow {
                    Circle()
                        .fill(theme.softBlue.opacity(0.52))
                        .frame(width: size * 0.72, height: size * 0.72)
                        .blur(radius: 14)
                }
                BundlePNGImage(name: imageName)
                    .scaledToFit()
                    .frame(width: size, height: size)
                    .shadow(color: theme.seaBlue.opacity(0.16), radius: 11, y: 7)

                if unreadCount > 0 {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 11, height: 11)
                        .overlay(Circle().stroke(Color.white, lineWidth: 1.6))
                        .frame(width: size, height: size, alignment: .topTrailing)
                        .padding(.top, size * 0.14)
                        .padding(.trailing, size * 0.12)
                }
            }
            .frame(width: size, height: size)

            Text(title)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(theme.text)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: max(116, size + 8))
    }
}

private struct HomeEntryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.86 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}

