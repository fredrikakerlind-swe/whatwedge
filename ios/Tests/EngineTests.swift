import XCTest
@testable import WhatWedge

/// Facit är framräknat med webbversionens kod (index.html) med exempelbagen,
/// så testerna säkerställer att iPhone, klocka och webb ger exakt samma förslag.
final class EngineTests: XCTestCase {

    private func engine(_ c: Conditions) -> Engine {
        var s = AppSettings()
        s.lang = .sv
        s.unit = .m          // oberoende av simulatorns region
        s.windUnit = .ms
        return Engine(settings: s, cond: c)
    }

    private func cond(distance: Double, angle: Double, sideKnown: Bool = false, wind: Double,
                      elev: Double = 0, temp: Double = 20, alt: Double = 0,
                      lie: Lie = .fairway, green: GreenFirmness = .normal, mode: TargetMode = .carry) -> Conditions {
        Conditions(distance: distance, windAngle: angle, sideKnown: sideKnown, windSpeed: wind, elev: elev,
                   temp: temp, alt: alt, lie: lie, green: green, mode: mode)
    }

    private func check(_ c: Conditions, _ expected: [(id: Int, swing: Swing, carry: Double, roll: Double, score: Double)],
                       learned: Double, file: StaticString = #filePath, line: UInt = #line) {
        let e = engine(c)
        let opts = e.options(Wedge.defaults)
        for (i, x) in expected.enumerated() {
            let o = opts[i]
            XCTAssertEqual(o.wedge.id, x.id, "plats \(i)", file: file, line: line)
            XCTAssertEqual(o.swing, x.swing, "plats \(i)", file: file, line: line)
            XCTAssertEqual(o.carry, x.carry, accuracy: 0.0001, file: file, line: line)
            XCTAssertEqual(o.roll, x.roll, accuracy: 0.0001, file: file, line: line)
            XCTAssertEqual(o.score, x.score, accuracy: 0.0001, file: file, line: line)
        }
        XCTAssertEqual(e.learnedBase(opts[0], offset: -5), learned, file: file, line: line)
    }

    func testCalm() {
        check(cond(distance: 80, angle: 0, wind: 0), [
            (4, .full, 83, 3, 3), (2, .tq, 76, 4.8, 4), (1, .tq, 85, 7.2, 5),
        ], learned: 81)
    }

    func testHeadwind() {
        check(cond(distance: 80, angle: 0, wind: 6), [
            (2, .full, 81.5936, 2.8, 3.9936), (1, .tq, 76.939226, 5.04, 4.673574), (4, .full, 69.412966, 2.1, 13.371034),
        ], learned: 93)
    }

    func testMixedConditionsWithRoll() {
        check(cond(distance: 80, angle: 50, sideKnown: true, wind: 6, elev: 3, temp: 9, alt: 410,
                   lie: .light, green: .firm, mode: .total), [
            (2, .tq, 69.291393, 9.879684, 5.063076),
            (4, .full, 73.145269, 6.174802, 5.46945),
            (1, .half, 57.859669, 17.289447, 8.693193),
        ], learned: 76)
    }

    func testTailwindWetSoft() {
        check(cond(distance: 60, angle: 180, wind: 5, elev: -2, temp: 25, lie: .wet, green: .soft, mode: .total), [
            (2, .half, 55.70663, 2.184, 0.10937),
            (6, .tq, 56.928692, 0.936, 0.135308),
            (1, .half, 62.443682, 3.276, 7.719682),
        ], learned: 54)
    }

    func testMedianAndRangeNormalization() {
        XCTAssertEqual(Engine.median([64, 67, 61, 66, 70]), 66)
        XCTAssertEqual(Engine.median([1, 2, 3, 4]), 2.5)
        XCTAssertNil(Engine.median([]))
        let e = engine(cond(distance: 80, angle: 0, wind: 0, temp: 9, alt: 410))
        XCTAssertEqual(e.normalizedRangeValue([64, 67, 61, 66, 70]), 65)
    }

    func testEstimatedValuesWhenOnlyFullIsKnown() {
        let w = Wedge(id: 9, name: "X", loft: 56, on: true, half: nil, tq: nil, full: 100, roll: 2)
        let e = engine(cond(distance: 82, angle: 0, wind: 0))
        let p = e.predict(w, .tq)
        XCTAssertEqual(p?.estimated, true)
        XCTAssertEqual(p?.base ?? 0, 82, accuracy: 0.0001)
    }

    func testWindDirNearest() {
        XCTAssertEqual(WindDir.nearest(to: 50).id, "qhead")
        XCTAssertEqual(WindDir.nearest(to: 310).id, "qhead")
        XCTAssertEqual(WindDir.nearest(to: 170).id, "tail")
        XCTAssertEqual(WindDir.nearest(to: -90).id, "cross")
    }

    func testWebExportImports() throws {
        let json = #"{"app":"whatwedge","unit":"m","refTemp":18,"refAlt":0,"wedges":[{"id":1,"name":"PW","loft":46,"on":true,"half":60,"tq":84,"full":104,"roll":6},{"id":3,"name":"52","loft":52,"on":false,"half":null,"tq":null,"full":null,"roll":3}]}"#
        let e = try JSONDecoder().decode(WebExport.self, from: Data(json.utf8))
        XCTAssertEqual(e.refTemp, 18)
        XCTAssertEqual(e.wedges.count, 2)
        XCTAssertEqual(e.wedges[0][.tq], 84)
        XCTAssertNil(e.wedges[1].full)
    }

    func testRelativeWindAngle() {
        // Vind från syd (180°), man står vänd mot syd → rakt emot.
        XCTAssertEqual(Weather.relativeAngle(wind: 180, heading: 180), 0, accuracy: 0.0001)
        // Vind från väst (270°), vänd mot norr → från vänster (270).
        XCTAssertEqual(Weather.relativeAngle(wind: 270, heading: 0), 270, accuracy: 0.0001)
        // Vind från nordost (45°), vänd mot nordväst (315°) → från höger (90).
        XCTAssertEqual(Weather.relativeAngle(wind: 45, heading: 315), 90, accuracy: 0.0001)
        XCTAssertEqual(Weather.compassPoint(225, .sv), "SV")
        XCTAssertEqual(Weather.compassPoint(350, .en), "N")
    }

    func testAppDataWithoutWeatherStillDecodes() throws {
        var d = AppData()
        d.weather = nil
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(d)) as! [String: Any]
        json.removeValue(forKey: "weather")
        let decoded = try JSONDecoder().decode(AppData.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(decoded.weather)
    }

    func testWindUnits() {
        var s = AppSettings()
        s.unit = .m
        s.windUnit = .kmh
        let e = Engine(settings: s, cond: cond(distance: 70, angle: 0, wind: 18))
        XCTAssertEqual(e.windMs, 5, accuracy: 0.0001)
        XCTAssertEqual(e.windUnit, "km/h")
        s.windUnit = .mph
        XCTAssertEqual(Engine(settings: s, cond: cond(distance: 70, angle: 0, wind: 10)).windMs, 4.4704, accuracy: 0.0001)
        // Äldre data utan vindenhet: yards → mph, meter → m/s, som tidigare.
        s.windUnit = nil
        s.unit = .yd
        XCTAssertEqual(s.wind, .mph)
        s.unit = .m
        XCTAssertEqual(s.wind, .ms)
        let w = Weather(temp: 10, speed: 5, gust: nil, direction: 0, altitude: 0, time: Date())
        XCTAssertEqual(w.speed(in: .kmh), 18, accuracy: 0.0001)
    }

    func testPlaysLike() {
        // Vindstilla vid referensförhållanden: spelar som avståndet.
        let calm = engine(cond(distance: 76, angle: 0, wind: 0))
        XCTAssertEqual(calm.playsLike(calm.options(Wedge.defaults).first), 76, accuracy: 0.0001)
        // 3 m/s motvind och −3 °C: längre än 76, och exakt avståndet delat med bästa slagets faktor.
        let e = engine(cond(distance: 76, angle: 0, wind: 3, temp: -3))
        let best = e.options(Wedge.defaults).first!
        let like = e.playsLike(best)
        XCTAssertGreaterThan(like, 80)
        XCTAssertEqual(like, 76 / (best.carry / best.base), accuracy: 0.0001)
        // Utan alternativ: avstånd + höjdskillnad.
        XCTAssertEqual(engine(cond(distance: 70, angle: 0, wind: 3, elev: 4)).playsLike(nil), 74, accuracy: 0.0001)
    }

    func testHighLoftSuffersMoreInStrongHeadwind() {
        let e = engine(cond(distance: 70, angle: 0, wind: 10))
        XCTAssertEqual(e.windFactor(loft: 50, swing: .full), 0.72, accuracy: 0.0001)
        XCTAssertEqual(e.windFactor(loft: 60, swing: .full), 0.608, accuracy: 0.0001)
        // Som mest 50 % kortare.
        XCTAssertEqual(engine(cond(distance: 70, angle: 0, wind: 14)).windFactor(loft: 64, swing: .full), 0.5, accuracy: 0.0001)
    }
}
