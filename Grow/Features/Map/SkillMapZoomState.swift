import SwiftUI

final class SkillMapZoomState: ObservableObject {
    @Published var scale: CGFloat = 0.86
    @Published var offset: CGSize = .zero

    private var gestureStartScale: CGFloat = 0.86
    private var gestureStartOffset: CGSize = .zero
    private var initialScale: CGFloat = 0.86
    private var initialOffset: CGSize = .zero
    private var didConfigureInitialCamera = false

    let minScale: CGFloat = 0.50
    let maxScale: CGFloat = 2.65

    var semanticLevelText: String {
        switch scale {
        case ..<0.86:
            return L10n.string("map.level.overview")
        case ..<1.45:
            return L10n.string("map.level.growthMap")
        case ..<2.08:
            return L10n.string("map.level.branch")
        default:
            return L10n.string("map.level.evidence")
        }
    }

    func configureInitialCamera(for skills: [SkillNode], viewport: CGSize, canvas: CGSize) {
        guard !didConfigureInitialCamera else { return }
        let important = skills.filter { skill in
            skill.level == .domain || skill.isFeaturedOnOverview || skill.isUserPinned || skill.evidenceCount >= 3 || skill.hasRecentGrowth
        }
        let points = (important.isEmpty ? skills : important).map { SkillMapLayout.point(for: $0, in: canvas) }
        guard let first = points.first else { return }

        let bounds = points.dropFirst().reduce(CGRect(origin: first, size: .zero)) { rect, point in
            rect.union(CGRect(origin: point, size: .zero))
        }.insetBy(dx: -120, dy: -120)

        let fitted = min((viewport.width - 18) / max(bounds.width, 1), (viewport.height - 24) / max(bounds.height, 1))
        initialScale = min(max(fitted, minScale), 0.92)

        let canvasCenter = CGPoint(x: canvas.width / 2, y: canvas.height / 2)
        let viewportCenter = CGPoint(x: viewport.width / 2, y: viewport.height / 2)
        let boundsCenter = CGPoint(x: bounds.midX, y: bounds.midY)
        initialOffset = CGSize(
            width: viewportCenter.x - (viewportCenter.x + (boundsCenter.x - canvasCenter.x) * initialScale),
            height: viewportCenter.y - (viewportCenter.y + (boundsCenter.y - canvasCenter.y) * initialScale)
        )
        initialOffset = clampedOffset(initialOffset, viewport: viewport, canvas: canvas, scale: initialScale)

        scale = initialScale
        offset = initialOffset
        didConfigureInitialCamera = true
        beginGesture()
    }

    func beginGesture() {
        gestureStartScale = scale
        gestureStartOffset = offset
    }

    func updateMagnification(_ value: CGFloat, viewport: CGSize, canvas: CGSize) {
        scale = clampedScale(gestureStartScale * value)
        offset = clampedOffset(offset, viewport: viewport, canvas: canvas)
    }

    func finishMagnification(_ value: CGFloat, viewport: CGSize, canvas: CGSize) {
        scale = clampedScale(gestureStartScale * value)
        offset = clampedOffset(offset, viewport: viewport, canvas: canvas)
        gestureStartScale = scale
        gestureStartOffset = offset
    }

    func updateDrag(_ translation: CGSize, viewport: CGSize, canvas: CGSize) {
        let proposed = CGSize(
            width: gestureStartOffset.width + translation.width,
            height: gestureStartOffset.height + translation.height
        )
        offset = clampedOffset(proposed, viewport: viewport, canvas: canvas)
    }

    func finishDrag(_ translation: CGSize, viewport: CGSize, canvas: CGSize) {
        updateDrag(translation, viewport: viewport, canvas: canvas)
        gestureStartOffset = offset
    }

    func zoomIn(viewport: CGSize, canvas: CGSize) {
        withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
            scale = clampedScale(scale * 1.32)
            offset = clampedOffset(offset, viewport: viewport, canvas: canvas)
            beginGesture()
        }
    }

    func zoomOut(viewport: CGSize, canvas: CGSize) {
        withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
            scale = clampedScale(scale * 0.76)
            offset = clampedOffset(offset, viewport: viewport, canvas: canvas)
            beginGesture()
        }
    }

    func reset() {
        withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
            scale = initialScale
            offset = initialOffset
            beginGesture()
        }
    }

    private func clampedScale(_ value: CGFloat) -> CGFloat {
        min(max(value, minScale), maxScale)
    }

    private func clampedOffset(_ proposed: CGSize, viewport: CGSize, canvas: CGSize) -> CGSize {
        clampedOffset(proposed, viewport: viewport, canvas: canvas, scale: scale)
    }

    private func clampedOffset(_ proposed: CGSize, viewport: CGSize, canvas: CGSize, scale: CGFloat) -> CGSize {
        let scaledWidth = canvas.width * scale
        let scaledHeight = canvas.height * scale
        let maxX = max((scaledWidth - viewport.width) / 2 + 44, 0)
        let maxY = max((scaledHeight - viewport.height) / 2 + 44, 0)
        return CGSize(
            width: min(max(proposed.width, -maxX), maxX),
            height: min(max(proposed.height, -maxY), maxY)
        )
    }
}
