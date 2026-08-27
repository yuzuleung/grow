import SwiftUI

enum SkillMapLayout {
    static func canvasSize(for viewport: CGSize) -> CGSize {
        CGSize(width: max(viewport.width * 1.42, 760), height: max(viewport.height * 1.48, 980))
    }

    static func point(for skill: SkillNode, in canvas: CGSize) -> CGPoint {
        CGPoint(x: skill.position.x * canvas.width, y: skill.position.y * canvas.height)
    }

    static func branchPairs(in skills: [SkillNode]) -> [SkillBranchPair] {
        let ids = Set(skills.map(\.id))
        return skills.compactMap { child in
            guard let parentID = child.parentSkillID, ids.contains(parentID) else {
                return nil
            }
            return SkillBranchPair(parentID: parentID, childID: child.id)
        }
    }
}

struct SkillBranchPair: Identifiable {
    let parentID: String
    let childID: String

    var id: String {
        "\(parentID)|\(childID)"
    }
}
