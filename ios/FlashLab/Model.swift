import Foundation
import Observation

struct Modifier {
    let name: String
    let metricName: String
    /// Lit face in feet (the bare flash's reflector is about 7 inches).
    let size: Double
    /// Stops of light the modifier costs compared with the bare flash (typical values).
    let loss: Double
    let note: String
}

enum Physics {
    static let modifiers: [Modifier] = [
        Modifier(name: "Bare", metricName: "Bare", size: 0.6, loss: 0, note: "A bare flash with its standard reflector."),
        Modifier(name: "2 ft box", metricName: "60 cm box", size: 2, loss: 1, note: "A 2 ft softbox. Costs about 1 stop of light."),
        Modifier(name: "4 ft box", metricName: "120 cm box", size: 4, loss: 1.3, note: "A 4 ft softbox. Costs about 1⅓ stops of light."),
    ]
    static let fStops = ["1", "1.4", "2", "2.8", "4", "5.6", "8", "11", "16", "22", "32", "45", "64"]
    static let powerNames: [Int: String] = [-7: "1/128", -6: "1/64", -5: "1/32", -4: "1/16", -3: "1/8", -2: "1/4", -1: "1/2", 0: "1/1"]

    /// Light on axis from a uniform disc of radius r (ft) at distance x; tends to 1/x² far away.
    static func irradiance(_ x: Double, radius r: Double) -> Double {
        r < 0.4 ? 1 / (x * x) : 2 * (1 - x / (x * x + r * r).squareRoot()) / (r * r)
    }

    static func light(at d: Double, modifier m: Int) -> Double {
        irradiance(d, radius: modifiers[m].size / 2) * pow(2, -modifiers[m].loss)
    }

    static func thirds(_ v: Double) -> Double { (v * 3).rounded() / 3 }

    static func powerLabel(_ p: Double) -> String {
        let p = thirds(p)
        let whole = Int(floor(p + 1e-6))
        let t = Int(((p - Double(whole)) * 3).rounded())
        let base = powerNames[whole] ?? "?"
        return t == 0 ? base : "\(base) +\(String(format: "%.1f", Double(t) / 3))"
    }

    struct Reading: Equatable {
        let stop: Int      // aperture stop counted from f/1
        let tenth: Int
        var isUnder: Bool { stop < 0 }
        var isOver: Bool { stop > 12 }
        var fNumber: String { isUnder ? "Under" : isOver ? "Over" : "f/" + Physics.fStops[stop] }
        var spoken: String { isUnder || isOver ? "off the meter" : fNumber + (tenth > 0 ? " and \(tenth) tenths" : "") }
    }

    /// Exposure S stops relative to f/5.6 (aperture stop 5), shown the way a flash meter shows it.
    static func reading(_ s: Double) -> Reading {
        let a = 5 + s
        var whole = Int(floor(a + 1e-6))
        var tenth = Int(((a - Double(whole)) * 10).rounded())
        if tenth == 10 { whole += 1; tenth = 0 }
        return Reading(stop: whole, tenth: tenth)
    }

    static func ev(_ v: Double) -> String {
        abs(v) < 0.05 ? "±0.0 EV" : (v > 0 ? "+" : "−") + String(format: "%.1f", abs(v)) + " EV"
    }

    static func multiplier(_ x: Double) -> String {
        if abs(x - 1) < 0.02 { return "same" }
        if x > 1 { return "×" + trim(x, x < 10 ? 2 : 1) }
        let inv = 1 / x
        return "1/" + trim(inv, inv < 10 ? 2 : 0) + " as much"
    }

    private static func trim(_ v: Double, _ places: Int) -> String {
        var s = String(format: "%.\(places)f", v)
        if s.contains(".") { while s.hasSuffix("0") { s.removeLast() }; if s.hasSuffix(".") { s.removeLast() } }
        return s
    }
}

struct Reference: Codable, Equatable {
    var d: Double
    var p: Double
    var m: Int
    static let standard = Reference(d: 4, p: -4, m: 0)
}

struct PracticeTask: Identifiable {
    let id: Int
    let title: String
    let detail: String
    let isMet: (LabModel) -> Bool
}

@Observable
final class LabModel {
    var distance: Double = 4 { didSet { changed() } }
    var power: Double = -4 { didSet { changed() } }
    var wall: Double = 4 { didSet { changed() } }
    var modifier: Int = 0 { didSet { changed() } }
    var reference = Reference.standard { didSet { changed() } }
    var metric = false { didSet { save() } }
    var done: Set<Int> = [] { didSet { save() } }

    /// The photo was shot with a bare flash at 4 ft, wall 4 ft behind her.
    static let photoWallOffset = log2(Physics.light(at: 8, modifier: 0) / Physics.light(at: 4, modifier: 0))

    /// Subject exposure against the reference, in stops.
    var subjectStops: Double {
        (Physics.thirds(power) - reference.p) + log2(Physics.light(at: distance, modifier: modifier) / Physics.light(at: reference.d, modifier: reference.m))
    }
    /// Wall against subject, in stops.
    var wallStops: Double { log2(Physics.light(at: distance + wall, modifier: modifier) / Physics.light(at: distance, modifier: modifier)) }
    /// Angle the light spans from her seat, in degrees.
    var angle: Double { 2 * atan(Physics.modifiers[modifier].size / 2 / distance) * 180 / .pi }
    var softness: String { angle < 9 ? "Hard" : angle < 24 ? "Medium" : "Soft" }
    var reading: Physics.Reading { Physics.reading(subjectStops) }
    var isStandardReference: Bool { reference == .standard }

    /// Power that gets back to the reference exposure at the current distance and modifier.
    var neededPower: Double {
        Physics.thirds(reference.p + log2(Physics.light(at: reference.d, modifier: reference.m) / Physics.light(at: distance, modifier: modifier)))
    }

    static let tasks: [PracticeTask] = [
        PracticeTask(id: 0, title: "Same picture, new distance", detail: "Move the light to 8 ft and get back to f/5.6 using power only.") {
            abs($0.distance - 8) < 0.01 && abs($0.subjectStops) < 0.17 && $0.isStandardReference
        },
        PracticeTask(id: 1, title: "Black background", detail: "Make the wall at least 3 stops darker than her while the meter still reads f/5.6.") {
            $0.wallStops <= -3 && abs($0.subjectStops) < 0.17 && $0.isStandardReference
        },
        PracticeTask(id: 2, title: "Even light, front to back", detail: "Get the wall within 1 stop of her. How far back does the light have to go?") {
            $0.wallStops >= -1
        },
        PracticeTask(id: 3, title: "Soft light costs light", detail: "Put the 4 ft box on at 4 ft. Watch the shadow soften, then win back f/5.6 with power.") {
            $0.modifier == 2 && abs($0.distance - 4) < 0.01 && abs($0.subjectStops) < 0.17 && $0.isStandardReference
        },
        PracticeTask(id: 4, title: "Your own reference", detail: "Pick any setup, tap Hold as reference, then move the light and fix it with power.") {
            !$0.isStandardReference && abs($0.distance - $0.reference.d) > 0.4 && abs($0.subjectStops) < 0.17
        },
    ]

    private struct Saved: Codable { var d, p, b: Double; var m: Int; var ref: Reference; var metric: Bool; var done: [Int] }
    private static let key = "flashlab.state.v1"
    @ObservationIgnored private var loading = false

    init() {
        guard let data = UserDefaults.standard.data(forKey: Self.key),
              let s = try? JSONDecoder().decode(Saved.self, from: data) else { return }
        loading = true
        distance = s.d; power = s.p; wall = s.b; modifier = min(max(s.m, 0), 2)
        reference = s.ref; metric = s.metric; done = Set(s.done)
        loading = false
    }

    func hold() { reference = Reference(d: distance, p: Physics.thirds(power), m: modifier) }

    func reset() {
        loading = true
        distance = 4; power = -4; wall = 4; modifier = 0; reference = .standard
        loading = false
        changed()
    }

    func startOver() { done = []; reset() }

    func dist(_ ft: Double) -> String {
        metric ? String(format: ft < 4 ? "%.2f m" : "%.1f m", ft * 0.3048)
               : (ft == ft.rounded() ? String(format: "%.0f ft", ft) : String(format: "%g ft", ft))
    }

    func modifierName(_ i: Int) -> String { metric ? Physics.modifiers[i].metricName : Physics.modifiers[i].name }

    private func changed() {
        guard !loading else { return }
        let met = Set(Self.tasks.filter { $0.isMet(self) }.map(\.id))
        if !met.isSubset(of: done) { done.formUnion(met) }
        save()
    }

    private func save() {
        guard !loading else { return }
        let s = Saved(d: distance, p: power, b: wall, m: modifier, ref: reference, metric: metric, done: done.sorted())
        if let data = try? JSONEncoder().encode(s) { UserDefaults.standard.set(data, forKey: Self.key) }
    }
}
