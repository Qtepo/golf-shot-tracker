import SwiftUI
import WatchConnectivity

struct ReceivedShot: Codable, Identifiable {
    let id: String
    let hole: Int
    let club: String
    let lie: String
    let distance: Int
    let unit: String
    let centerYards: Int
    let date: Date
}

final class ShotInbox: NSObject, ObservableObject, WCSessionDelegate {
    @Published private(set) var shots: [ReceivedShot] = []
    @Published private(set) var connectionText = "Preparando conexión con Apple Watch…"
    private let storageKey = "receivedWatchShotsV1"

    var totalShots: Int { shots.count }

    var holesRecorded: Int { Set(shots.map(\\.hole)).count }

    var shotsByHole: [(hole: Int, shots: [ReceivedShot])] {
        Dictionary(grouping: shots, by: \\.hole)
            .map { (hole: $0.key, shots: $0.value.sorted { $0.date < $1.date }) }
            .sorted { $0.hole < $1.hole }
    }

    var csvExport: String {
        var rows = ["fecha,hoyo,palo,lie,distancia,unidad,centro_green_yd"]
        let formatter = ISO8601DateFormatter()
        for shot in shots.sorted(by: { $0.date < $1.date }) {
            let fields = [
                formatter.string(from: shot.date),
                String(shot.hole),
                shot.club,
                shot.lie,
                String(shot.distance),
                shot.unit,
                shot.centerYards >= 0 ? String(shot.centerYards) : ""
            ]
            let escaped = fields.map { value -> String in
                let safe = value.replacingOccurrences(of: "\"", with: "\"\"")
                return "\"\\(safe)\""
            }
            rows.append(escaped.joined(separator: ","))
        }
        return rows.joined(separator: "\n")
    }

    override init() {
        super.init()
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let saved = try? JSONDecoder().decode([ReceivedShot].self, from: data) {
            shots = saved.sorted { $0.date > $1.date }
        }
        guard WCSession.isSupported() else {
            connectionText = "Este iPhone no admite WatchConnectivity"
            return
        }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        DispatchQueue.main.async {
            self.connectionText = error == nil ? "Conexión preparada · esperando golpes del reloj" : "No se pudo activar la conexión"
        }
    }

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let id = userInfo["id"] as? String,
              let hole = userInfo["hole"] as? Int,
              let club = userInfo["club"] as? String,
              let lie = userInfo["lie"] as? String,
              let distance = userInfo["distance"] as? Int,
              let unit = userInfo["unit"] as? String,
              let timestamp = userInfo["date"] as? Double else { return }
        let shot = ReceivedShot(
            id: id, hole: hole, club: club, lie: lie, distance: distance,
            unit: unit, centerYards: userInfo["centerYards"] as? Int ?? -1,
            date: Date(timeIntervalSince1970: timestamp)
        )
        DispatchQueue.main.async {
            guard !self.shots.contains(where: { $0.id == shot.id }) else { return }
            self.shots.insert(shot, at: 0)
            if let data = try? JSONEncoder().encode(self.shots) {
                UserDefaults.standard.set(data, forKey: self.storageKey)
            }
            self.connectionText = "Golpe recibido · \(Date().formatted(date: .omitted, time: .shortened))"
        }
    }

    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { WCSession.default.activate() }
    #endif
}

@main
struct GolfShotTrackeriPhoneApp: App {
    var body: some Scene {
        WindowGroup { ShotInboxView() }
    }
}

struct ShotInboxView: View {
    @StateObject private var inbox = ShotInbox()

    var body: some View {
        NavigationStack {
            Group {
                if inbox.shots.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "applewatch")
                            .font(.system(size: 42))
                            .foregroundStyle(.secondary)
                        Text("Todavía no hay golpes")
                            .font(.headline)
                        Text("Los golpes que registres en el Apple Watch aparecerán acá cuando se sincronicen.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding()
                } else {
                    List {
                        Section("Resumen de la ronda") {
                            HStack {
                                Label("Golpes registrados", systemImage: "figure.golf")
                                Spacer()
                                Text("\\(inbox.totalShots)")
                                    .fontWeight(.semibold)
                                    .monospacedDigit()
                            }
                            HStack {
                                Label("Hoyos con registros", systemImage: "flag")
                                Spacer()
                                Text("\\(inbox.holesRecorded)")
                                    .fontWeight(.semibold)
                                    .monospacedDigit()
                            }
                        }

                        ForEach(inbox.shotsByHole, id: \\.hole) { group in
                            Section("Hoyo \\(group.hole) · \\(group.shots.count) golpes") {
                                ForEach(group.shots) { shot in
                                    VStack(alignment: .leading, spacing: 5) {
                                        HStack {
                                            Text(shot.club).fontWeight(.semibold)
                                            Spacer()
                                            Text("\\(shot.distance) \\(shot.unit == "Yardas" ? "yd" : shot.unit.lowercased())")
                                                .monospacedDigit()
                                        }
                                        Text("\\(shot.lie) · \\(shot.date.formatted(date: .abbreviated, time: .shortened))")
                                            .font(.caption).foregroundStyle(.secondary)
                                        if shot.centerYards >= 0 {
                                            Text("Centro del green al registrar: \\(shot.centerYards) yd")
                                                .font(.caption2).foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Golf Shot Tracker")
            .toolbar {
                if !inbox.shots.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        ShareLink(item: inbox.csvExport) {
                            Label("Exportar CSV", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
            .safeAreaInset(edge: .top) {
                Text(inbox.connectionText)
                    .font(.caption).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity).padding(.vertical, 7)
                    .background(.bar)
            }
        }
    }
}
