import Foundation

/// Tumreglerna – exakt samma tal som webbversionen (index.html, MODEL).
enum ModelConstants {
    static let tempPerDeg = 0.0015      // carry +0,15 % per °C över referensen
    static let altPer100m = 0.0065      // carry +0,65 % per 100 m höjd över havet
    static let headPerMs = 0.0224       // motvind: −2,24 % per m/s ≈ 1 % per mph (50°, full sving)
    static let tailPerMs = 0.0112       // medvind: +1,12 % per m/s ≈ 0,5 % per mph
    static let loftPerDeg = 0.04        // varje grad loft över 50° gör vinden 4 % mer verksam (hög wedge ballongerar)
    static let strongFrom = 5.0         // motvind över 5 m/s slår hårdare …
    static let strongPerMs = 0.05       // … +5 % effekt per m/s över gränsen
    static let minWind = 0.5            // ett slag tappar som mest 50 % i motvind
    static let driftPerMs = 0.010       // sidvind: drift ≈ 1 % av carry per m/s
    static let rollTailPerMs = 0.06
    static let rollHeadPerMs = 0.05
    static let learnRate = 0.3          // inlärning: 30 % av avvikelsen
    static let learnMax = 0.10          // max ±10 % per slag

    static func swingMult(_ s: Swing) -> Double {
        switch s { case .half: return 0.65; case .tq: return 0.8; case .full: return 1.0 }
    }
    static func rollSwing(_ s: Swing) -> Double {
        switch s { case .half: return 1.4; case .tq: return 1.2; case .full: return 1.0 }
    }
    static func estimate(_ s: Swing) -> Double {
        switch s { case .half: return 0.62; case .tq: return 0.82; case .full: return 1.0 }
    }

    static let mph = 0.44704
    static let feet = 3.28084
    static let yard = 0.9144
}

struct Prediction: Identifiable, Equatable {
    let wedge: Wedge
    let swing: Swing
    let base: Double
    let estimated: Bool
    let carry: Double
    let roll: Double
    let diff: Double
    let score: Double
    var total: Double { carry + roll }
    var id: String { "\(wedge.id)-\(swing.rawValue)" }
}

struct Engine {
    let settings: AppSettings
    let cond: Conditions

    private static func rad(_ d: Double) -> Double { d * .pi / 180 }

    // MARK: Enheter
    var windMs: Double { cond.windSpeed * settings.wind.toMs }
    /// > 0 motvind, < 0 medvind (m/s)
    var headMs: Double { windMs * cos(Self.rad(cond.windAngle)) }
    /// > 0 vind från höger (m/s)
    var sideMs: Double { windMs * sin(Self.rad(cond.windAngle)) }

    // MARK: Faktorer
    var tempFactor: Double { 1 + ModelConstants.tempPerDeg * (cond.temp - settings.refTemp) }
    var altFactor: Double { 1 + ModelConstants.altPer100m * (cond.alt - settings.refAlt) / 100 }
    var envFactor: Double { tempFactor * altFactor * cond.lie.carryFactor }

    func sensitivity(loft: Double, swing: Swing) -> Double {
        (1 + ModelConstants.loftPerDeg * (loft - 50)) * ModelConstants.swingMult(swing)
    }

    func windFactor(loft: Double, swing: Swing) -> Double {
        let v = headMs
        let s = sensitivity(loft: loft, swing: swing)
        guard v > 0 else { return 1 + ModelConstants.tailPerMs * (-v) * s }
        let strong = 1 + ModelConstants.strongPerMs * max(0, v - ModelConstants.strongFrom)
        return max(ModelConstants.minWind, 1 - ModelConstants.headPerMs * v * s * strong)
    }

    func baseValue(_ w: Wedge, _ s: Swing) -> (value: Double, estimated: Bool)? {
        if let v = w[s] { return (v, false) }
        if let full = w.full, s != .full { return (full * ModelConstants.estimate(s), true) }
        return nil
    }

    func roll(_ w: Wedge, _ s: Swing) -> Double {
        let v = headMs
        let wind = v > 0 ? max(0.4, 1 - ModelConstants.rollHeadPerMs * v) : 1 + ModelConstants.rollTailPerMs * (-v)
        return (w.roll ?? 0) * ModelConstants.rollSwing(s) * cond.green.factor * cond.lie.rollFactor * wind
    }

    /// Mål för slaget: avstånd plus höjdskillnad. Vind, temperatur, höjd ö.h. och läge räknas
    /// i stället in i varje klubbas längd (se predict).
    var playsAs: Double { cond.distance + cond.elev }

    /// Hur långt slaget spelar räknat i "vanliga" längder (vindstilla, referenstemperatur och -höjd,
    /// fairway) – alltså jämförbart med längderna i Bagen. Räknas med det bästa alternativets faktorer,
    /// eftersom vinden påverkar olika klubbor olika mycket. I läget "inkl. rull" anges carry.
    func playsLike(_ best: Prediction?) -> Double {
        guard let p = best, p.base > 0, p.carry > 0 else { return playsAs }
        let carryTarget = cond.mode == .total ? playsAs - p.roll : playsAs
        return carryTarget / (p.carry / p.base)
    }

    func metric(_ p: Prediction) -> Double { cond.mode == .total ? p.total : p.carry }

    func predict(_ w: Wedge, _ s: Swing) -> Prediction? {
        guard let b = baseValue(w, s) else { return nil }
        let carry = b.value * envFactor * windFactor(loft: w.loft, swing: s)
        let r = roll(w, s)
        let m = cond.mode == .total ? carry + r : carry
        let diff = m - playsAs
        // Närmast vinner. I motvind får vindkänsliga slag ett litet straff så att
        // lägre loft / kortare sving föredras när två slag är nästan lika nära.
        let head = headMs
        let penalty = head > 0 ? head * sensitivity(loft: w.loft, swing: s) * 0.4 : 0
        let score = abs(diff) + penalty + (b.estimated ? 1 : 0)
        return Prediction(wedge: w, swing: s, base: b.value, estimated: b.estimated,
                          carry: carry, roll: r, diff: diff, score: score)
    }

    func options(_ wedges: [Wedge]) -> [Prediction] {
        wedges.filter(\.on)
            .flatMap { w in Swing.allCases.compactMap { predict(w, $0) } }
            .sorted { $0.score < $1.score }
    }

    /// Sidvindens drift för ett slag (i avståndsenhet).
    func drift(_ p: Prediction) -> Double {
        p.carry * ModelConstants.driftPerMs * abs(sideMs) * sensitivity(loft: p.wedge.loft, swing: p.swing)
    }

    /// Nytt grundvärde efter ett loggat slag. offset < 0 = kort, > 0 = lång (relativt "spelar som").
    func learnedBase(_ p: Prediction, offset: Double) -> Double {
        let actualMetric = playsAs + offset
        let actualCarry = cond.mode == .total ? actualMetric - p.roll : actualMetric
        let factor = p.carry / p.base                 // alla dagens faktorer
        let observed = actualCarry / factor           // vad slaget hade gått under referensförhållanden
        let maxDelta = ModelConstants.learnMax * p.base
        let delta = min(maxDelta, max(-maxDelta, observed - p.base))
        return (p.base + ModelConstants.learnRate * delta).rounded()
    }

    /// Rangeläge: median av dagens slag omräknad till referensförhållanden.
    func normalizedRangeValue(_ shots: [Double]) -> Double? {
        guard let m = Engine.median(shots) else { return nil }
        return (m / (tempFactor * altFactor)).rounded()
    }

    static func median(_ a: [Double]) -> Double? {
        guard !a.isEmpty else { return nil }
        let s = a.sorted(), m = s.count / 2
        return s.count % 2 == 1 ? s[m] : (s[m - 1] + s[m]) / 2
    }

    // MARK: Formatering
    var dUnit: String { settings.unit == .yd ? "yd" : "m" }
    var windUnit: String { settings.wind.label }

    func fmt(_ v: Double) -> String { "\(Int(v.rounded())) \(dUnit)" }

    func fmtSigned(_ v: Double) -> String {
        let r = Int(v.rounded())
        let sign = r > 0 ? "+" : (r < 0 ? "−" : "±")
        return "\(sign)\(abs(r)) \(dUnit)"
    }

    func fmtAlt(_ meters: Double) -> String {
        settings.unit == .yd ? "\(Int((meters * ModelConstants.feet).rounded())) ft" : "\(Int(meters.rounded())) m"
    }

    func fmtPct(_ f: Double) -> String {
        let p = (f - 1) * 100
        var s = String(format: "%.1f", abs(p))
        if settings.lang == .sv { s = s.replacingOccurrences(of: ".", with: ",") }
        return (p >= 0 ? "+" : "−") + s + " %"
    }
}
