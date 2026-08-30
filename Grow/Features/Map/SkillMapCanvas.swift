import SwiftUI

struct SkillMapCanvas: View {
    let skills: [SkillNode]
    let highlightedIDs: Set<String>
    let animated: Bool
    @ObservedObject var zoomState: SkillMapZoomState
    let onSelect: (SkillNode) -> Void

    @State private var reveal = false

    var body: some View {
        GeometryReader { proxy in
            let viewport = proxy.size
            let canvas = SkillMapLayout.canvasSize(for: viewport)

            ZStack(alignment: .bottomTrailing) {
                ZStack {
                    ForEach(SkillMapLayout.branchPairs(in: skills)) { pair in
                        if let parent = skill(pair.parentID), let child = skill(pair.childID) {
                            SkillBranchView(
                                parent: parent,
                                child: child,
                                parentPoint: SkillMapLayout.point(for: parent, in: canvas),
                                childPoint: SkillMapLayout.point(for: child, in: canvas),
                                zoom: zoomState.scale,
                                isHighlighted: highlightedIDs.contains(parent.id) || highlightedIDs.contains(child.id),
                                isDimmed: !highlightedIDs.isEmpty && !highlightedIDs.contains(parent.id) && !highlightedIDs.contains(child.id),
                                reveal: !animated || reveal
                            )
                        }
                    }

                    ForEach(skills) { node in
                        SkillNodeView(
                            node: node,
                            zoom: zoomState.scale,
                            isHighlighted: highlightedIDs.contains(node.id),
                            isDimmed: !highlightedIDs.isEmpty && !highlightedIDs.contains(node.id),
                            isRevealed: !animated || reveal
                        )
                        .position(SkillMapLayout.point(for: node, in: canvas))
                        .onTapGesture { onSelect(node) }
                    }
                }
                .frame(width: canvas.width, height: canvas.height)
                .scaleEffect(zoomState.scale)
                .offset(zoomState.offset)
                .frame(width: viewport.width, height: viewport.height)
                .contentShape(Rectangle())
                .gesture(panGesture(viewport: viewport, canvas: canvas))
                .simultaneousGesture(zoomGesture(viewport: viewport, canvas: canvas))
                .onTapGesture(count: 2) {
                    zoomState.zoomIn(viewport: viewport, canvas: canvas)
                }

                MapContextCrumb(level: zoomState.semanticLevelText, context: contextText(viewport: viewport, canvas: canvas))
                    .padding(.leading, 8)
                    .padding(.bottom, 8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)

                MapZoomControls(
                    canZoomIn: zoomState.scale < zoomState.maxScale,
                    canZoomOut: zoomState.scale > zoomState.minScale,
                    zoomIn: { zoomState.zoomIn(viewport: viewport, canvas: canvas) },
                    zoomOut: { zoomState.zoomOut(viewport: viewport, canvas: canvas) },
                    reset: zoomState.reset
                )
                .padding(.trailing, 8)
                .padding(.bottom, 8)
            }
            .clipped()
            .onAppear {
                zoomState.configureInitialCamera(for: skills, viewport: viewport, canvas: canvas)
                reveal = true
            }
        }
    }

    private func skill(_ id: String) -> SkillNode? {
        skills.first { $0.id == id }
    }

    private func zoomGesture(viewport: CGSize, canvas: CGSize) -> some Gesture {
        MagnificationGesture()
            .onChanged { value in
                zoomState.updateMagnification(value, viewport: viewport, canvas: canvas)
            }
            .onEnded { value in
                zoomState.finishMagnification(value, viewport: viewport, canvas: canvas)
            }
    }

    private func panGesture(viewport: CGSize, canvas: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 3)
            .onChanged { value in
                zoomState.updateDrag(value.translation, viewport: viewport, canvas: canvas)
            }
            .onEnded { value in
                zoomState.finishDrag(value.translation, viewport: viewport, canvas: canvas)
            }
    }

    private func contextText(viewport: CGSize, canvas: CGSize) -> String {
        guard zoomState.scale >= 0.86 else {
            return L10n.string("map.context.overview")
        }

        let canvasCenter = CGPoint(
            x: canvas.width / 2 - zoomState.offset.width / max(zoomState.scale, 0.01),
            y: canvas.height / 2 - zoomState.offset.height / max(zoomState.scale, 0.01)
        )

        let candidates: [SkillNode]
        if zoomState.scale < 1.45 {
            candidates = skills.filter { $0.level == .domain }
        } else if zoomState.scale < 2.08 {
            candidates = skills.filter { $0.level == .skill }
        } else {
            candidates = skills.filter { $0.level != .domain }
        }

        guard let nearest = candidates.min(by: {
            distance(SkillMapLayout.point(for: $0, in: canvas), canvasCenter) < distance(SkillMapLayout.point(for: $1, in: canvas), canvasCenter)
        }) else {
            return L10n.string("map.context.overview")
        }

        return breadcrumb(for: nearest)
    }

    private func breadcrumb(for node: SkillNode) -> String {
        guard let parentID = node.parentSkillID, let parent = skill(parentID) else {
            return node.localizedTitle
        }
        if let grandID = parent.parentSkillID, let grand = skill(grandID) {
            return L10n.format("map.breadcrumb.two", grand.localizedTitle, parent.localizedTitle)
        }
        return parent.localizedTitle
    }

    private func distance(_ lhs: CGPoint, _ rhs: CGPoint) -> CGFloat {
        hypot(lhs.x - rhs.x, lhs.y - rhs.y)
    }
}

private struct MapContextCrumb: View {
    let level: String
    let context: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(L10n.key("map.title"))
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(GrowColors.secondaryText.opacity(0.78))
            HStack(spacing: 7) {
                Image(systemName: "point.3.connected.trianglepath.dotted")
                Text(verbatim: context)
                Text(L10n.format("map.context.level", level))
                    .foregroundStyle(GrowColors.secondaryText.opacity(0.72))
            }
        }
        .font(.system(size: 12, weight: .semibold))
        .foregroundStyle(GrowColors.secondaryText)
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Capsule().fill(Color.black.opacity(0.24)))
    }
}

private struct MapZoomControls: View {
    let canZoomIn: Bool
    let canZoomOut: Bool
    let zoomIn: () -> Void
    let zoomOut: () -> Void
    let reset: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            controlButton(icon: "minus.magnifyingglass", isEnabled: canZoomOut, action: zoomOut)
            controlButton(icon: "arrow.counterclockwise", isEnabled: true, action: reset)
            controlButton(icon: "plus.magnifyingglass", isEnabled: canZoomIn, action: zoomIn)
        }
        .padding(6)
        .background(
            Capsule()
                .fill(Color.black.opacity(0.25))
                .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))
        )
    }

    private func controlButton(icon: String, isEnabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(isEnabled ? GrowColors.text : GrowColors.secondaryText.opacity(0.42))
                .frame(width: 34, height: 34)
                .background(Circle().fill(Color.white.opacity(isEnabled ? 0.10 : 0.04)))
        }
        .disabled(!isEnabled)
        .buttonStyle(.plain)
    }
}
