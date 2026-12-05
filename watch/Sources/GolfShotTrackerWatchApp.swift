import SwiftUI
import CoreLocation

@main
struct GolfShotTrackerWatchApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

private struct GreenPoint {
    let front: CLLocationCoordinate2D
    let center: CLLocationCoordinate2D
    let back: CLLocationCoordinate2D
}

private let juradoGreens: [Int: GreenPoint] = [
    1: .init(front: .init(latitude: -34.68139722, longitude: -58.45983889), center: .init(latitude: -34.68125556, longitude: -58.45982778), back: .init(latitude: -34.68114167, longitude: -58.45985278)),
    2: .init(front: .init(latitude: -34.67803056, longitude: -58.46234167), center: .init(latitude: -34.67785833, longitude: -58.46235), back: .init(latitude: -34.67771667, longitude: -58.46231667)),
    3: .init(front: .init(latitude: -34.68129444, longitude: -58.46030278), center: .init(latitude: -34.681425, longitude: -58.460275), back: .init(latitude: -34.68154722, longitude: -58.46027222)),
    4: .init(front: .init(latitude: -34.67831111, longitude: -58.461025), center: .init(latitude: -34.678175, longitude: -58.46108889), back: .init(latitude: -34.67806111, longitude: -58.46116389)),
    5: .init(front: .init(latitude: -34.67728333, longitude: -58.46243056), center: .init(latitude: -34.67717222, longitude: -58.46255833), back: .init(latitude: -34.67708056, longitude: -58.46265833)),
    6: .init(front: .init(latitude: -34.67938333, longitude: -58.4588), center: .init(latitude: -34.67947778, longitude: -58.45869167), back: .init(latitude: -34.67956111, longitude: -58.45855556)),
    7: .init(front: .init(latitude: -34.67936389, longitude: -58.4595), center: .init(latitude: -34.67925278, longitude: -58.4596), back: .init(latitude: -34.679175, longitude: -58.45971389)),
    8: .init(front: .init(latitude: -34.68149722, longitude: -58.45800556), center: .init(latitude: -34.68154444, longitude: -58.45790556), back: .init(latitude: -34.68158333, longitude: -58.457825)),
    9: .init(front: .init(latitude: -34.68191944, longitude: -58.45554444), center: .init(latitude: -34.68198611, longitude: -58.45539444), back: .init(latitude: -34.68201111, longitude: -58.45524167)),
    10: .init(front: .init(latitude: -34.68010278, longitude: -58.45802222), center: .init(latitude: -34.68004444, longitude: -58.458125), back: .init(latitude: -34.67999444, longitude: -58.45823056)),
    11: .init(front: .init(latitude: -34.67664444, longitude: -58.46212222), center: .init(latitude: -34.67658333, longitude: -58.46221944), back: .init(latitude: -34.67655556, longitude: -58.46235)),
    12: .init(front: .init(latitude: -34.67673611, longitude: -58.46106944), center: .init(latitude: -34.67680278, longitude: -58.46095833), back: .init(latitude: -34.67687222, longitude: -58.46086111)),
    13: .init(front: .init(latitude: -34.67881389, longitude: -58.45805278), center: .init(latitude: -34.67890556, longitude: -58.45796944), back: .init(latitude: -34.67899167, longitude: -58.45789167)),
    14: .init(front: .init(latitude: -34.67661111, longitude: -58.45925), center: .init(latitude: -34.67650833, longitude: -58.459275), back: .init(latitude: -34.67641667, longitude: -58.45929722)),
    15: .init(front: .init(latitude: -34.67857222, longitude: -58.45714722), center: .init(latitude: -34.67869722, longitude: -58.45718056), back: .init(latitude: -34.67881389, longitude: -58.45723611)),
    16: .init(front: .init(latitude: -34.67699722, longitude: -58.4557), center: .init(latitude: -34.67691667, longitude: -58.455625), back: .init(latitude: -34.67684722, longitude: -58.45554444)),
    17: .init(front: .init(latitude: -34.67942222, longitude: -58.45730278), center: .init(latitude: -34.679475, longitude: -58.45741944), back: .init(latitude: -34.67955, longitude: -58.45745833)),
    18: .init(front: .init(latitude: -34.68106111, longitude: -58.45460556), center: .init(latitude: -34.68110278, longitude: -58.45452222), back: .init(latitude: -34.68115278, longitude: -58.45444722))
]

private final class GPSManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var location: CLLocation?
    @Published var accuracy: CLLocationAccuracy?
    @Published var message = "GPS apagado"

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = 3
    }

    func start() {
        guard CLLocationManager.locationServicesEnabled() else {
            message = "Activá Localización"
            return
        }
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            manager.startUpdatingLocation()
            message = "Buscando GPS…"
        case .denied, .restricted:
            message = "Ubicación no permitida"
        @unknown default:
            message = "Estado GPS desconocido"
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if manager.authorizationStatus == .authorizedAlways || manager.authorizationStatus == .authorizedWhenInUse {
            manager.startUpdatingLocation()
            message = "Buscando GPS…"
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        DispatchQueue.main.async {
            self.location = latest
            self.accuracy = latest.horizontalAccuracy
            self.message = latest.horizontalAccuracy <= 25
                ? "GPS activo · ±\(Int(latest.horizontalAccuracy)) m"
                : "Buscando mejor precisión · ±\(Int(latest.horizontalAccuracy)) m"
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        DispatchQueue.main.async { self.message = "No se pudo obtener GPS" }
    }
}

private struct SavedShot: Codable, Identifiable {
    let id: UUID
    let hole: Int
    let club: String
    let centerYards: Int?
    let date: Date
}

struct ContentView: View {
    @StateObject private var gps = GPSManager()
    @State private var hole = 1
    @State private var selectedClub = "Driver"
    @State private var shots: [SavedShot] = UserDefaults.standard.loadShots()
    @State private var showSaved = false

    private let clubs = ["Driver", "Madera", "Híbrido 3", "Hierro 5", "Hierro 6", "Hierro 7", "Hierro 8", "Hierro 9", "Pitching Wedge", "A Wedge", "52°", "56°", "60°", "Putter", "Otro"]

    private var distances: (Int?, Int?, Int?) {
        guard let position = gps.location, let green = juradoGreens[hole],
              position.horizontalAccuracy <= 25 else { return (nil, nil, nil) }
        let current = position.coordinate
        func yards(to point: CLLocationCoordinate2D) -> Int {
            Int((CLLocation(latitude: current.latitude, longitude: current.longitude)
                .distance(from: CLLocation(latitude: point.latitude, longitude: point.longitude)) * 1.0936133).rounded())
        }
        return (yards(to: green.front), yards(to: green.center), yards(to: green.back))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 7) {
                Text("GOLF SHOTS")
                    .font(.system(.headline, design: .rounded))
                    .padding(.top, 2)

                HStack(spacing: 8) {
                    Button { hole = max(1, hole - 1) } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .bold))
                            .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.bordered)
                    .disabled(hole == 1)

                    Spacer(minLength: 0)
                    Text("HOYO \(hole)")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .monospacedDigit()
                    Spacer(minLength: 0)

                    Button { hole = min(18, hole + 1) } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .bold))
                            .frame(width: 30, height: 30)
                    }
                    .buttonStyle(.bordered)
                    .disabled(hole == 18)
                }

                HStack(spacing: 3) {
                    distanceTile("FRENTE", value: distances.0, prominent: false)
                    distanceTile("CENTRO", value: distances.1, prominent: true)
                    distanceTile("FONDO", value: distances.2, prominent: false)
                }
                .padding(.vertical, 2)

                Text(gps.message)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Button {
                    gps.start()
                } label: {
                    Label("Activar GPS", systemImage: "location.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)

                Menu {
                    ForEach(clubs, id: \.self) { club in
                        Button(club) { selectedClub = club }
                    }
                } label: {
                    HStack {
                        Text("Palo")
                        Spacer()
                        Text(selectedClub).bold()
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .font(.system(size: 12))
                    .padding(.horizontal, 9)
                    .frame(maxWidth: .infinity, minHeight: 29)
                    .background(Color.gray.opacity(0.22))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                Button {
                    let shot = SavedShot(id: UUID(), hole: hole, club: selectedClub, centerYards: distances.1, date: Date())
                    shots.append(shot)
                    UserDefaults.standard.saveShots(shots)
                    showSaved = true
                } label: {
                    Label("REGISTRAR GOLPE", systemImage: "plus.circle.fill")
                        .font(.system(size: 12, weight: .bold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .controlSize(.regular)

                HStack(spacing: 4) {
                    Text("\(shots.filter { $0.hole == hole }.count) golpes en este hoyo")
                    if showSaved {
                        Text("· Guardado")
                            .foregroundStyle(.green)
                    }
                }
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            .padding(.horizontal, 5)
            .padding(.bottom, 5)
        }
    }

    private func distanceTile(_ title: String, value: Int?, prominent: Bool) -> some View {
        VStack(spacing: 2) {
            Text(value.map { "\($0)" } ?? "—")
                .font(.system(size: prominent ? 23 : 20, weight: .bold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(title)
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .background(prominent ? Color.green.opacity(0.18) : Color.gray.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}

private extension UserDefaults {
    func loadShots() -> [SavedShot] {
        guard let data = data(forKey: "watchShots"),
              let decoded = try? JSONDecoder().decode([SavedShot].self, from: data) else { return [] }
        return decoded
    }

    func saveShots(_ shots: [SavedShot]) {
        guard let data = try? JSONEncoder().encode(shots) else { return }
        set(data, forKey: "watchShots")
    }
}
