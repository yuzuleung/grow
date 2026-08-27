import SwiftUI

struct SkillBranchView: View {
    let parent: SkillNode
    let child: SkillNode
    let parentPoint: CGPoint
    let childPoint: CGPoint
    let zoom: CGFloat
    let isHighlighted: Bool
    let reveal: Bool

    var body: some View {
        OrganicBranch(from: parentPoint, to: childPoint)
            .trim(from: 0, to: reveal ? 1 : 0.08)
            .stroke(
                child.domain.color.opacity(isHighlighted ? 0.70 : SkillVisualizationStyle.lineOpacity(to: child, zoom: zoom)),
                style: StrokeStyle(
                    lineWidth: isHighlighted ? SkillVisualizationStyle.lineWidth(from: parent, to: child) + 0.9 : SkillVisualizationStyle.lineWidth(from: parent, to: child),
                    lineCap: .round
                )
            )
            .shadow(color: child.domain.color.opacity(isHighlighted ? 0.35 : 0.08), radius: isHighlighted ? 8 : 2)
            .animation(.easeOut(duration: 0.8), value: reveal)
    }
}

private struct OrganicBranch: Shape {
    let from: CGPoint
    let to: CGPoint

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: from)
        let delta = CGPoint(x: to.x - from.x, y: to.y - from.y)
        let sway = min(max(abs(delta.x) * 0.18, 18), 54)
        let control1 = CGPoint(x: from.x + delta.x * 0.32, y: from.y + delta.y * 0.18 - sway)
        let control2 = CGPoint(x: from.x + delta.x * 0.70, y: from.y + delta.y * 0.78 + sway * 0.36)
        path.addCurve(to: to, control1: control1, control2: control2)
        return path
    }
}
