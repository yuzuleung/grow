import SwiftUI

final class SkillMapZoomState: ObservableObject {
    @Published var scale: CGFloat = 0.78
    @Published var offset: CGSize = .zero

    private var gestureStartScale: CGFloat = 0.78
    private var gestureStartOffset: CGSize = .zero

    let minScale: CGFloat = 0.70
    let maxScale: CGFloat = 2.65

    var semanticLevelText: String {
        switch scale {
        case ..<1.05:
            return "Domain"
        case ..<1.72:
            return "Skill"
        case ..<2.22:
            return "Subskill"
        default:
            return "Evidence"
        }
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
            scale = 0.78
            offset = .zero
            beginGesture()
        }
    }

    private func clampedScale(_ value: CGFloat) -> CGFloat {
        min(max(value, minScale), maxScale)
    }

    private func clampedOffset(_ proposed: CGSize, viewport: CGSize, canvas: CGSize) -> CGSize {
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
