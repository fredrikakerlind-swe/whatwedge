import SwiftUI
import WatchConnectivity

@main
struct WhatWedgeWatchApp: App {
    @StateObject private var store = WatchStore()

    var body: some Scene {
        WindowGroup {
            NavigationStack { WatchMainView() }
                .environmentObject(store)
                .tint(Theme.accent)
        }
    }
}

/// Klockans data: bag och inställningar kommer från telefonen, avstånd/vind/läge kan ändras här.
final class WatchStore: NSObject, ObservableObject, WCSessionDelegate {
    enum WeatherFetch: Equatable { case idle, loading, failed }

    @Published var data: AppData
    @Published var weatherFetch: WeatherFetch = .idle
    private let key = "whatwedge.watch"
    private var lastPhoneCond: Conditions? {
        get { UserDefaults.standard.data(forKey: "whatwedge.phoneCond").flatMap { try? JSONDecoder().decode(Conditions.self, from: $0) } }
        set { UserDefaults.standard.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: "whatwedge.phoneCond") }
    }

    override init() {
        if let raw = UserDefaults.standard.data(forKey: key), let d = try? JSONDecoder().decode(AppData.self, from: raw) {
            data = d
        } else {
            data = AppData()
        }
        super.init()
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
    }

    var engine: Engine { Engine(settings: data.settings, cond: data.cond) }
    func t(_ k: String) -> String { Strings.t(k, data.settings.lang) }

    func save() {
        if let raw = try? JSONEncoder().encode(data) { UserDefaults.standard.set(raw, forKey: key) }
    }

    private func apply(_ context: [String: Any]) {
        guard let raw = context["data"] as? Data, let d = try? JSONDecoder().decode(AppData.self, from: raw) else { return }
        DispatchQueue.main.async {
            // Bag och inställningar följer alltid telefonen. Förhållandena tas bara över när de
            // faktiskt ändrats på telefonen, så att ett avstånd valt på klockan inte skrivs över.
            let phoneCondChanged = d.cond != self.lastPhoneCond
            self.lastPhoneCond = d.cond
            var merged = self.data
            merged.settings = d.settings
            merged.wedges = d.wedges
            if phoneCondChanged { merged.cond = d.cond }
            // Senaste vädret vinner, oavsett om det hämtades på telefonen eller klockan.
            if let w = d.weather, w.time > (merged.weather?.time ?? .distantPast) { merged.weather = w }
            self.data = merged
            self.save()
        }
    }

    // MARK: Väder och kompass

    /// Hämtar vädret från klockan själv (via telefonens nät, wifi eller mobilnät).
    @MainActor
    func fetchWeather() async {
        weatherFetch = .loading
        do {
            let loc = try await LocationService.shared.currentLocation()
            let wx = try await WeatherService.fetch(location: loc)
            data.weather = wx
            data.cond.temp = wx.temp.rounded()
            data.cond.windSpeed = wx.speed(in: data.settings.unit).rounded()
            data.cond.alt = (wx.altitude / 10).rounded() * 10
            save()
            weatherFetch = .idle
        } catch {
            weatherFetch = .failed
        }
    }

    /// Vinden relativt riktningen klockan pekar (mot flaggan), från det hämtade vädret.
    func useWind(heading: Double) {
        guard let wx = data.weather else { return }
        data.cond.windAngle = Weather.relativeAngle(wind: wx.direction, heading: heading)
        data.cond.sideKnown = true
        data.cond.windSpeed = wx.speed(in: data.settings.unit).rounded()
        save()
    }

    /// Kort vädertext, t.ex. "6 m/s från SV · kl 09:12".
    var weatherSummary: String? {
        guard let wx = data.weather else { return nil }
        let speed = "\(Int(wx.speed(in: data.settings.unit).rounded()))"
        return Strings.f("wxShort", data.settings.lang, speed, engine.windUnit,
                         Weather.compassPoint(wx.direction, data.settings.lang),
                         wx.time.formatted(date: .omitted, time: .shortened))
    }

    /// Skickar slaget till telefonen som räknar om grundvärdet och sparar i loggen.
    func log(_ p: Prediction, offset: Double) {
        let log = WatchLog(wedgeId: p.wedge.id, swing: p.swing, offset: offset, cond: data.cond)
        // Uppdatera även klockans kopia direkt så att nästa förslag stämmer.
        if data.settings.learn, let i = data.wedges.firstIndex(where: { $0.id == p.wedge.id }) {
            data.wedges[i][p.swing] = engine.learnedBase(p, offset: offset)
            save()
        }
        guard WCSession.isSupported(), let raw = try? JSONEncoder().encode(log) else { return }
        WCSession.default.transferUserInfo(["log": raw])
    }

    // MARK: WCSessionDelegate
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        if activationState == .activated { apply(session.receivedApplicationContext) }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        apply(applicationContext)
    }
}
