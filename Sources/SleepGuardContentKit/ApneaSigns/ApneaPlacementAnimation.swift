import SwiftUI
import SleepGuardDesignKit
import SleepStrings

/// A sleeper and a phone on the nightstand, from the side. Breaths spread as
/// rings and reach the phone within 1 m; the phone slides away, the rings
/// fade before reaching it, and it slides back. An 8 s loop; two stills with
/// Reduce Motion.
struct ApneaPlacementAnimation: View {
  /// Fixes the frame (seconds into the loop), for render tests.
  var time: Double?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    Group {
      if let time {
        ApneaPlacementFrame(time: time)
      } else if reduceMotion {
        HStack(alignment: .top, spacing: 12) {
          ApneaPlacementFrame(time: 1.8)
          ApneaPlacementFrame(time: 6.2)
        }
      } else {
        TimelineView(.animation) { context in
          ApneaPlacementFrame(time: context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 8))
        }
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Strings.a11yApneaSignsPlacement)
  }
}

/// One moment of the loop, with its caption.
struct ApneaPlacementFrame: View {
  let time: Double
  @Environment(\.theme) private var theme

  var body: some View {
    let phone = ApneaPlacementScene.phonePosition(at: time)
    VStack(alignment: .leading, spacing: 8) {
      Canvas { context, size in
        ApneaPlacementScene(time: time, phone: phone, size: size, palette: theme.palette).draw(in: &context)
      }
      .frame(height: 120)
      .clipped()
      Text(phone < 0.5 ? Strings.apneaSignsPlacementClose : Strings.apneaSignsPlacementFar)
        .font(theme.typography.font(size: 12, weight: .medium))
        .foregroundStyle(phone < 0.5 ? theme.palette.textPrimary : theme.palette.textTertiary)
        .fixedSize(horizontal: false, vertical: true)
    }
  }
}

/// The drawing. Positions are shares of the width so it fits any card.
struct ApneaPlacementScene {
  let time: Double
  /// 0 close, 1 too far.
  let phone: Double
  let size: CGSize
  let palette: Palette

  /// Close for 3 s, away over 2 s, far for 2 s, back over 1 s.
  static func phonePosition(at time: Double) -> Double {
    func ease(_ value: Double) -> Double { value * value * (3 - 2 * value) }
    switch time {
    case ..<3: return 0
    case ..<5: return ease((time - 3) / 2)
    case ..<7: return 1
    default: return 1 - ease(min(1, time - 7))
    }
  }

  func draw(in context: inout GraphicsContext) {
    let width = size.width
    let surface = size.height - 30
    let head = CGPoint(x: width * 0.12, y: surface - 24)
    let phoneX = width * (0.62 + 0.3 * phone)
    let phonePoint = CGPoint(x: phoneX, y: surface - 4)
    let reachRadius = width * 0.56

    // Bed, pillow, sleeper, nightstand.
    context.fill(Path(roundedRect: CGRect(x: width * 0.03, y: surface - 8, width: width * 0.47, height: 18), cornerRadius: 5),
                 with: .color(palette.bgElevated))
    context.fill(Path(roundedRect: CGRect(x: width * 0.04, y: surface - 18, width: width * 0.12, height: 12), cornerRadius: 6),
                 with: .color(palette.textTertiary.opacity(0.5)))
    context.fill(Path(roundedRect: CGRect(x: width * 0.15, y: surface - 22, width: width * 0.34, height: 16), cornerRadius: 8),
                 with: .color(palette.accent.opacity(0.35)))
    context.fill(Path(ellipseIn: CGRect(x: head.x - 11, y: head.y - 11, width: 22, height: 22)),
                 with: .color(palette.textSecondary))
    context.fill(Path(roundedRect: CGRect(x: width * 0.55, y: surface, width: width * 0.43, height: 30), cornerRadius: 4),
                 with: .color(palette.bgElevated))

    // The 1 m arc and its label.
    let arcRadius = width * 0.52
    var arc = Path()
    arc.addArc(center: head, radius: arcRadius, startAngle: .degrees(-16), endAngle: .degrees(10), clockwise: false)
    context.stroke(arc, with: .color(palette.textTertiary), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
    let label = context.resolve(Text(Strings.apneaSignsPlacementDistance).font(.system(size: 11, weight: .semibold))
      .foregroundStyle(palette.textTertiary))
    context.draw(label, at: CGPoint(x: head.x + arcRadius * cos(-0.28), y: head.y + arcRadius * sin(-0.28) - 10))

    // Breaths: two rings a breath, every 4 s, that fade out at reach.
    var reached = false
    for offset in [0.0, 0.5] {
      let progress = (time + 8 - offset).truncatingRemainder(dividingBy: 4) / 2
      guard progress < 1 else { continue }
      let radius = 14 + (reachRadius - 14) * progress
      var ring = Path()
      ring.addArc(center: head, radius: radius, startAngle: .degrees(-16), endAngle: .degrees(10), clockwise: false)
      context.stroke(ring, with: .color(palette.accent.opacity(0.85 * (1 - progress))), lineWidth: 2)
      let distance = hypot(phonePoint.x - head.x, phonePoint.y - head.y)
      if abs(radius - distance) < 18, radius < reachRadius * 0.98 { reached = true }
    }

    // The phone and its microphone dot, bright when a breath reaches it.
    context.fill(Path(roundedRect: CGRect(x: phoneX - 15, y: surface - 7, width: 30, height: 7), cornerRadius: 2),
                 with: .color(palette.textPrimary))
    let dot = CGRect(x: phoneX - 22, y: surface - 7, width: 6, height: 6)
    context.fill(Path(ellipseIn: dot), with: .color(reached ? palette.accent : palette.textTertiary.opacity(0.4)))
    if reached {
      context.stroke(Path(ellipseIn: dot.insetBy(dx: -4, dy: -4)), with: .color(palette.accent.opacity(0.5)), lineWidth: 1.5)
    }
  }
}
