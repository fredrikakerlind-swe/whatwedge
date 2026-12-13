import Foundation
import WatchConnectivity

// MARK: - Klockan

final class PhoneSession: NSObject, WCSessionDelegate {
    static let shared = PhoneSession()
    var onWatchLog: ((WatchLog) -> Void)?

    func activate() {
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    /// Skickar senaste bagen och förhållandena till klockan (senaste vinner).
    func send(_ data: AppData) {
        guard WCSession.isSupported() else { return }
        let s = WCSession.default
        guard s.activationState == .activated, s.isPaired, s.isWatchAppInstalled else { return }
        var d = data
        d.log = []      // klockan behöver inte loggen
        if let raw = try? JSONEncoder().encode(d) {
            try? s.updateApplicationContext(["data": raw])
        }
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { WCSession.default.activate() }

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let raw = userInfo["log"] as? Data, let log = try? JSONDecoder().decode(WatchLog.self, from: raw) else { return }
        DispatchQueue.main.async { self.onWatchLog?(log) }
    }
}
