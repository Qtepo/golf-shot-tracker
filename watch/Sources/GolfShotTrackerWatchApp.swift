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

private enum ShotSelector: String, Identifiable {
    case unit, club, lie

    var id: String { rawValue }

    var title: String {
        switch self {
        case .unit: return "Unidad"
        case .club: return "Palo"
        case .lie: return "Lie"
        }
    }
}

private struct SavedShot: Codable, Identifiable {
    let id: UUID
    let hole: Int
    let club: String
    let lie: String?
    let shotYards: Int?
    let unit: String?
    let centerYards: Int?
    let date: Date
}

struct ContentView: View {
    @StateObject private var gps = GPSManager()
    @State private var hole = 1
    @State private var selectedClub = "Driver"
    @State private var selectedLie = "Salida"
    @State private var shotDistanceInput = ""
    @State private var selectedUnit = "Yardas"
    @State private var shots: [SavedShot] = UserDefaults.standard.loadShots()
    @State private var showSaved = false
    @State private var showDistanceKeypad = false
    @State private var activeSelector: ShotSelector?
    @State private var page = ProcessInfo.processInfo.arguments.contains("--preview-shot-entry") ? 1 : 0

    private let clubs = ["Driver", "Madera", "Híbrido 3", "Hierro 5", "Hierro 6", "Hierro 7", "Hierro 8", "Hierro 9", "Pitching Wedge", "A Wedge", "52°", "56°", "60°", "Putter", "Otro"]
    private let lies = ["Salida", "Fairway", "Rough", "Rough profundo", "Green", "Bunker", "Recuperación", "Penalidad"]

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
        TabView(selection: $page) {
            gpsPage
                .tag(0)
            shotEntryPage
                .tag(1)
        }
        .tabViewStyle(.page(indexDisplayMode: .automatic))
        .sheet(isPresented: $showDistanceKeypad) {
            distanceKeypad
        }
        .sheet(item: $activeSelector) { selector in
            NavigationStack {
                List(options(for: selector), id: \.self) { option in
                    Button {
                        setSelection(option, for: selector)
                        activeSelector = nil
                    } label: {
                        HStack {
                            Text(option)
                            Spacer()
                            if currentSelection(for: selector) == option {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                }
                .navigationTitle(selector.title)
            }
        }
    }

    private var gpsPage: some View {
        ScrollView {
            VStack(spacing: 3) {
                HStack(spacing: 12) {
                    Button { hole = max(1, hole - 1) } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 11, weight: .bold))
                            .frame(width: 23, height: 23)
                    }
                    .buttonStyle(.bordered)
                    .disabled(hole == 1)

                    Text("\(hole)")
                        .font(.system(size: 25, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .frame(minWidth: 28)
                        .contentTransition(.numericText())

                    Button { hole = min(18, hole + 1) } label: {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                            .frame(width: 23, height: 23)
                    }
                    .buttonStyle(.bordered)
                    .disabled(hole == 18)
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 1) {
                    distanceValue(distances.2, prominent: false)
                    distanceValue(distances.1, prominent: true)
                    distanceValue(distances.0, prominent: false)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 1)

                Button {
                    gps.start()
                } label: {
                    Label("Activar GPS", systemImage: "location.fill")
                        .font(.system(size: 10, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 20)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.mini)
                

                Text(gps.message)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.bottom, 8)
            }
            .padding(.horizontal, 5)
            .padding(.bottom, 5)
        }
    }

    private var shotEntryPage: some View {
        ScrollView {
            VStack(spacing: 2) {
                HStack {
                    Text("REGISTRAR GOLPE")
                        .font(.system(size: 10, weight: .bold))
                    Spacer()
                    Text("Hoyo \(hole)")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                }

                Button {
                    showDistanceKeypad = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Distancia")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                            Text(shotDistanceInput.isEmpty ? "Ingresar distancia" : shotDistanceInput)
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(.primary)
                        }
                        Spacer()
                        Text(unitAbbreviation)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Image(systemName: "keyboard")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .padding(.horizontal, 9)
                    .frame(maxWidth: .infinity, minHeight: 31)
                    .background(Color.gray.opacity(0.18))
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                }
                .buttonStyle(.plain)

                HStack(spacing: 5) {
                    compactSelector(selector: .unit, selection: $selectedUnit)
                    compactSelector(selector: .club, selection: $selectedClub)
                }

                compactSelector(selector: .lie, selection: $selectedLie)

                Button {
                    guard let value = Int(shotDistanceInput), value > 0, value <= 9999 else { return }
                    let shot = SavedShot(
                        id: UUID(),
                        hole: hole,
                        club: selectedClub,
                        lie: selectedLie,
                        shotYards: value,
                        unit: selectedUnit,
                        centerYards: distances.1,
                        date: Date()
                    )
                    shots.append(shot)
                    UserDefaults.standard.saveShots(shots)
                    shotDistanceInput = ""
                    selectedLie = "Fairway"
                    showSaved = true
                } label: {
                    Label("GUARDAR GOLPE", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 10, weight: .bold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.green)
                .controlSize(.mini)
                .disabled((Int(shotDistanceInput) ?? 0) <= 0 || (Int(shotDistanceInput) ?? 10000) > 9999)

                HStack(spacing: 4) {
                    Text("\(shots.filter { $0.hole == hole }.count) golpes en este hoyo")
                    if showSaved {
                        Text("· Guardado")
                            .foregroundStyle(.green)
                    }
                }
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            .padding(.horizontal, 5)
            .padding(.bottom, 1)
        }
    }

    private func compactSelector(selector: ShotSelector, selection: Binding<String>) -> some View {
        Button {
            activeSelector = selector
        } label: {
            VStack(spacing: 1) {
                Text(selector.title)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
                HStack(spacing: 3) {
                    Text(selection.wrappedValue)
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.55)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .bold))
                }
                .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 32)
            .background(Color.gray.opacity(0.22))
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
    }

    private func options(for selector: ShotSelector) -> [String] {
        switch selector {
        case .unit: return ["Yardas", "Pies", "Pasos"]
        case .club: return clubs
        case .lie: return lies
        }
    }

    private func currentSelection(for selector: ShotSelector) -> String {
        switch selector {
        case .unit: return selectedUnit
        case .club: return selectedClub
        case .lie: return selectedLie
        }
    }

    private func setSelection(_ value: String, for selector: ShotSelector) {
        switch selector {
        case .unit: selectedUnit = value
        case .club: selectedClub = value
        case .lie: selectedLie = value
        }
    }

    private var distanceKeypad: some View {
        VStack(spacing: 8) {
            Text("DISTANCIA · \(unitAbbreviation)")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)

            Text(shotDistanceInput.isEmpty ? "—" : shotDistanceInput)
                .font(.system(size: 25, weight: .bold, design: .rounded))
                .monospacedDigit()
                .frame(maxWidth: .infinity)
                .padding(.vertical, 2)

            VStack(spacing: 6) {
                keypadRow(["1", "2", "3"])
                keypadRow(["4", "5", "6"])
                keypadRow(["7", "8", "9"])
                HStack(spacing: 6) {
                    keypadButton("⌫") {
                        if !shotDistanceInput.isEmpty { shotDistanceInput.removeLast() }
                    }
                    keypadButton("0") { appendDigit("0") }
                    keypadButton("✓", prominent: true) { showDistanceKeypad = false }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
    }

    private func keypadRow(_ digits: [String]) -> some View {
        HStack(spacing: 6) {
            ForEach(digits, id: \.self) { digit in
                keypadButton(digit) { appendDigit(digit) }
            }
        }
    }

    private func keypadButton(_ title: String, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .frame(maxWidth: .infinity, minHeight: 31)
        }
        .buttonStyle(.borderedProminent)
        .tint(prominent ? .green : .gray.opacity(0.35))
    }

    private func appendDigit(_ digit: String) {
        guard shotDistanceInput.count < 4 else { return }
        let candidate = shotDistanceInput + digit
        if let value = Int(candidate), value <= 9999 {
            shotDistanceInput = candidate
        }
    }

    private var unitAbbreviation: String {
        switch selectedUnit {
        case "Pies": return "pies"
        case "Pasos": return "pasos"
        default: return "yd"
        }
    }

    private func distanceValue(_ value: Int?, prominent: Bool) -> some View {
        Text(value.map { "\($0)" } ?? "—")
            .font(.system(size: prominent ? 18 : 15, weight: prominent ? .bold : .medium, design: .rounded))
            .monospacedDigit()
            .minimumScaleFactor(0.7)
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 1)
            .background(prominent ? Color.green.opacity(0.18) : Color.clear)
            .clipShape(RoundedRectangle(cornerRadius: 5))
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
