import SwiftUI

@main
struct GrowApp: App {
    @StateObject private var appState = GrowAppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var appState: GrowAppState
    @State private var path: [GrowRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            HomeMapView(path: $path)
                .navigationDestination(for: GrowRoute.self) { route in
                    switch route {
                    case .addGrowth:
                        AddGrowthView(path: $path)
                    case let .extraction(text, category):
                        SkillExtractionView(path: $path, inputText: text, category: category)
                    case .updated:
                        SkillMapUpdatedView(path: $path)
                    case let .detail(skillID):
                        SkillDetailView(skillID: skillID)
                    case .growthOverTime:
                        GrowthOverTimeView()
                    case .editGrowthMap:
                        EditGrowthMapView()
                    }
                }
        }
        .tint(GrowColors.primary)
    }
}

enum GrowRoute: Hashable {
    case addGrowth
    case extraction(String, GrowthCategory)
    case updated
    case detail(String)
    case growthOverTime
    case editGrowthMap
}

struct GrowPreviewHost<Content: View>: View {
    @State private var path: [GrowRoute] = []
    @StateObject private var appState = GrowAppState()
    let content: (Binding<[GrowRoute]>) -> Content

    var body: some View {
        NavigationStack(path: $path) {
            content($path)
        }
        .environmentObject(appState)
        .tint(GrowColors.primary)
    }
}

#Preview("Grow App") {
    ContentView()
        .environmentObject(GrowAppState())
}
