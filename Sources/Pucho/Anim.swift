import SwiftUI

// MARK: - Shared animation helpers

final class PopState: ObservableObject {
    @Published var shown: Bool = false
}

final class HoverState: ObservableObject {
    @Published var on: Bool = false
}

final class RobotSparkState: ObservableObject {
    @Published var start: Date? = nil
}

struct SpringButtonStyle: ButtonStyle {
    var scale: CGFloat = 0.93
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(.spring(response: 0.28, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct PopIn<Content: View>: View {
    var delay: Double = 0
    @ViewBuilder var content: () -> Content
    @StateObject private var pop = PopState()

    var body: some View {
        content()
            .opacity(pop.shown ? 1 : 0)
            .offset(y: pop.shown ? 0 : 14)
            .scaleEffect(pop.shown ? 1 : 0.94)
            .onAppear {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.72).delay(delay)) {
                    pop.shown = true
                }
            }
    }
}

// MARK: - Made by line

struct MadeByLine: View {
    var fontSize: CGFloat = 10.5

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let beat = 1 + 0.22 * max(0, sin(t * 2.6))
            HStack(spacing: 4) {
                Text("Made by Nirmalya with")
                    .font(.pucho(fontSize, .medium))
                    .foregroundStyle(Color.Muted.opacity(0.9))
                Image(systemName: "heart.fill")
                    .font(.system(size: fontSize - 1))
                    .foregroundStyle(Color(hex: "C9584A"))
                    .scaleEffect(beat)
            }
        }
    }
}

// MARK: - Robot mascot

struct HappyEye: View {
    var body: some View {
        GeometryReader { geo in
            Path { p in
                let w = geo.size.width
                let h = geo.size.height
                p.move(to: CGPoint(x: 0, y: h))
                p.addQuadCurve(
                    to: CGPoint(x: w, y: h),
                    control: CGPoint(x: w / 2, y: -h * 0.9)
                )
            }
            .stroke(Color.white, style: StrokeStyle(lineWidth: max(1.8, geo.size.width * 0.24), lineCap: .round))
        }
    }
}

struct RobotView: View {
    var size: CGFloat = 100
    @StateObject private var spark = RobotSparkState()

    var body: some View {
        TimelineView(.animation) { context in
            let now = context.date
            let t = now.timeIntervalSinceReferenceDate
            let burstElapsed = spark.start.map { now.timeIntervalSince($0) } ?? 99
            let burst = max(0, min(1, burstElapsed / 0.75))
            let winking = burstElapsed < 1.0

            let bob = sin(t * 1.9) * size * 0.035
            let tilt = sin(t * 0.9) * 2.5
            let cycle = t.truncatingRemainder(dividingBy: 3.4)
            let blink = cycle > 3.15 ? 0.18 : 1.0
            let eyeW = size * 0.115
            let eyeH = size * 0.095
            let squish = 1 + sin(burst * .pi) * 0.06

            ZStack {
                // antenna
                VStack(spacing: 0) {
                    Circle()
                        .fill(Color.Ink)
                        .frame(width: size * 0.13, height: size * 0.13)
                    Rectangle()
                        .fill(Color.Ink)
                        .frame(width: max(2, size * 0.035), height: size * 0.12)
                }
                .offset(y: -size * 0.52)

                // ears
                HStack(spacing: size * 0.84) {
                    Capsule()
                        .fill(Color.Ink)
                        .frame(width: size * 0.085, height: size * 0.2)
                    Capsule()
                        .fill(Color.Ink)
                        .frame(width: size * 0.085, height: size * 0.2)
                }
                .offset(y: -size * 0.02)

                // head
                RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                    .fill(Color(hex: "FFFDF9"))
                    .frame(width: size * 0.86, height: size * 0.72)
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.3, style: .continuous)
                            .stroke(Color.Ink, lineWidth: max(2, size * 0.032))
                    )
                    .shadow(color: .black.opacity(0.14), radius: size * 0.07, y: size * 0.04)

                // face screen
                RoundedRectangle(cornerRadius: size * 0.2, style: .continuous)
                    .fill(Color(hex: "1C1A16"))
                    .frame(width: size * 0.62, height: size * 0.4)
                    .overlay(
                        VStack(spacing: size * 0.035) {
                            HStack(spacing: size * 0.17) {
                                HappyEye()
                                    .frame(width: eyeW, height: eyeH * blink)
                                if winking {
                                    Capsule()
                                        .fill(Color.white)
                                        .frame(width: eyeW * 0.7, height: eyeH * 0.35)
                                } else {
                                    HappyEye()
                                        .frame(width: eyeW, height: eyeH * blink)
                                }
                            }
                            Capsule()
                                .fill(Color.white)
                                .frame(width: size * 0.12, height: size * 0.028)
                        }
                    )

                // sparkle burst on tap
                if burstElapsed < 1.0 {
                    ForEach(0..<6, id: \.self) { i in
                        let angle = Double(i) / 6 * .pi * 2 - .pi / 2
                        let radius = size * (0.45 + burst * 0.6)
                        Image(systemName: i % 2 == 0 ? "sparkle" : "heart.fill")
                            .font(.system(size: size * (i % 2 == 0 ? 0.18 : 0.11), weight: .semibold))
                            .foregroundStyle(Color.Ink.opacity(i % 2 == 0 ? 0.75 : 0.55))
                            .scaleEffect(0.4 + sin(burst * .pi) * 0.9)
                            .opacity(Double(1 - burst))
                            .offset(x: cos(angle) * radius, y: sin(angle) * radius - size * 0.08)
                    }
                }
            }
            .frame(width: size, height: size * 1.2)
            .rotationEffect(.degrees(tilt))
            .offset(y: bob)
            .scaleEffect(x: squish, y: squish)
        }
        .frame(width: size, height: size * 1.2)
        .contentShape(Rectangle())
        .onTapGesture {
            spark.start = Date()
        }
        .help("Tap me")
    }
}

// MARK: - Animated background

struct WaveShape: Shape {
    var phase: Double
    var amplitude: CGFloat = 18
    var yOffset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let step: CGFloat = 6
        path.move(to: CGPoint(x: 0, y: rect.height))
        var x: CGFloat = 0
        while x <= rect.width + step {
            let rel = x / max(1, rect.width)
            let y = rect.height * 0.45 + yOffset + sin(rel * .pi * 2 + phase) * amplitude
            path.addLine(to: CGPoint(x: x, y: y))
            x += step
        }
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.closeSubpath()
        return path
    }
}

struct AnimatedBackground: View {
    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let starCycle = t.truncatingRemainder(dividingBy: 7.5)
            let starP = starCycle < 1.4 ? starCycle / 1.4 : 2

            ZStack {
                Color.Background

                // soft moving glow
                Circle()
                    .fill(Color.white.opacity(0.65))
                    .frame(width: 560, height: 560)
                    .blur(radius: 90)
                    .offset(x: sin(t * 0.35) * 50, y: -190 + cos(t * 0.45) * 24)

                Circle()
                    .fill(Color(hex: "E8E0D2").opacity(0.7))
                    .frame(width: 420, height: 420)
                    .blur(radius: 80)
                    .offset(x: 260 + cos(t * 0.3) * 30, y: 260)

                // moving waves
                WaveShape(phase: t * 0.6, amplitude: 20, yOffset: 30)
                    .fill(Color(hex: "EAE3D7"))
                    .frame(height: 180)
                    .frame(maxHeight: .infinity, alignment: .bottom)

                WaveShape(phase: -t * 0.45 + 1.5, amplitude: 16, yOffset: 55)
                    .fill(Color(hex: "E3DBCC"))
                    .frame(height: 160)
                    .frame(maxHeight: .infinity, alignment: .bottom)

                // twinkling sparkles
                GeometryReader { geo in
                    sparkle(time: t, seed: 0.0, size: 18)
                        .position(x: geo.size.width * 0.12, y: geo.size.height * 0.16)
                    sparkle(time: t, seed: 1.7, size: 13)
                        .position(x: geo.size.width * 0.86, y: geo.size.height * 0.2)
                    sparkle(time: t, seed: 3.1, size: 11)
                        .position(x: geo.size.width * 0.9, y: geo.size.height * 0.62)
                    sparkle(time: t, seed: 4.4, size: 15)
                        .position(x: geo.size.width * 0.08, y: geo.size.height * 0.68)
                    sparkle(time: t, seed: 5.6, size: 10)
                        .position(x: geo.size.width * 0.5, y: geo.size.height * 0.1)

                    // occasional shooting star
                    if starP <= 1 {
                        let sx = geo.size.width * (0.08 + 0.75 * starP)
                        let sy = geo.size.height * (0.04 + 0.32 * starP)
                        ZStack {
                            Capsule()
                                .fill(Color.Ink.opacity(0.12))
                                .frame(width: 46, height: 1.5)
                                .rotationEffect(.degrees(24))
                                .offset(x: -22)
                            Image(systemName: "sparkle")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.Ink.opacity(0.35))
                        }
                        .opacity(sin(starP * .pi))
                        .position(x: sx, y: sy)
                    }
                }
            }
            .ignoresSafeArea()
        }
        .allowsHitTesting(false)
    }

    private func sparkle(time: Double, seed: Double, size: CGFloat) -> some View {
        let pulse = 0.55 + 0.45 * sin(time * 1.6 + seed)
        return Image(systemName: "sparkle")
            .font(.system(size: size, weight: .medium))
            .foregroundStyle(Color.Ink.opacity(0.16 + 0.3 * pulse))
            .scaleEffect(0.7 + 0.45 * pulse)
            .rotationEffect(.degrees(sin(time * 0.8 + seed) * 18))
    }
}

// MARK: - Typing dots

struct TypingDots: View {
    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(spacing: 5) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(Color.Ink.opacity(0.55))
                        .frame(width: 7, height: 7)
                        .offset(y: sin(t * 5 + Double(i) * 0.8) * 3.5)
                }
            }
        }
        .frame(height: 14)
    }
}

// MARK: - Suggestion chip

struct SuggestionChip: View {
    let icon: String
    let text: String
    let delay: Double
    var action: () -> Void
    @StateObject private var pop = PopState()
    @StateObject private var hover = HoverState()

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .medium))
                Text(text)
                    .font(.pucho(12.5, .medium))
            }
            .foregroundStyle(Color.Ink)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(Color.Surface)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(Color.Hairline, lineWidth: 1))
            .shadow(color: .black.opacity(hover.on ? 0.12 : 0.05), radius: hover.on ? 8 : 4, y: hover.on ? 4 : 2)
        }
        .buttonStyle(SpringButtonStyle())
        .opacity(pop.shown ? 1 : 0)
        .offset(y: pop.shown ? 0 : 14)
        .scaleEffect(pop.shown ? 1 : 0.9)
        .scaleEffect(hover.on ? 1.06 : 1)
        .onHover { inside in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                hover.on = inside
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.68).delay(delay)) {
                pop.shown = true
            }
        }
    }
}
