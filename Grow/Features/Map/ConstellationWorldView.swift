import SwiftUI
import UIKit

private enum ConstellationPalette {
    static let background = Color(red: 0.035, green: 0.065, blue: 0.13)
    static let line = Color(red: 0.70, green: 0.78, blue: 0.86)
    static let star = Color(red: 1.0, green: 0.94, blue: 0.78)
    static let sectors: [Color] = [
        Color(red: 235/255, green: 211/255, blue: 147/255),
        Color(red: 145/255, green: 185/255, blue: 231/255),
        Color(red: 146/255, green: 210/255, blue: 177/255),
        Color(red: 195/255, green: 166/255, blue: 226/255),
        Color(red: 227/255, green: 160/255, blue: 188/255),
        Color(red: 232/255, green: 172/255, blue: 124/255)
    ]
    static let guideOpacity = 0.24
    static let connectionOpacity = 0.64
    static let lineWidth: CGFloat = 0.65
}

struct ConstellationBackground: View {
    var body: some View {
        ZStack {
            ConstellationPalette.background
            LinearGradient(colors: [Color(red: 0.07, green: 0.12, blue: 0.22), ConstellationPalette.background], startPoint: .top, endPoint: .bottom)
            Canvas { context, size in
                for index in 0..<70 {
                    let hash = ConstellationLayout.stableHash("background.\(index)")
                    let x = CGFloat(hash % 10_000) / 10_000 * size.width
                    let y = CGFloat((hash >> 16) % 10_000) / 10_000 * size.height
                    let radius: CGFloat = index.isMultiple(of: 9) ? 1 : 0.55
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: radius * 2, height: radius * 2)), with: .color(.white.opacity(0.15)))
                }
            }.allowsHitTesting(false)
        }.ignoresSafeArea()
    }
}

struct ConstellationWorldView: View {
    let world: GrowthWorld
    let greeting: String
    let active: Bool
    let entering: Bool
    let onMimo: () -> Void
    let onIsland: (String) -> Void

    private var domainsBySector: [[GrowthDomain]] {
        (0..<6).map { index in world.orderedDomains.filter { ConstellationLayout.sector(for: $0) == index } }
    }

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let sectors = domainsBySector
            let groups = ConstellationLayout.groups(in: world)
            ZStack {
                chart(size: size, groups: groups)
                    .opacity(entering ? 0 : 1)
                    .allowsHitTesting(false)
                ForEach(0..<6, id: \.self) { index in
                    sectorControl(index: index, domains: sectors[index], size: size)
                        .opacity(entering ? 0 : 1)
                    sectorLabel(index: index, domains: sectors[index])
                        .position(labelPosition(index: index, size: size, groups: groups))
                        .opacity(entering ? 0 : 1)
                        .allowsHitTesting(false)
                }
                ConstellationMimoStar(greeting: greeting, active: active, entering: entering, action: onMimo)
                    .position(center)
            }
            .frame(width: size.width, height: size.height)
            .clipped()
        }
    }

    private func labelPosition(index: Int, size: CGSize, groups: [ConstellationLayout.Group]) -> CGPoint {
        let x: [CGFloat] = [0.5, 0.82, 0.82, 0.5, 0.18, 0.18]
        let limits: [(CGFloat, CGFloat)] = [(0.15, 0.22), (0.37, 0.48), (0.64, 0.75), (0.88, 0.97), (0.64, 0.75), (0.37, 0.48)]
        let positions = groups.filter { $0.sector == index }.flatMap { group in
            group.stars.flatMap { star in [displayPosition(star.position, sector: index)] + star.evidenceIDs.dropFirst().map { satellitePosition(id: $0, star: star, sector: index) } }
        }
        let bottom = positions.map(\.y).max() ?? limits[index].0 - 0.04
        let y = min(limits[index].1, max(limits[index].0, bottom + 19 / max(size.height, 1)))
        return CGPoint(x: size.width * x[index], y: size.height * y)
    }

    private func displayPosition(_ position: CGPoint, sector: Int) -> CGPoint {
        let source: [(CGFloat, CGFloat)] = [(0.06, 0.24), (0.24, 0.43), (0.57, 0.76), (0.76, 0.94), (0.57, 0.76), (0.24, 0.43)]
        let target: [(CGFloat, CGFloat)] = [(0.025, 0.16), (0.245, 0.40), (0.51, 0.67), (0.77, 0.90), (0.51, 0.67), (0.245, 0.40)]
        let (a, b) = source[sector], (c, d) = target[sector]
        return CGPoint(x: position.x, y: c + min(1, max(0, (position.y-a)/(b-a))) * (d-c))
    }

    private func satellitePosition(id: String, star: ConstellationLayout.Star, sector: Int) -> CGPoint {
        let hash = ConstellationLayout.stableHash(id + ".world-satellite")
        let angle = Double(hash % 10_000) / 10_000 * 2 * Double.pi
        let radius = 0.016 + Double((hash >> 16) % 10_000) / 10_000 * 0.048
        let base = displayPosition(star.position, sector: sector)
        let xRange: [(CGFloat, CGFloat)] = [(0.05, 0.95), (0.69, 0.97), (0.69, 0.97), (0.05, 0.95), (0.03, 0.31), (0.03, 0.31)]
        let yRange: [(CGFloat, CGFloat)] = [(0.02, 0.17), (0.245, 0.415), (0.505, 0.69), (0.77, 0.91), (0.505, 0.69), (0.245, 0.415)]
        let x = min(xRange[sector].1, max(xRange[sector].0, base.x + CGFloat(cos(angle) * radius)))
        let y = min(yRange[sector].1, max(yRange[sector].0, base.y + CGFloat(sin(angle) * radius * 0.55)))
        return CGPoint(x: x, y: y)
    }

    @ViewBuilder private func sectorControl(index: Int, domains: [GrowthDomain], size: CGSize) -> some View {
        if domains.count == 1, let domain = domains.first {
            Button { onIsland(domain.id) } label: {
                ConstellationRegion(index: index).fill(Color.white.opacity(0.001))
                    .contentShape(ConstellationRegion(index: index))
            }
            .buttonStyle(.plain).frame(width: size.width, height: size.height)
            .accessibilityLabel("\(domain.name)、レベル\(world.energyState(for: domain.id).level)")
        } else if !domains.isEmpty {
            Menu {
                ForEach(domains) { domain in Button(domain.name) { onIsland(domain.id) } }
            } label: {
                ConstellationRegion(index: index).fill(Color.white.opacity(0.001))
                    .contentShape(ConstellationRegion(index: index))
            }.frame(width: size.width, height: size.height)
            .accessibilityLabel("\(domains.map(\.name).joined(separator: "、"))の島を選ぶ")
        }
    }

    private func sectorLabel(index: Int, domains: [GrowthDomain]) -> some View {
        VStack(spacing: 1) {
            Text(domains.isEmpty ? ConstellationLayout.sectorNames[index] : domains.map(\.name).joined(separator: "・"))
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .lineLimit(2).minimumScaleFactor(0.75)
            if domains.count == 1, let domain = domains.first {
                Text("Lv. \(world.energyState(for: domain.id).level)").font(.system(size: 9, weight: .medium, design: .rounded)).opacity(0.78)
            }
        }
        .multilineTextAlignment(.center)
        .foregroundStyle(ConstellationPalette.sectors[index])
        .frame(width: 100)
    }

    private func chart(size: CGSize, groups: [ConstellationLayout.Group]) -> some View {
        Canvas { context, _ in
            // Gentle partial orbits extend beyond the available map rather than
            // framing the user's world as a closed diagram.
            for (start, control1, control2, end) in [
                (CGPoint(x: -0.15, y: 0.22), CGPoint(x: 0.18, y: 0.03), CGPoint(x: 0.72, y: 0.11), CGPoint(x: 1.15, y: 0.30)),
                (CGPoint(x: -0.15, y: 0.53), CGPoint(x: 0.15, y: 0.32), CGPoint(x: 0.68, y: 0.38), CGPoint(x: 1.15, y: 0.60)),
                (CGPoint(x: -0.15, y: 0.76), CGPoint(x: 0.22, y: 0.94), CGPoint(x: 0.76, y: 0.89), CGPoint(x: 1.15, y: 0.68)),
                (CGPoint(x: -0.18, y: 0.38), CGPoint(x: 0.12, y: 0.19), CGPoint(x: 0.42, y: 0.34), CGPoint(x: 0.83, y: 0.22)),
                (CGPoint(x: 0.12, y: 0.84), CGPoint(x: 0.46, y: 0.71), CGPoint(x: 0.70, y: 0.98), CGPoint(x: 1.12, y: 0.84))
            ] {
                func point(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * size.width, y: p.y * size.height) }
                var orbit = Path()
                orbit.move(to: point(start))
                orbit.addCurve(to: point(end), control1: point(control1), control2: point(control2))
                context.stroke(orbit, with: .color(ConstellationPalette.line.opacity(0.13)), lineWidth: ConstellationPalette.lineWidth)
                // Small, widely spaced marks follow each orbit's tangent.
                for tick in stride(from: 2, through: 10, by: 2) {
                    let t = CGFloat(tick) / 12, s = 1 - t
                    let x = s*s*s*start.x + 3*s*s*t*control1.x + 3*s*t*t*control2.x + t*t*t*end.x
                    let y = s*s*s*start.y + 3*s*s*t*control1.y + 3*s*t*t*control2.y + t*t*t*end.y
                    let dx = (3*s*s*(control1.x-start.x) + 6*s*t*(control2.x-control1.x) + 3*t*t*(end.x-control2.x)) * size.width
                    let dy = (3*s*s*(control1.y-start.y) + 6*s*t*(control2.y-control1.y) + 3*t*t*(end.y-control2.y)) * size.height
                    let length = max(1, hypot(dx, dy)), radius: CGFloat = tick.isMultiple(of: 3) ? 3 : 1.8
                    let center = point(CGPoint(x: x, y: y))
                    var mark = Path()
                    mark.move(to: CGPoint(x: center.x - dy / length * radius, y: center.y + dx / length * radius))
                    mark.addLine(to: CGPoint(x: center.x + dy / length * radius, y: center.y - dx / length * radius))
                    context.stroke(mark, with: .color(ConstellationPalette.line.opacity(0.18)), lineWidth: 0.5)
                }
            }
            for group in groups {
                let color = ConstellationPalette.sectors[group.sector]
                let brightness = 0.78 + Double(ConstellationLayout.stableHash(group.id) % 20) / 100
                let points = group.stars.map { displayPosition($0.position, sector: group.sector) }.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
                let outline = group.stars.filter(\.isStructural).map { displayPosition($0.position, sector: group.sector) }.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
                if outline.count > 1 {
                    var path = Path(); path.move(to: outline[0]); for point in outline.dropFirst() { path.addLine(to: point) }
                    context.stroke(path, with: .color(color.opacity(0.48 * brightness)), lineWidth: ConstellationPalette.lineWidth)
                }
                for (star, point) in zip(group.stars, points) {
                    for id in star.evidenceIDs.dropFirst() {
                        let pos = satellitePosition(id: id, star: star, sector: group.sector)
                        let p = CGPoint(x: pos.x * size.width, y: pos.y * size.height)
                        let diameter: CGFloat = 1.35
                        let opacity = 0.22 + Double(ConstellationLayout.stableHash(id) % 20) / 100
                        context.fill(Path(ellipseIn: CGRect(x: p.x-diameter/2, y: p.y-diameter/2, width: diameter, height: diameter)), with: .color(color.opacity(opacity)))
                    }
                    let starSize: CGFloat = star.isMilestone ? 6 : (star.isStructural ? 3.8 : 1.7)
                    context.fill(Path(ellipseIn: CGRect(x: point.x-starSize/2, y: point.y-starSize/2, width: starSize, height: starSize)), with: .color(color.opacity(brightness * (star.isStructural || star.isMilestone ? 1 : 0.45))))
                    if star.isMilestone {
                        var rays = Path(); rays.move(to: CGPoint(x: point.x-5, y: point.y)); rays.addLine(to: CGPoint(x: point.x+5, y: point.y)); rays.move(to: CGPoint(x: point.x, y: point.y-5)); rays.addLine(to: CGPoint(x: point.x, y: point.y+5))
                        context.stroke(rays, with: .color(color.opacity(0.8)), lineWidth: 0.65)
                    }
                }
            }
        }
        .frame(width: size.width, height: size.height)
        .accessibilityHidden(true)
    }
}

/// Invisible interaction regions follow the open arrangement; they do not
/// draw borders, and Mimo remains the topmost control at the centre.
private struct ConstellationRegion: Shape {
    let index: Int
    func path(in rect: CGRect) -> Path {
        let regions = [CGRect(x: 0, y: 0, width: 1, height: 0.235),
                       CGRect(x: 0.5, y: 0.235, width: 0.5, height: 0.265),
                       CGRect(x: 0.5, y: 0.5, width: 0.5, height: 0.265),
                       CGRect(x: 0, y: 0.765, width: 1, height: 0.235),
                       CGRect(x: 0, y: 0.5, width: 0.5, height: 0.265),
                       CGRect(x: 0, y: 0.235, width: 0.5, height: 0.265)]
        let region = regions[index]
        return Path(CGRect(x: rect.minX + region.minX * rect.width, y: rect.minY + region.minY * rect.height,
                           width: region.width * rect.width, height: region.height * rect.height))
    }
}

private struct ConstellationMimoStar: View {
    let greeting: String
    let active: Bool
    let entering: Bool
    let action: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            ZStack {
                if active && !reduceMotion {
                    TimelineView(.animation(minimumInterval: 1.0 / 30)) { time in
                        let phase = time.date.timeIntervalSinceReferenceDate * .pi / 2.8
                        star.scaleEffect(1 + 0.06 * sin(phase))
                    }
                } else { star }
                Text(verbatim: greeting.replacingOccurrences(of: "\n", with: ""))
                    .id(greeting)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.85)
                    .foregroundStyle(ConstellationPalette.star)
                    .frame(width: 200)
                    .offset(y: -58)
                    .transition(reduceMotion ? .identity : .opacity)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: greeting)
            }
            .frame(width: 200, height: 150)
            .contentShape(MimoStarHitArea())
        }
        .buttonStyle(.plain).disabled(entering)
        .accessibilityLabel("Mimoと話す")
    }

    private var star: some View {
        ZStack {
            Circle().fill(RadialGradient(colors: [ConstellationPalette.star.opacity(0.38), .clear], center: .center, startRadius: 2, endRadius: 55)).frame(width: 111, height: 111)
            Ellipse().fill(LinearGradient(colors: [.clear, ConstellationPalette.star.opacity(0.75), .clear], startPoint: .top, endPoint: .bottom)).frame(width: 3, height: 70)
            Ellipse().fill(LinearGradient(colors: [.clear, ConstellationPalette.star.opacity(0.6), .clear], startPoint: .leading, endPoint: .trailing)).frame(width: 55, height: 2)
            Circle().fill(RadialGradient(colors: [.white, ConstellationPalette.star.opacity(0.85), .clear], center: .center, startRadius: 0, endRadius: 11)).frame(width: 22, height: 22)
        }.scaleEffect(entering && !reduceMotion ? 1.18 : 1)
    }
}

private struct MimoStarHitArea: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addRect(CGRect(x: rect.midX - 57, y: rect.midY - 56, width: 114, height: 112))
        path.addRect(CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: 38))
        return path
    }
}
