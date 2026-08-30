import SwiftUI

struct SkillBranchView: View {
    let parent: SkillNode
    let child: SkillNode
    let parentPoint: CGPoint
    let childPoint: CGPoint
    let zoom: CGFloat
    let isHighlighted: Bool
    let isDimmed: Bool
    let reveal: Bool

    var body: some View {
        OrganicBranch(from: parentPoint, to: childPoint)
            .trim(from: 0, to: reveal ? 1 : 0.08)
            .stroke(
                child.domain.color.opacity(isDimmed ? 0.06 : (isHighlighted ? 0.70 : SkillVisualizationStyle.lineOpacity(to: child, zoom: zoom))),
                style: StrokeStyle(
                    lineWidth: isHighlighted ? SkillVisualizationStyle.lineWidth(from: parent, to: child) + 0.9 : SkillVisualizationStyle.lineWidth(from: parent, to: child),
                    lineCap: .round
                )
            )
            .shadow(color: child.domain.color.opacity(isHighlighted ? 0.35 : 0.08), radius: isDimmed ? 0 : (isHighlighted ? 8 : 2))
            .animation(.easeOut(duration: child.isNewToday ? 1.15 : 0.82).delay(child.isNewToday ? 0.18 : 0), value: reveal)
    }
}

private struct OrganicBranch: Shape {
    let from: CGPoint
    let to: CGPoint

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: from)
        let delta = CGPoint(x: to.x - from.x, y: to.y - from.y)
        let sway = min(max(abs(delta.x) * 0.22 + abs(delta.y) * 0.04, 20), 66)
        let direction: CGFloat = delta.x >= 0 ? 1 : -1
        let control1 = CGPoint(x: from.x + delta.x * 0.28 + sway * 0.10 * direction, y: from.y + delta.y * 0.22 - sway * 0.45)
        let control2 = CGPoint(x: from.x + delta.x * 0.76 - sway * 0.08 * direction, y: from.y + delta.y * 0.78 + sway * 0.28)
        path.addCurve(to: to, control1: control1, control2: control2)
        return path
    }
}
