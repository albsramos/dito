#if os(iOS)
import SwiftUI

/// Where the phone's buttons are while Talk turns into Done and Cancel and Pause drip out of it.
/// `progress` goes from 0, only Talk, to 1, all three.
struct ButtonFlow {
    struct Drop {
        let center: CGPoint
        let size: CGSize
        /// Blue while it's still part of the button, then grey.
        let greyness: Double
        let iconOpacity: Double
    }

    static let height = 56.0
    static let gap = 10.0

    let cancel: Drop
    let pause: Drop
    let main: CGRect
    let talkOpacity: Double
    let doneOpacity: Double

    init(progress: Double, width: Double) {
        let (talkWidth, height) = (168.0, Self.height)
        let doneWidth = width - (height + Self.gap) * 2
        let slide = Self.spring(progress / 0.7)
        let mainWidth = talkWidth + (doneWidth - talkWidth) * slide
        let center = width / 2 + (width - doneWidth / 2 - width / 2) * slide
        main = CGRect(x: center - mainWidth / 2, y: 0, width: mainWidth, height: height)

        // Both start just inside the left end of Talk.
        let source = (width - talkWidth) / 2 + 50
        func drop(from start: Double, to end: Double, target: Double, lift: Double) -> Drop {
            func position(_ time: Double) -> Double { Self.spring((time - start) / (end - start)) }
            let here = position(progress)
            // The faster it goes, the longer and thinner it gets.
            let speed = abs(position(progress + 0.02) - position(progress - 0.02))
            let radius = 15 + (height / 2 - 15) * Self.smooth(here)
            return Drop(
                center: CGPoint(x: source + (target - source) * here, y: height / 2 + lift * sin(.pi * min(1, max(0, here)))),
                size: CGSize(width: (radius + speed * 70) * 2, height: (radius - speed * 26) * 2),
                greyness: Self.smooth((here - 0.45) / 0.5), iconOpacity: Self.smooth((here - 0.7) / 0.3))
        }
        cancel = drop(from: 0.04, to: 0.84, target: height / 2, lift: -5)
        pause = drop(from: 0.16, to: 1, target: height * 1.5 + Self.gap, lift: 6)
        talkOpacity = 1 - Self.smooth(progress / 0.2)
        doneOpacity = Self.smooth((progress - 0.2) / 0.2)
    }

    private static func smooth(_ value: Double) -> Double {
        let x = min(1, max(0, value))
        return x * x * (3 - 2 * x)
    }

    /// Starts gently, goes a little too far and comes back.
    private static func spring(_ value: Double) -> Double {
        let x = pow(min(1, max(0, value)), 1.6) - 1
        return 1 + 2.2 * x * x * x + 1.2 * x * x
    }
}

/// The buttons' background, as one liquid: blurring the shapes together and keeping only what's
/// dense enough draws the neck between two of them, like in a lava lamp.
struct ButtonLiquid: View {
    let flow: ButtonFlow
    let progress: Double

    /// Room for drops that move up or down.
    private static let margin = 32.0

    var body: some View {
        ZStack {
            shape(flow.main, color: Theme.accent)
            if progress > 0 {
                drop(flow.cancel)
                drop(flow.pause)
            }
        }
        // Sharp edges once everything is in place.
        .opacity(isMoving ? 0 : 1)
        .overlay { if isMoving { liquid } }
        .accessibilityHidden(true)
    }

    private var isMoving: Bool { progress > 0 && progress < 1 }

    private var liquid: some View {
        colors
            .mask {
                Canvas { context, _ in
                    context.addFilter(.alphaThreshold(min: 0.5))
                    context.addFilter(.blur(radius: 5 + 5 * sin(.pi * progress)))
                    context.drawLayer { layer in
                        layer.translateBy(x: Self.margin, y: Self.margin)
                        layer.fill(Capsule().path(in: flow.main), with: .color(.black))
                        for drop in [flow.cancel, flow.pause] { layer.fill(Ellipse().path(in: rect(drop)), with: .color(.black)) }
                    }
                }
            }
            .padding(-Self.margin)
    }

    /// One wash of colour behind the liquid, so a drop turns grey through its neck.
    private var colors: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let stops: [(Double, Double)] = [
                (flow.cancel.center.x, flow.cancel.greyness), (flow.pause.center.x, flow.pause.greyness),
                (flow.main.minX - 8, flow.pause.greyness), (flow.main.minX + 6, 0),
            ]
            LinearGradient(
                stops: stops.sorted { $0.0 < $1.0 }.map { x, greyness in
                    .init(color: mix(greyness), location: min(1, max(0, (x + Self.margin) / width)))
                },
                startPoint: .leading, endPoint: .trailing)
        }
    }

    private func drop(_ drop: ButtonFlow.Drop) -> some View { shape(rect(drop), color: mix(drop.greyness)) }

    private func shape(_ rect: CGRect, color: Color) -> some View {
        Capsule().path(in: rect).fill(color)
    }

    private func mix(_ greyness: Double) -> Color { Theme.accent.mix(with: Theme.Notch.selected, by: greyness) }

    private func rect(_ drop: ButtonFlow.Drop) -> CGRect {
        CGRect(
            x: drop.center.x - drop.size.width / 2, y: drop.center.y - drop.size.height / 2,
            width: drop.size.width, height: drop.size.height)
    }
}
#endif
