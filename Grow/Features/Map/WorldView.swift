import SwiftUI

struct WorldView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]

    var body: some View {
        HomeMapView(selectedTab: selectedTabBinding, path: $path)
            .toolbar(.hidden, for: .navigationBar)
            .ignoresSafeArea(.all)
    }

    private var selectedTabBinding: Binding<GrowTab> {
        Binding(
            get: { appState.selectedTab },
            set: { appState.selectedTab = $0 }
        )
    }
}

private struct WorldView_Previews: PreviewProvider {
    static var previews: some View {
        GrowPreviewHost { path in
            WorldView(path: path)
        }
        .previewDisplayName("World")
    }
}
