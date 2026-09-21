import SwiftUI

@main
struct GrowApp: App {
    @StateObject private var appState = GrowAppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environment(\.locale, GrowLocale.presentation)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var appState: GrowAppState
    @State private var homePath: [GrowRoute] = []
    @State private var worldPath: [GrowRoute] = []
    @State private var addPath: [GrowRoute] = []
    @State private var growthPath: [GrowRoute] = []
    @State private var mePath: [GrowRoute] = []

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch appState.selectedTab {
                case .home:
                    homeStack
                case .world:
                    worldStack
                case .add:
                    addStack
                case .growth:
                    growthStack
                case .me:
                    meStack
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if shouldShowTabBar {
                GrowCustomTabBar(selectedTab: $appState.selectedTab)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 8)
            }
        }
        .tint(GrowColors.primary)
        .ignoresSafeArea(.container, edges: .bottom)
        .ignoresSafeArea(.keyboard, edges: .bottom)
    }

    private var shouldShowTabBar: Bool {
        switch appState.selectedTab {
        case .home:
            return homePath.isEmpty
        case .world:
            return worldPath.isEmpty
        case .add:
            return addPath.isEmpty
        case .growth:
            return growthPath.isEmpty
        case .me:
            return mePath.isEmpty
        }
    }

    private var homeStack: some View {
        NavigationStack(path: $homePath) {
            HomeMapView(selectedTab: $appState.selectedTab, path: $homePath)
                .toolbar(.hidden, for: .navigationBar)
                .ignoresSafeArea(.all)
                .growNavigationDestinations(path: $homePath)
        }
        .background {
            BundlePNGImage(name: "growth_home_sea_bg")
                .scaledToFill()
                .ignoresSafeArea(.all)
        }
        .ignoresSafeArea(.all)
    }

    private var worldStack: some View {
        NavigationStack(path: $worldPath) {
            WorldView(path: $worldPath)
                .growNavigationDestinations(path: $worldPath)
        }
    }

    private var addStack: some View {
        NavigationStack(path: $addPath) {
            AddGrowthView(path: $addPath)
                .toolbar(.hidden, for: .navigationBar)
                .ignoresSafeArea(.all)
                .growNavigationDestinations(path: $addPath)
        }
        .background {
            BundlePNGImage(name: "growth_home_sea_bg")
                .scaledToFill()
                .ignoresSafeArea(.all)
        }
        .ignoresSafeArea(.all)
    }

    private var growthStack: some View {
        NavigationStack(path: $growthPath) {
            GrowthOverTimeView()
                .growNavigationDestinations(path: $growthPath)
        }
    }

    private var meStack: some View {
        NavigationStack(path: $mePath) {
            MeView(path: $mePath)
                .growNavigationDestinations(path: $mePath)
        }
    }
}

enum GrowTab: Hashable {
    case home
    case world
    case add
    case growth
    case me
}

private struct GrowCustomTabBar: View {
    @Binding var selectedTab: GrowTab

    var body: some View {
        HStack(spacing: 0) {
            tab(.home, "tab.home", "house")
            tab(.world, "tab.world", "globe.asia.australia")
            tab(.add, "tab.add", "plus.circle.fill")
            tab(.growth, "tab.growth", "clock.arrow.circlepath")
            tab(.me, "tab.me", "person")
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(Color.white.opacity(0.66))
                .overlay(
                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                        .stroke(Color.white.opacity(0.58), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.08), radius: 18, x: 0, y: 8)
        )
    }

    private func tab(_ tab: GrowTab, _ titleKey: String, _ icon: String) -> some View {
        Button {
            selectedTab = tab
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: tab == .add ? 28 : 22, weight: .regular))
                Text(L10n.key(titleKey))
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
            }
            .foregroundStyle(selectedTab == tab ? GrowColors.primary : GrowColors.text.opacity(0.78))
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(
                Capsule()
                    .fill(selectedTab == tab ? GrowColors.primary.opacity(0.13) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }
}

private extension View {
    func growNavigationDestinations(path: Binding<[GrowRoute]>) -> some View {
        navigationDestination(for: GrowRoute.self) { route in
            switch route {
            case let .addGrowth(domainID):
                AddGrowthView(path: path, domainID: domainID)
            case let .extraction(text, category, domainID):
                SkillExtractionView(path: path, inputText: text, category: category, domainID: domainID)
            case .updated:
                SkillMapUpdatedView(path: path)
            case let .detail(skillID):
                SkillDetailView(skillID: skillID)
            case .growthOverTime:
                GrowthOverTimeView()
            case .editGrowthMap:
                EditGrowthMapView()
            case .goals:
                GoalsView()
            case .focusAreas:
                FocusAreasView()
            case let .meSetting(kind):
                MeSettingDetailView(kind: kind)
            case let .island(domainID):
                IslandOverviewView(domainID: domainID, path: path)
            }
        }
        .tint(GrowColors.primary)
    }
}

enum GrowRoute: Hashable {
    case addGrowth(domainID: String? = nil)
    case extraction(String, GrowthCategory, String? = nil)
    case updated
    case detail(String)
    case growthOverTime
    case editGrowthMap
    case goals
    case focusAreas
    case meSetting(String)
    case island(String)
}

struct GrowPreviewHost<Content: View>: View {
    @State private var path: [GrowRoute] = []
    @StateObject private var appState = GrowAppState()
    let content: (Binding<[GrowRoute]>) -> Content

    var body: some View {
        NavigationStack(path: $path) {
            content($path)
                .growNavigationDestinations(path: $path)
        }
        .environmentObject(appState)
        .environment(\.locale, GrowLocale.presentation)
        .tint(GrowColors.primary)
    }
}

private struct GrowApp_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .environmentObject(GrowAppState())
            .previewDisplayName("Grow App")
    }
}
