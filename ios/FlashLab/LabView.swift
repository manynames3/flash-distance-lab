import SwiftUI

struct LabView: View {
    @Environment(LabModel.self) private var model

    var body: some View {
        @Bindable var model = model
        VStack(spacing: 0) {
            HStack {
                Text("Flash Lab").font(Theme.title(28)).foregroundStyle(Theme.ink)
                Spacer()
                Picker("Units", selection: $model.metric) {
                    Text("ft").tag(false)
                    Text("m").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 110)
            }
            .padding(.horizontal)
            .padding(.top, 4)

            PhotoStage()
                .padding(.horizontal)
                .padding(.top, 8)
            Text("ISO 100   1/200 s   85 mm   meter says \(model.reading.isUnder || model.reading.isOver ? "off the meter" : model.reading.fNumber + (model.reading.tenth > 0 ? " +0.\(model.reading.tenth)" : ""))")
                .font(Theme.mono(11, relativeTo: .caption2))
                .foregroundStyle(Theme.mute)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)
                .padding(.vertical, 6)
                .accessibilityHidden(true)

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    MeterCard()
                    ModifierSection()
                    ControlSection(title: "Light to subject", value: model.dist(model.distance)) {
                        Slider(value: $model.distance, in: 2...16, step: 0.25)
                            .accessibilityLabel("Light to subject")
                            .accessibilityValue(model.dist(model.distance))
                        presetRow([2, 2.8, 4, 5.6, 8, 11, 16] as [Double], columns: 7) { d in
                            Chip(title: model.metric ? String(format: "%.1f", d * 0.3048) : String(format: "%g", d), selected: model.distance == d) { model.distance = d }
                        }
                    }
                    ControlSection(title: "Flash power", value: Physics.powerLabel(model.power)) {
                        Slider(value: Binding(get: { model.power }, set: { model.power = Physics.thirds($0) }), in: -7...0, step: 1.0 / 3)
                            .accessibilityLabel("Flash power")
                            .accessibilityValue(Physics.powerLabel(model.power))
                        presetRow([-7, -6, -5, -4, -3, -2, -1, 0] as [Double], columns: 4) { p in
                            Chip(title: Physics.powerNames[Int(p)]!, selected: Physics.thirds(model.power) == p) { model.power = p }
                        }
                        Text("Steps in thirds, the way most strobes count: 1/16 +0.3, +0.7, then 1/8.")
                            .font(.footnote).foregroundStyle(Theme.mute)
                    }
                    ControlSection(title: "Subject to wall", value: model.dist(model.wall)) {
                        Slider(value: $model.wall, in: 1...12, step: 0.5)
                            .accessibilityLabel("Subject to wall")
                            .accessibilityValue(model.dist(model.wall))
                    }
                    MatchCard()
                    VStack(alignment: .leading, spacing: 6) {
                        PlanView().frame(height: 150)
                        Text("Seen from above. The wall is the grey seamless behind her.")
                            .font(.footnote).foregroundStyle(Theme.mute)
                    }
                }
                .padding()
            }
        }
        .background(Theme.paper)
        .tint(Theme.red)
        .sensoryFeedback(.selection, trigger: Physics.thirds(model.power))
        .sensoryFeedback(.selection, trigger: model.modifier)
        .sensoryFeedback(.success, trigger: model.done.count) { old, new in new > old }
    }

    private func presetRow<V: Hashable, C: View>(_ values: [V], columns: Int, @ViewBuilder chip: @escaping (V) -> C) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: columns), spacing: 6) {
            ForEach(values, id: \.self) { chip($0) }
        }
    }
}

private struct ControlSection<Content: View>: View {
    let title: String
    let value: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(Theme.label)
                Spacer()
                Text(value).font(Theme.mono(15, bold: true))
            }
            .foregroundStyle(Theme.ink)
            content
        }
    }
}

// MARK: - Photo

private struct PhotoStage: View {
    @Environment(LabModel.self) private var model

    var body: some View {
        let s = model.subjectStops
        let rendered = ExposureRenderer.shared.render(subjectGain: Float(pow(2, s)),
                                                      wallGain: Float(pow(2, s + model.wallStops - LabModel.photoWallOffset)))
        let clipping = rendered.map { $0.1 > 0.004 } ?? false
        ZStack(alignment: .topLeading) {
            if let rendered {
                Image(decorative: rendered.0, scale: 1).resizable().interpolation(.high)
            } else {
                Color.black
            }
            RigCanvas(distance: model.distance, power: Physics.thirds(model.power), modifier: model.modifier)
            HStack(spacing: 6) {
                tag(model.dist(model.distance))
                tag(Physics.powerLabel(model.power) + (model.modifier > 0 ? " · " + model.modifierName(model.modifier) : ""))
                if clipping { tag("Clipping", warn: true) }
            }
            .padding(8)
        }
        .aspectRatio(1200.0 / 675.0, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .shadow(color: .black.opacity(0.25), radius: 12, y: 8)
        .sensoryFeedback(.warning, trigger: clipping) { old, new in !old && new }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Studio photo")
        .accessibilityValue("Light \(model.dist(model.distance)) away at \(Physics.powerLabel(model.power)). \(clipping ? "Highlights on her are clipping." : "")")
    }

    private func tag(_ text: String, warn: Bool = false) -> some View {
        Text(text)
            .font(Theme.mono(11, relativeTo: .caption2))
            .foregroundStyle(.white)
            .padding(.horizontal, 6).padding(.vertical, 3)
            .background(warn ? Theme.red : .black.opacity(0.62), in: RoundedRectangle(cornerRadius: 3))
    }
}

/// The strobe on its stand, drawn to the modifier's real size, plus its beam.
private struct RigCanvas: View {
    let distance: Double
    let power: Double
    let modifier: Int

    var body: some View {
        Canvas { ctx, size in
            let W = size.width, H = size.height
            let sx = 0.81, perFoot = 0.0405
            let headX = (sx - 0.04 - distance * perFoot) * W
            let mod = Physics.modifiers[modifier]
            let unit = H * 0.82 / 256
            let topY = H * 0.05
            let faceUnits: Double = modifier == 0 ? 63 : 48 + mod.size * 12 + 1
            let left = headX - faceUnits * unit
            func p(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: left + x * unit, y: topY + (y + 56) * unit) }

            // Beam
            let center = H * 0.306
            let half = modifier > 0 ? mod.size * 14 / 256 * 0.82 * H : 0.04 * H
            let endHalf = max(0.15 * H, half + 0.07 * H)
            let endX = (sx - 0.01) * W
            var beam = Path()
            beam.move(to: CGPoint(x: headX, y: center - half))
            beam.addLine(to: CGPoint(x: endX, y: center - endHalf))
            beam.addLine(to: CGPoint(x: endX, y: center + endHalf))
            beam.addLine(to: CGPoint(x: headX, y: center + half))
            beam.closeSubpath()
            let strength = min(0.85, max(0.15, 0.55 + (power + 4) * 0.1 - mod.loss * 0.12))
            var glow = ctx
            glow.blendMode = .screen
            glow.fill(beam, with: .linearGradient(Gradient(colors: [Color(red: 1, green: 0.98, blue: 0.92).opacity(strength), .clear]),
                                                  startPoint: CGPoint(x: headX, y: center), endPoint: CGPoint(x: endX, y: center)))

            // Stand
            var stand = ctx
            stand.addFilter(.shadow(color: .black.opacity(0.5), radius: 4 * unit, y: 4 * unit))
            let dark = Color(hex: 0x0D0D0D)
            var legs = Path()
            legs.move(to: p(33, 30)); legs.addLine(to: p(33, 180))
            stand.stroke(legs, with: .color(dark), lineWidth: 3.2 * unit)
            var feet = Path()
            for foot in [p(7, 198), p(59, 198), p(33, 198)] { feet.move(to: p(33, 176)); feet.addLine(to: foot) }
            stand.stroke(feet, with: .color(dark), style: StrokeStyle(lineWidth: 3 * unit, lineCap: .round))
            for y in [70.0, 120] {
                stand.fill(Path(roundedRect: CGRect(origin: p(29.5, y), size: CGSize(width: 7 * unit, height: 7 * unit)), cornerRadius: 1.5 * unit), with: .color(Color(hex: 0x1A1A1A)))
            }
            stand.fill(Path(roundedRect: CGRect(origin: p(14, 13), size: CGSize(width: 34 * unit, height: 22 * unit)), cornerRadius: 3 * unit), with: .color(Color(hex: 0x161616)))

            // Reflector or softbox
            var head = Path()
            var face = Path()
            if modifier == 0 {
                head.move(to: p(48, 18)); head.addLine(to: p(64, 10)); head.addLine(to: p(64, 38)); head.addLine(to: p(48, 30))
                face.move(to: p(63, 11)); face.addLine(to: p(63, 37))
            } else {
                let h = mod.size * 28, f = 48 + mod.size * 12
                head.move(to: p(48, 18)); head.addLine(to: p(f, 24 - h / 2)); head.addLine(to: p(f, 24 + h / 2)); head.addLine(to: p(48, 30))
                face.move(to: p(f, 24 - h / 2)); face.addLine(to: p(f, 24 + h / 2))
            }
            head.closeSubpath()
            stand.fill(head, with: .color(Color(hex: modifier == 0 ? 0x2A2A2A : 0x202020)))
            stand.stroke(face, with: .color(Color(hex: 0xF4F1EA)), lineWidth: (modifier == 0 ? 3 : 4) * unit)
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Meter

private struct MeterCard: View {
    @Environment(LabModel.self) private var model

    var body: some View {
        let r = model.reading
        let s = model.subjectStops, b = model.wallStops
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Flash meter").font(.footnote)
                Spacer()
                Text("Ref \(model.dist(model.reference.d)) · \(Physics.powerLabel(model.reference.p)) · \(model.modifierName(model.reference.m).lowercased())")
                    .font(Theme.mono(11, relativeTo: .caption2))
            }
            .foregroundStyle(Theme.bodyMute)

            VStack(alignment: .leading, spacing: 6) {
                Text("Aperture for this light").font(Theme.mono(12, relativeTo: .caption)).opacity(0.75)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(r.fNumber).font(Theme.mono(54, bold: true, relativeTo: .largeTitle))
                        .contentTransition(.numericText())
                    if r.tenth > 0 && !r.isUnder && !r.isOver {
                        Text(".\(r.tenth)").font(Theme.mono(22, bold: true, relativeTo: .title2))
                    }
                }
                .lineLimit(1).minimumScaleFactor(0.6)
                Rectangle().fill(Theme.lcdInk.opacity(0.25)).frame(height: 1)
                Grid(alignment: .leading, verticalSpacing: 3) {
                    row("Subject vs reference", Physics.ev(s))
                    row("Light on subject", Physics.multiplier(pow(2, s)))
                    row("Wall vs subject", Physics.ev(b))
                }
                .font(Theme.mono(13, relativeTo: .footnote))
            }
            .padding(12)
            .foregroundStyle(Theme.lcdInk)
            .background(Theme.lcd, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(.black.opacity(0.35), lineWidth: 2).blur(radius: 2).clipShape(RoundedRectangle(cornerRadius: 6)))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Meter")
            .accessibilityValue("\(r.spoken). Subject \(Physics.ev(s)) against the reference. Wall \(Physics.ev(b)) against her.")

            MeterScale(subject: s, wall: s + b).frame(height: 44).accessibilityHidden(true)

            HStack(spacing: 8) {
                Button { model.hold() } label: {
                    Text("Hold as reference").fontWeight(.semibold).frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(.white).background(Theme.red, in: Capsule())
                }
                Button { model.reset() } label: {
                    Text("Reset").frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(Theme.bodyText)
                        .background(Color(hex: 0x2A2B2B), in: Capsule())
                        .overlay(Capsule().stroke(Color(hex: 0x4A4A47)))
                }
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(Theme.body, in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.3), radius: 16, y: 10)
        .animation(.snappy, value: r)
    }

    private func row(_ label: String, _ value: String) -> some View {
        GridRow {
            Text(label)
            Text(value).fontWeight(.semibold).gridColumnAlignment(.trailing).frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

private struct MeterScale: View {
    let subject: Double
    let wall: Double

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let pos = { (v: Double) in min(max(0.5 + v * 0.125, 0), 1) * w }
            ZStack(alignment: .topLeading) {
                Path { path in
                    for i in 0...8 {
                        let x = Double(i) / 8 * w
                        path.move(to: CGPoint(x: x, y: 16)); path.addLine(to: CGPoint(x: x, y: 24))
                    }
                    path.move(to: CGPoint(x: 0, y: 24)); path.addLine(to: CGPoint(x: w, y: 24))
                }
                .stroke(Color(hex: 0x77766F), lineWidth: 1)
                ForEach(-4...4, id: \.self) { n in
                    Text(n == 0 ? "0" : (n > 0 ? "+\(n)" : "−\(-n)"))
                        .font(Theme.mono(11, relativeTo: .caption2))
                        .foregroundStyle(Theme.bodyMute)
                        .position(x: Double(n + 4) / 8 * w, y: 36)
                }
                marker("wall", color: Theme.lcd, x: pos(wall), showLabel: abs(pos(wall) - pos(subject)) > 0.09 * w)
                marker("her", color: Color(hex: 0xFF8A80), fill: Theme.red, x: pos(subject), showLabel: true)
            }
            .animation(.snappy, value: subject)
            .animation(.snappy, value: wall)
        }
    }

    private func marker(_ label: String, color: Color, fill: Color? = nil, x: Double, showLabel: Bool) -> some View {
        VStack(spacing: 1) {
            Text(label).font(.caption2).foregroundStyle(color).opacity(showLabel ? 1 : 0)
            Path { p in p.move(to: .zero); p.addLine(to: CGPoint(x: 14, y: 0)); p.addLine(to: CGPoint(x: 7, y: 11)); p.closeSubpath() }
                .fill(fill ?? color).frame(width: 14, height: 11)
        }
        .frame(width: 60)
        .position(x: x, y: 6)
    }
}

// MARK: - Modifier and softness

private struct ModifierSection: View {
    @Environment(LabModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Light modifier").font(Theme.label).foregroundStyle(Theme.ink)
            HStack(alignment: .top, spacing: 12) {
                VStack(spacing: 6) {
                    ForEach(0..<Physics.modifiers.count, id: \.self) { i in
                        Chip(title: model.modifierName(i), selected: model.modifier == i, mono: false) { model.modifier = i }
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    SphereView(angle: model.angle).frame(height: 96)
                    Text("Shadow edge: ").font(.footnote).foregroundStyle(Theme.mute)
                        + Text(model.softness).font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink)
                    Text("light spans \(Int(model.angle.rounded()))° from her seat")
                        .font(Theme.mono(11, relativeTo: .caption2)).foregroundStyle(Theme.mute)
                }
                .frame(width: 140)
                .accessibilityElement(children: .combine)
            }
            Text(Physics.modifiers[model.modifier].note).font(.footnote).foregroundStyle(Theme.mute)
        }
    }
}

/// A grey test ball lit from the left. A bigger light (as seen from the ball) gives a wider, softer terminator and a blurrier cast shadow.
struct SphereView: View {
    let angle: Double

    var body: some View {
        Canvas { ctx, size in
            let r = min(36, size.height * 0.36)
            let c = CGPoint(x: size.width * 0.38, y: size.height * 0.46)
            let floorY = c.y + r * 0.95
            var floor = Path()
            floor.move(to: CGPoint(x: 0, y: floorY)); floor.addLine(to: CGPoint(x: size.width, y: floorY))
            ctx.stroke(floor, with: .color(Theme.ink.opacity(0.25)), lineWidth: 1)
            ctx.drawLayer { layer in
                layer.addFilter(.blur(radius: 1 + angle * 0.22))
                layer.fill(Path(ellipseIn: CGRect(x: c.x + r * 1.25 - r * 1.15, y: floorY - r * 0.24, width: r * 2.3, height: r * 0.48)),
                           with: .color(.black.opacity(0.55)))
            }
            if let ball = SphereView.ball(angle: angle) {
                ctx.draw(Image(decorative: ball, scale: 3), in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            }
        }
    }

    private static var cache: [Int: CGImage] = [:]

    static func ball(angle: Double) -> CGImage? {
        let key = Int(angle.rounded())
        if let hit = cache[key] { return hit }
        let d = 216
        let s = max(0.04, sin(Double(key) * .pi / 360))
        var l = (-0.96, -0.18, 0.2)
        let n = (l.0 * l.0 + l.1 * l.1 + l.2 * l.2).squareRoot()
        l = (l.0 / n, l.1 / n, l.2 / n)
        var px = [UInt8](repeating: 0, count: d * d * 4)
        for y in 0..<d {
            for x in 0..<d {
                let nx = Double(x) / Double(d) * 2 - 1, ny = Double(y) / Double(d) * 2 - 1, q = nx * nx + ny * ny
                guard q <= 1 else { continue }
                let nz = (1 - q).squareRoot(), cosA = nx * l.0 + ny * l.1 + nz * l.2
                let e = cosA > s ? cosA : cosA < -s ? 0 : (cosA + s) * (cosA + s) / (4 * s)
                let v = UInt8(255 * pow(min(1, 0.03 + 0.97 * e), 1 / 2.2))
                let a = min(1, (1 - q.squareRoot()) * Double(d) * 0.5)
                let j = (y * d + x) * 4
                px[j] = UInt8(Double(v) * a); px[j + 1] = px[j]; px[j + 2] = px[j]; px[j + 3] = UInt8(255 * a)
            }
        }
        guard let provider = CGDataProvider(data: Data(px) as CFData),
              let image = CGImage(width: d, height: d, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: d * 4,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                                  provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { return nil }
        cache[key] = image
        return image
    }
}

// MARK: - Power to match, floor plan

private struct MatchCard: View {
    @Environment(LabModel.self) private var model

    var body: some View {
        let need = model.neededPower
        let current = Physics.thirds(model.power)
        let (headline, note): (String, String) = {
            if need > 1e-6 { return ("Full power is \(String(format: "%.1f", need)) stops short", "Raise ISO, open the aperture, or bring the light closer.") }
            if need < -7 - 1e-6 { return ("Below 1/128", "Stop down, lower ISO, or add an ND gel.") }
            let k = need - current
            return (Physics.powerLabel(need), abs(k) < 0.05 ? "You are there." : "\(k > 0 ? "Up" : "Down") \(String(format: "%.1f", abs(k))) stops from where the dial is now.")
        }()
        VStack(alignment: .leading, spacing: 3) {
            Text("Power to get back to the reference").font(Theme.label).foregroundStyle(Theme.ink)
            Text(headline).font(Theme.mono(16, bold: true)).foregroundStyle(Theme.ink)
            Text(note).font(.footnote).foregroundStyle(Theme.mute)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct PlanView: View {
    @Environment(LabModel.self) private var model

    var body: some View {
        let d = model.distance, b = model.wall, m = model.modifier, p = Physics.thirds(model.power)
        Canvas { ctx, size in
            let W = size.width, H = size.height
            let span = 30.0, margin = 12.0, k = (W - 2 * margin) / span
            func x(_ f: Double) -> Double { margin + f * k }
            let y = H / 2 - 6
            let L = x(span - b - d - 2), S = x(span - b - 2), Wx = x(span - 2)
            let fh = max(14, Physics.modifiers[m].size * k)

            var ticks = Path()
            for f in 0...Int(span) {
                ticks.move(to: CGPoint(x: x(Double(f)), y: H - 14)); ticks.addLine(to: CGPoint(x: x(Double(f)), y: H - (f % 2 == 1 ? 18 : 22)))
            }
            ticks.move(to: CGPoint(x: margin, y: H - 14)); ticks.addLine(to: CGPoint(x: W - margin, y: H - 14))
            ctx.stroke(ticks, with: .color(Theme.line), lineWidth: 1)

            var cone = Path()
            cone.move(to: CGPoint(x: L, y: y - fh / 2)); cone.addLine(to: CGPoint(x: Wx, y: y - 54))
            cone.addLine(to: CGPoint(x: Wx, y: y + 54)); cone.addLine(to: CGPoint(x: L, y: y + fh / 2)); cone.closeSubpath()
            let warm = Color(red: 1, green: 0.965, blue: 0.86)
            ctx.fill(cone, with: .linearGradient(Gradient(colors: [warm.opacity(min(1, 0.6 + (p + 4) * 0.08)), warm.opacity(0)]),
                                                 startPoint: CGPoint(x: L, y: y), endPoint: CGPoint(x: Wx, y: y)))

            ctx.fill(Path(CGRect(x: Wx, y: 8, width: 7, height: H - 28)), with: .color(Theme.mute))
            ctx.draw(Text("wall").font(.caption2).foregroundStyle(Theme.mute), at: CGPoint(x: Wx - 4, y: 14), anchor: .trailing)

            ctx.fill(Path(ellipseIn: CGRect(x: S - 11, y: y - 11, width: 22, height: 22)), with: .color(Theme.ink))
            ctx.draw(Text("her").font(.caption2).foregroundStyle(Theme.ink), at: CGPoint(x: S, y: y - 20))

            var light = Path(CGRect(x: L - 16, y: y - 8, width: 10, height: 16))
            light.move(to: CGPoint(x: L - 6, y: y - 8)); light.addLine(to: CGPoint(x: L, y: y - fh / 2))
            light.addLine(to: CGPoint(x: L, y: y + fh / 2)); light.addLine(to: CGPoint(x: L - 6, y: y + 8)); light.closeSubpath()
            ctx.fill(light, with: .color(Theme.red))
            ctx.fill(Path(CGRect(x: L - 1, y: y - fh / 2, width: 3, height: fh)), with: .color(Theme.red))

            let dash = StrokeStyle(lineWidth: 1, dash: [3, 3])
            var dl = Path(); dl.move(to: CGPoint(x: L + 6, y: y + 30)); dl.addLine(to: CGPoint(x: S - 13, y: y + 30))
            ctx.stroke(dl, with: .color(Theme.ink), style: dash)
            ctx.draw(Text(model.dist(d)).font(Theme.mono(11)).foregroundStyle(Theme.ink), at: CGPoint(x: (L + S) / 2, y: y + 42))
            var wl = Path(); wl.move(to: CGPoint(x: S + 13, y: y + 30)); wl.addLine(to: CGPoint(x: Wx, y: y + 30))
            ctx.stroke(wl, with: .color(Theme.mute), style: dash)
            if Wx - S > 44 {
                ctx.draw(Text(model.dist(b)).font(Theme.mono(11)).foregroundStyle(Theme.mute), at: CGPoint(x: (S + Wx) / 2, y: y + 42))
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Floor plan")
        .accessibilityValue("Light \(model.dist(d)) from her, wall \(model.dist(b)) behind her.")
    }
}
