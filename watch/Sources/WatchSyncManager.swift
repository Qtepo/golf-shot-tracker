import Foundation
import WatchConnectivity

final class WatchSyncManager: NSObject, WCSessionDelegate {
    static let shared = WatchSyncManager()

    private override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func sendShot(_ shot: SavedShot) {
        guard WCSession.isSupported() else { return }
        let payload: [String: Any] = [
            "id": shot.id.uuidString,
            "hole": shot.hole,
            "club": shot.club,
            "lie": shot.lie ?? "",
            "distance": shot.shotYards ?? 0,
            "unit": shot.unit ?? "Yardas",
            "centerYards": shot.centerYards ?? -1,
            "date": shot.date.timeIntervalSince1970
        ]
        WCSession.default.transferUserInfo(payload)
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}
    func sessionReachabilityDidChange(_ session: WCSession) {}
}
