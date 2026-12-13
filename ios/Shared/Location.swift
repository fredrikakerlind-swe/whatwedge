import Foundation
import CoreLocation

/// Används av både telefonen och klockan.
// MARK: - Plats och kompass

final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = LocationService()

    /// Enhetens riktning mot geografisk nord (grader), nil om okänd.
    @Published var heading: Double?
    /// Osäkerhet i grader (lägre är bättre), nil om okänd.
    @Published var headingAccuracy: Double?

    private let manager = CLLocationManager()
    private var wantsHeading = false
    private var pending: CheckedContinuation<CLLocation, Error>?

    enum LocationError: Error { case denied, unavailable }

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        #if os(iOS)
        manager.headingFilter = 1
        #endif
    }

    @MainActor
    func currentLocation() async throws -> CLLocation {
        if let l = manager.location, abs(l.timestamp.timeIntervalSinceNow) < 600 { return l }
        return try await withCheckedThrowingContinuation { c in
            pending?.resume(throwing: LocationError.unavailable)
            pending = c
            switch manager.authorizationStatus {
            case .notDetermined: manager.requestWhenInUseAuthorization()
            case .denied, .restricted: finish(.failure(LocationError.denied))
            default: manager.requestLocation()
            }
        }
    }

    private func finish(_ r: Result<CLLocation, Error>) {
        guard let c = pending else { return }
        pending = nil
        c.resume(with: r)
    }

    var headingAvailable: Bool { CLLocationManager.headingAvailable() }

    func startHeading() {
        heading = nil
        headingAccuracy = nil
        wantsHeading = true
        if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() }
        beginHeadingUpdates()
    }

    func stopHeading() {
        wantsHeading = false
        manager.stopUpdatingHeading()
        #if os(watchOS)
        manager.stopUpdatingLocation()
        #endif
    }

    private func beginHeadingUpdates() {
        manager.startUpdatingHeading()
        #if os(watchOS)
        // Klockan levererar kompassriktning pålitligare (och med geografisk nord) när platsen också uppdateras.
        manager.startUpdatingLocation()
        #endif
    }

    // MARK: CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            // Starta om kompassen om den begärdes innan användaren hunnit svara på frågan om plats.
            if wantsHeading { beginHeadingUpdates() }
            if pending != nil { manager.requestLocation() }
        case .denied, .restricted:
            finish(.failure(LocationError.denied))
        default: break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let l = locations.last { finish(.success(l)) }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finish(.failure(error))
    }

    func locationManager(_ manager: CLLocationManager, didUpdateHeading h: CLHeading) {
        heading = h.trueHeading >= 0 ? h.trueHeading : h.magneticHeading
        headingAccuracy = h.headingAccuracy >= 0 ? h.headingAccuracy : nil
    }

    #if os(iOS)
    func locationManagerShouldDisplayHeadingCalibration(_ manager: CLLocationManager) -> Bool { true }
    #endif
}

// MARK: - Väder (Open-Meteo, ingen API-nyckel)

enum WeatherService {
    private struct Response: Decodable {
        struct Current: Decodable {
            let temperature_2m: Double
            let wind_speed_10m: Double
            let wind_direction_10m: Double
            let wind_gusts_10m: Double?
        }
        let elevation: Double?
        let current: Current
    }

    static func fetch(location: CLLocation) async throws -> Weather {
        let lat = String(format: "%.3f", location.coordinate.latitude)
        let lon = String(format: "%.3f", location.coordinate.longitude)
        let url = URL(string: "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)&current=temperature_2m,wind_speed_10m,wind_direction_10m,wind_gusts_10m&wind_speed_unit=ms")!
        let (raw, _) = try await URLSession.shared.data(from: url)
        let r = try JSONDecoder().decode(Response.self, from: raw)
        // GPS-höjden om den är rimligt säker, annars terrängens höjd från Open-Meteo.
        let alt = location.verticalAccuracy > 0 && location.verticalAccuracy < 50 ? location.altitude : (r.elevation ?? 0)
        return Weather(temp: r.current.temperature_2m, speed: r.current.wind_speed_10m, gust: r.current.wind_gusts_10m,
                       direction: r.current.wind_direction_10m, altitude: alt, time: Date())
    }
}
