import Foundation
import Combine
import SwiftUI

enum WeatherState: Equatable {
    case idle, loading, failed
    case loaded(Weather)
}

/// All appdata. Sparas lokalt (UserDefaults), synkas via iCloud (bagen, inställningar, logg)
/// och skickas till klockan via WatchConnectivity.
final class AppStore: ObservableObject {
    @Published var data: AppData
    @Published var weather: WeatherState = .idle
    @Published var toast: String?

    private let localKey = "whatwedge.data"
    private let cloudKey = "whatwedge.shared"
    private let cloud = NSUbiquitousKeyValueStore.default
    private var bag = Set<AnyCancellable>()
    private var applyingRemote = false

    init() {
        if let raw = UserDefaults.standard.data(forKey: localKey),
           let decoded = try? JSONDecoder().decode(AppData.self, from: raw) {
            data = decoded
        } else {
            data = AppData()
        }

        // Spara och synka när något ändras (lite fördröjt så att vi inte skriver vid varje tangenttryck).
        $data
            .dropFirst()
            .debounce(for: .milliseconds(400), scheduler: RunLoop.main)
            .sink { [weak self] d in self?.persist(d) }
            .store(in: &bag)

        NotificationCenter.default.publisher(for: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: cloud)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.pullFromCloud() }
            .store(in: &bag)
        cloud.synchronize()
        pullFromCloud()

        PhoneSession.shared.onWatchLog = { [weak self] log in self?.applyWatchLog(log) }
        PhoneSession.shared.activate()
        PhoneSession.shared.send(data)
    }

    var engine: Engine { Engine(settings: data.settings, cond: data.cond) }
    func t(_ key: String) -> String { Strings.t(key, data.settings.lang) }
    func f(_ key: String, _ args: CVarArg...) -> String {
        String(format: Strings.t(key, data.settings.lang), arguments: args)
    }

    // MARK: Lagring och synk

    private func persist(_ d: AppData) {
        if let raw = try? JSONEncoder().encode(d) { UserDefaults.standard.set(raw, forKey: localKey) }
        PhoneSession.shared.send(d)
        guard !applyingRemote else { return }
        let shared = SharedData(settings: d.settings, wedges: d.wedges, log: Array(d.log.prefix(100)))
        if let raw = try? JSONEncoder().encode(shared) {
            cloud.set(raw, forKey: cloudKey)
        }
    }

    private func pullFromCloud() {
        guard let raw = cloud.data(forKey: cloudKey),
              let shared = try? JSONDecoder().decode(SharedData.self, from: raw) else { return }
        guard shared.settings != data.settings || shared.wedges != data.wedges || shared.log != data.log else { return }
        applyingRemote = true
        data.settings = shared.settings
        data.wedges = shared.wedges
        data.log = shared.log
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self.applyingRemote = false }
    }

    // MARK: Åtgärder

    func showToast(_ s: String) {
        toast = s
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [weak self] in
            if self?.toast == s { self?.toast = nil }
        }
    }

    func logShot(_ p: Prediction, offset: Double, cond: Conditions? = nil) {
        let e = Engine(settings: data.settings, cond: cond ?? data.cond)
        guard let i = data.wedges.firstIndex(where: { $0.id == p.wedge.id }) else { return }
        let before = data.wedges[i][p.swing]
        let learned = e.learnedBase(p, offset: offset)
        let apply = data.settings.learn
        if apply { data.wedges[i][p.swing] = learned }
        let entry = LogEntry(date: Date(), wedgeId: p.wedge.id, name: p.wedge.name, swing: p.swing,
                             dist: e.playsAs.rounded(), offset: offset, before: before,
                             after: apply ? learned : before, applied: apply, unit: data.settings.unit)
        data.log.insert(entry, at: 0)
        if data.log.count > 200 { data.log.removeLast(data.log.count - 200) }
        let label = "\(p.wedge.name) \(t(p.swing.rawValue))"
        let was = Int((before ?? p.base).rounded())
        if apply && Double(was) != learned {
            showToast(f("loggedChange", label, "\(was)", "\(Int(learned))"))
        } else {
            showToast(f("logged", label))
        }
    }

    func undo(_ entry: LogEntry) {
        if entry.applied, let i = data.wedges.firstIndex(where: { $0.id == entry.wedgeId }),
           data.wedges[i][entry.swing] == entry.after {
            data.wedges[i][entry.swing] = entry.before
        }
        data.log.removeAll { $0.id == entry.id }
    }

    private func applyWatchLog(_ log: WatchLog) {
        guard let w = data.wedges.first(where: { $0.id == log.wedgeId }),
              let p = Engine(settings: data.settings, cond: log.cond).predict(w, log.swing) else { return }
        logShot(p, offset: log.offset, cond: log.cond)
    }

    func setUnit(_ u: Units) {
        guard u != data.settings.unit else { return }
        let f = u == .yd ? 1 / ModelConstants.yard : ModelConstants.yard
        func conv(_ v: Double?) -> Double? { v.map { ($0 * f).rounded() } }
        var d = data
        for i in d.wedges.indices {
            for s in Swing.allCases { d.wedges[i][s] = conv(d.wedges[i][s]) }
            d.wedges[i].roll = conv(d.wedges[i].roll)
        }
        d.cond.distance = (d.cond.distance * f).rounded()
        d.cond.elev = (d.cond.elev * f).rounded()
        d.range.shots = d.range.shots.map { ($0 * f).rounded() }
        // Lås vindenheten innan avståndet byts, så att vinden inte tolkas om (äldre data saknar egen vindenhet).
        d.settings.windUnit = d.settings.wind
        d.settings.unit = u
        data = d
    }

    /// Byter vindenhet och räknar om den inställda vindstyrkan.
    func setWindUnit(_ u: WindUnit) {
        let old = data.settings.wind
        guard u != old || data.settings.windUnit == nil else { return }
        var d = data
        d.cond.windSpeed = (d.cond.windSpeed * old.toMs / u.toMs).rounded()
        d.settings.windUnit = u
        data = d
    }

    func addWedge() {
        let id = (data.wedges.map(\.id).max() ?? 0) + 1
        data.wedges.append(Wedge(id: id, name: t("newWedge"), loft: 56, on: true, half: nil, tq: nil, full: nil, roll: 2))
    }

    func fillEstimates() {
        for i in data.wedges.indices {
            guard let full = data.wedges[i].full else { continue }
            if data.wedges[i].tq == nil { data.wedges[i].tq = (full * ModelConstants.estimate(.tq)).rounded() }
            if data.wedges[i].half == nil { data.wedges[i].half = (full * ModelConstants.estimate(.half)).rounded() }
        }
        showToast(t("saved"))
    }

    func exportJSON() -> String {
        let e = WebExport(unit: data.settings.unit, refTemp: data.settings.refTemp, refAlt: data.settings.refAlt, wedges: data.wedges)
        guard let raw = try? JSONEncoder().encode(e) else { return "" }
        return String(decoding: raw, as: UTF8.self)
    }

    @discardableResult
    func importJSON(_ s: String) -> Bool {
        guard let raw = s.data(using: .utf8), let e = try? JSONDecoder().decode(WebExport.self, from: raw),
              !e.wedges.isEmpty else { return false }
        if let u = e.unit {
            data.settings.windUnit = data.settings.wind
            data.settings.unit = u
        }
        if let t = e.refTemp { data.settings.refTemp = t }
        if let a = e.refAlt { data.settings.refAlt = a }
        data.wedges = e.wedges
        return true
    }

    func reset() {
        let lang = data.settings.lang
        var d = AppData()
        d.settings.lang = lang
        data = d
    }

    func saveRange() {
        guard data.range.shots.count >= 3,
              let v = engine.normalizedRangeValue(data.range.shots),
              let i = data.wedges.firstIndex(where: { $0.id == data.range.wedgeId }) else { return }
        data.wedges[i][data.range.swing] = v
        data.range.shots = []
        showToast(t("saved"))
    }

    // MARK: Väder

    @MainActor
    func fetchWeather() async {
        weather = .loading
        do {
            let loc = try await LocationService.shared.currentLocation()
            let wx = try await WeatherService.fetch(location: loc)
            weather = .loaded(wx)
            data.weather = wx
            data.cond.temp = wx.temp.rounded()
            data.cond.windSpeed = wx.speed(in: data.settings.wind).rounded()
            data.cond.alt = (wx.altitude / 10).rounded() * 10
        } catch {
            weather = .failed
        }
    }

    var currentWeather: Weather? {
        if case .loaded(let w) = weather { return w }
        // Väder hämtat tidigare under rundan (t.ex. innan appen startades om).
        if let w = data.weather, !w.isStale { return w }
        return nil
    }
}
