import SwiftUI
import UIKit

struct HomeMapView: View {
    @Binding var path: [GrowRoute]

    var body: some View {
        WorldScene(path: $path)
    }
}

struct BundlePNGImage: View {
    @Environment(\.growTheme) private var theme
    let name: String
    var body: some View {
        if theme.isConstellation && (name.hasPrefix("island_lv") || name.hasPrefix("growth_island_") || name.hasPrefix("reward_")) {
            Image(systemName: "sparkle").resizable().scaledToFit().foregroundStyle(theme.accent.opacity(0.8)).padding(8)
        } else if let image {
            Image(uiImage: image).resizable()
        } else {
            Color.clear
        }
    }
    private var image: UIImage? {
        let url = Bundle.main.url(forResource: name, withExtension: "png")
            ?? Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "Images")
        return url.flatMap { UIImage(contentsOfFile: $0.path) }
    }
}

#Preview("World scene") {
    GrowPreviewHost { path in
        HomeMapView(path: path)
    }
}
