import Foundation

// MARK: - Grundtyper

enum Swing: String, Codable, CaseIterable, Identifiable {
    case half, tq, full
    var id: String { rawValue }

    /// Klocksystemet: vänsterarmens position i baksvingen.
    var clockHour: Double {
        switch self {
        case .half: return 9
        case .tq: return 10.5
        case .full: return 11.98
        }
    }
}

enum Lie: String, Codable, CaseIterable, Identifiable {
    case fairway, light, heavy, bunker, wet
    var id: String { rawValue }

    var carryFactor: Double {
        switch self {
        case .fairway: return 1.00
        case .light: return 0.97
        case .heavy: return 0.85
        case .bunker: return 0.93
        case .wet: return 0.97
        }
    }

    var rollFactor: Double {
        switch self {
        case .fairway: return 1.0
        case .light: return 1.5
        case .heavy: return 1.8
        case .bunker: return 1.2
        case .wet: return 0.6
        }
    }
}

enum GreenFirmness: String, Codable, CaseIterable, Identifiable {
    case soft, normal, firm
    var id: String { rawValue }

    var factor: Double {
        switch self {
        case .soft: return 0.5
        case .normal: return 1.0
        case .firm: return 1.7
        }
    }
}

enum TargetMode: String, Codable, CaseIterable, Identifiable {
    case carry, total
    var id: String { rawValue }
}

enum Units: String, Codable, CaseIterable, Identifiable {
    case m, yd
    var id: String { rawValue }

    /// Yards i länder där golfbanor mäts i yards, annars meter.
    static var regionDefault: Units {
        ["US", "GB", "IE", "CA"].contains(Locale.current.region?.identifier ?? "") ? .yd : .m
    }
}

/// Enhet för vindstyrka. Väder hämtas alltid i m/s och räknas om.
enum WindUnit: String, Codable, CaseIterable, Identifiable {
    case ms, kmh, mph
    var id: String { rawValue }

    var label: String {
        switch self { case .ms: return "m/s"; case .kmh: return "km/h"; case .mph: return "mph" }
    }

    /// Hur många m/s en enhet motsvarar.
    var toMs: Double {
        switch self { case .ms: return 1; case .kmh: return 1 / 3.6; case .mph: return ModelConstants.mph }
    }

    /// mph i USA och Storbritannien, m/s i Norden (som svenska väderprognoser), annars km/h.
    static var regionDefault: WindUnit {
        let r = Locale.current.region?.identifier ?? ""
        if ["US", "GB", "IE"].contains(r) { return .mph }
        if ["SE", "NO", "FI", "DK", "IS"].contains(r) { return .ms }
        return .kmh
    }
}

enum Lang: String, Codable, CaseIterable, Identifiable {
    case sv, en
    var id: String { rawValue }

    static var deviceDefault: Lang {
        (Locale.preferredLanguages.first ?? "sv").hasPrefix("sv") ? .sv : .en
    }
}

// MARK: - Data

struct Wedge: Codable, Identifiable, Equatable, Hashable {
    var id: Int
    var name: String
    var loft: Double
    var on: Bool
    var half: Double?
    var tq: Double?
    var full: Double?
    var roll: Double?

    subscript(swing: Swing) -> Double? {
        get {
            switch swing {
            case .half: return half
            case .tq: return tq
            case .full: return full
            }
        }
        set {
            switch swing {
            case .half: half = newValue
            case .tq: tq = newValue
            case .full: full = newValue
            }
        }
    }

    /// Exempelvärden så att appen fungerar direkt (samma som webbversionen).
    static let defaults: [Wedge] = [
        Wedge(id: 1, name: "PW", loft: 46, on: true, half: 62, tq: 85, full: 105, roll: 6),
        Wedge(id: 2, name: "GW", loft: 50, on: true, half: 55, tq: 76, full: 95, roll: 4),
        Wedge(id: 3, name: "52", loft: 52, on: false, half: nil, tq: nil, full: nil, roll: 3),
        Wedge(id: 4, name: "SW", loft: 54, on: true, half: 47, tq: 66, full: 83, roll: 3),
        Wedge(id: 5, name: "56", loft: 56, on: false, half: nil, tq: nil, full: nil, roll: 2),
        Wedge(id: 6, name: "LW", loft: 58, on: true, half: 38, tq: 55, full: 70, roll: 2),
        Wedge(id: 7, name: "60", loft: 60, on: false, half: nil, tq: nil, full: nil, roll: 1),
        Wedge(id: 8, name: "64", loft: 64, on: false, half: nil, tq: nil, full: nil, roll: 1),
    ]
}

struct AppSettings: Codable, Equatable {
    var lang: Lang = Lang.deviceDefault
    /// Enhet för avstånd (och höjd: meter eller fot).
    var unit: Units = Units.regionDefault
    /// Enhet för vind. Saknas i data sparad före vindenheten fanns – då gäller den gamla kopplingen
    /// (meter → m/s, yards → mph), se `wind`.
    var windUnit: WindUnit? = WindUnit.regionDefault
    var refTemp: Double = 20
    var refAlt: Double = 0
    var learn: Bool = true
}

extension AppSettings {
    var wind: WindUnit { windUnit ?? (unit == .yd ? .mph : .ms) }
}

struct Conditions: Codable, Equatable {
    var distance: Double = 72
    /// Varifrån vinden kommer relativt slagriktningen, grader. 0 = rakt emot, 90 = från höger.
    var windAngle: Double = 0
    /// true när vinkeln kommer från kompassen (då vet vi höger/vänster).
    var sideKnown: Bool = false
    /// I m/s (meter) eller mph (yards).
    var windSpeed: Double = 0
    /// Höjdskillnad till flaggan, i samma enhet som avstånd. Uppför = positiv.
    var elev: Double = 0
    var temp: Double = 20
    /// Höjd över havet i meter.
    var alt: Double = 0
    var lie: Lie = .fairway
    var green: GreenFirmness = .normal
    var mode: TargetMode = .carry
}

struct LogEntry: Codable, Identifiable, Equatable {
    var id = UUID()
    var date: Date
    var wedgeId: Int
    var name: String
    var swing: Swing
    var dist: Double
    var offset: Double
    var before: Double?
    var after: Double?
    var applied: Bool
    var unit: Units
}

struct RangeSession: Codable, Equatable {
    var wedgeId: Int = 1
    var swing: Swing = .full
    var shots: [Double] = []
}

struct AppData: Codable, Equatable {
    var settings = AppSettings()
    var wedges: [Wedge] = Wedge.defaults
    var cond = Conditions()
    var log: [LogEntry] = []
    var range = RangeSession()
    /// Senast hämtade väder. Följer med till klockan så att den kan räkna vind med kompassen
    /// även när telefonen ligger i bagen.
    var weather: Weather?
}

/// Det som synkas via iCloud och delas mellan enheter (inte dagens förhållanden).
struct SharedData: Codable, Equatable {
    var settings: AppSettings
    var wedges: [Wedge]
    var log: [LogEntry]
}

/// Exportformatet från webbversionen: {"unit":"m","refTemp":20,"refAlt":0,"wedges":[...]}
struct WebExport: Codable {
    var unit: Units?
    var refTemp: Double?
    var refAlt: Double?
    var wedges: [Wedge]
}

/// Ett slag loggat på klockan, skickas till telefonen som räknar och sparar.
struct WatchLog: Codable {
    var wedgeId: Int
    var swing: Swing
    var offset: Double
    var cond: Conditions
}

struct Weather: Codable, Equatable {
    var temp: Double
    var speed: Double     // m/s
    var gust: Double?     // m/s
    var direction: Double // grader, varifrån vinden kommer
    var altitude: Double  // m
    var time: Date
}

extension Weather {
    /// Vindstyrkan i appens enhet (m/s eller mph).
    func speed(in unit: WindUnit) -> Double { speed / unit.toMs }

    /// Äldre än två timmar – vinden kan ha hunnit ändra sig.
    var isStale: Bool { -time.timeIntervalSinceNow > 2 * 3600 }

    /// Väderstreck (N, NO, O …) för en riktning i grader.
    static func compassPoint(_ degrees: Double, _ lang: Lang) -> String {
        let points = lang == .sv ? ["N", "NO", "O", "SO", "S", "SV", "V", "NV"] : ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        return points[Int((degrees / 45).rounded()) % 8]
    }

    /// Varifrån vinden kommer relativt riktningen man står vänd mot (0 = rakt emot, 90 = från höger).
    static func relativeAngle(wind: Double, heading: Double) -> Double {
        ((wind - heading).truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
    }
}

// MARK: - Vindknappar

struct WindDir: Identifiable, Equatable {
    let id: String
    let angle: Double
    let symbol: String

    static let all: [WindDir] = [
        WindDir(id: "head", angle: 0, symbol: "arrow.down"),
        WindDir(id: "qhead", angle: 45, symbol: "arrow.down.left"),
        WindDir(id: "cross", angle: 90, symbol: "arrow.left"),
        WindDir(id: "qtail", angle: 135, symbol: "arrow.up.left"),
        WindDir(id: "tail", angle: 180, symbol: "arrow.up"),
    ]

    static func nearest(to angle: Double) -> WindDir {
        let a = (angle.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360)
        let fold = a > 180 ? 360 - a : a
        return all.min(by: { abs($0.angle - fold) < abs($1.angle - fold) })!
    }
}
