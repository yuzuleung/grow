import SwiftUI
import UIKit

struct HomeMapView: View {
    @Binding var path: [GrowRoute]

    var body: some View {
        WorldScene(path: $path)
    }
}

struct BundlePNGImage: View {
    let name: String
    var body: some View {
        if let image {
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
