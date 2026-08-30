import SwiftUI

struct SkillMapView: View {
    let skills: [SkillNode]
    var highlightedIDs: Set<String> = []
    var animated: Bool = false
    var onSelect: (SkillNode) -> Void = { _ in }

    @StateObject private var zoomState = SkillMapZoomState()

    var body: some View {
        SkillMapCanvas(
            skills: skills,
            highlightedIDs: highlightedIDs,
            animated: animated,
            zoomState: zoomState,
            onSelect: onSelect
        )
    }
}

private struct SkillMapView_Previews: PreviewProvider {
    static var previews: some View {
        ZStack {
            GrowBackground()
            SkillMapView(
                skills: MockGrowthData.augustSkillsAfterToday,
                highlightedIDs: ["swiftui", "ios-development", "navigation"],
                animated: true
            )
            .padding(20)
        }
        .previewDisplayName("Interactive Skill Map")
    }
}
