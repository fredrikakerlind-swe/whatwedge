import SwiftUI

enum Theme {
    static let bg = Color(red: 0.043, green: 0.122, blue: 0.078)       // #0b1f14
    static let card = Color(red: 0.071, green: 0.188, blue: 0.122)     // #12301f
    static let card2 = Color(red: 0.090, green: 0.231, blue: 0.153)    // #173b27
    static let line = Color(red: 0.141, green: 0.322, blue: 0.212)     // #245236
    static let text = Color(red: 0.925, green: 0.992, blue: 0.953)
    static let muted = Color(red: 0.612, green: 0.773, blue: 0.678)    // #9cc5ad
    static let accent = Color(red: 0.980, green: 0.800, blue: 0.082)   // #facc15
    static let green = Color(red: 0.133, green: 0.773, blue: 0.369)
    static let long = Color(red: 0.988, green: 0.647, blue: 0.647)
    static let short = Color(red: 0.576, green: 0.773, blue: 0.992)
    static let ok = Color(red: 0.525, green: 0.937, blue: 0.675)
}

/// Urtavla som visar svinglängden (klocksystemet). Sektorn går från kl 6 medurs till visaren.
struct ClockView: View {
    let swing: Swing
    var size: CGFloat = 30

    var body: some View {
        Canvas { ctx, sz in
            let c = CGPoint(x: sz.width / 2, y: sz.height / 2)
            let r = min(sz.width, sz.height) / 2 - 1.5
            let hr = r * 0.8
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
                       with: .color(Theme.muted), lineWidth: 1.5)
            let a = swing.clockHour / 12 * 2 * Double.pi
            let end = CGPoint(x: c.x + hr * CGFloat(sin(a)), y: c.y - hr * CGFloat(cos(a)))
            var sector = Path()
            sector.move(to: c)
            sector.addLine(to: CGPoint(x: c.x, y: c.y + hr))
            sector.addArc(center: c, radius: hr, startAngle: .degrees(90),
                          endAngle: .degrees(90 + (swing.clockHour - 6) * 30), clockwise: false)
            sector.closeSubpath()
            ctx.fill(sector, with: .color(Theme.accent.opacity(0.35)))
            var hand = Path()
            hand.move(to: c)
            hand.addLine(to: end)
            ctx.stroke(hand, with: .color(Theme.accent), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 2, y: c.y - 2, width: 4, height: 4)), with: .color(.white))
        }
        .frame(width: size, height: size)
    }
}

extension Engine {
    func t(_ key: String) -> String { Strings.t(key, settings.lang) }
    func f(_ key: String, _ args: CVarArg...) -> String {
        String(format: Strings.t(key, settings.lang), arguments: args)
    }

    func clockLabel(_ s: Swing) -> String { t("clock." + s.rawValue) }

    func windText() -> String {
        var s = t(WindDir.nearest(to: cond.windAngle).id)
        let side = sin(cond.windAngle * .pi / 180)
        if cond.sideKnown && abs(side) > 0.2 { s += " " + t(side > 0 ? "fromRight" : "fromLeft") }
        return s
    }

    func diffText(_ p: Prediction) -> String {
        let d = Int(p.diff.rounded())
        if d == 0 { return t("perfect") }
        return fmtSigned(p.diff) + " " + t(d > 0 ? "long" : "short")
    }

    func diffColor(_ p: Prediction) -> Color {
        let d = Int(p.diff.rounded())
        if abs(d) <= 2 { return Theme.ok }
        return d > 0 ? Theme.long : Theme.short
    }

    /// Varför "spelar som" och carry skiljer sig från grundvärdet.
    func whyLines(best: Prediction? = nil) -> [String] {
        var why: [String] = []
        if cond.elev != 0 { why.append(f("whyElev", fmtSigned(cond.elev))) }
        if let b = best, abs(headMs) >= 0.5 {
            why.append(f("whyWind", "\(b.wedge.name) \(t(b.swing.rawValue))", fmtPct(windFactor(loft: b.wedge.loft, swing: b.swing))))
        }
        if abs(tempFactor - 1) > 0.001 { why.append(f("whyTemp", fmtPct(tempFactor))) }
        if abs(altFactor - 1) > 0.001 { why.append(f("whyAlt", fmtPct(altFactor))) }
        if cond.lie != .fairway { why.append(f("whyLie", t(cond.lie.rawValue), fmtPct(cond.lie.carryFactor))) }
        if abs(headMs) >= 0.5 { why.append(t("whyNote")) }
        return why
    }

    /// Pedagogiska tips för det bästa alternativet.
    func tips(best: Prediction?) -> [String] {
        var tips: [String] = []
        if headMs >= 2 { tips.append(t("tipHead")) }
        if headMs <= -2 { tips.append(t("tipTail")) }
        if cond.temp - settings.refTemp <= -8 { tips.append(t("tipCold")) }
        switch cond.lie {
        case .light: tips.append(t("tipLight"))
        case .heavy: tips.append(t("tipHeavy"))
        case .bunker: tips.append(t("tipBunker"))
        case .wet: tips.append(t("tipWet"))
        case .fairway: break
        }
        guard let best else { return tips }
        if abs(sideMs) >= 1.5 {
            let d = drift(best)
            if d >= 1 {
                let txt = fmt(d)
                if cond.sideKnown {
                    tips.append(sideMs > 0 ? f("tipDriftR", txt, txt) : f("tipDriftL", txt, txt))
                } else {
                    tips.append(f("tipDrift", txt))
                }
            }
        }
        if best.diff > 3 {
            tips.append(f("tipBetween", best.wedge.name, fmt(min(best.diff, best.carry * 0.05))))
        }
        return tips
    }
}
