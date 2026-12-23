import MapKit
import SwiftUI

struct Mosque: Identifiable {
    let id = UUID()
    let item: MKMapItem
    let meters: Double
}

/// Mosques near the reader, from Apple Maps. Needs the internet.
struct MosquesView: View {
    @EnvironmentObject private var prayer: PrayerStore
    @StateObject private var finder = MosqueFinder()
    @State private var camera = MapCameraPosition.automatic
    @State private var chosen: UUID?
    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Map(position: $camera, selection: $chosen) {
                    UserAnnotation()
                    ForEach(finder.list) { Marker($0.item.name ?? tr("mosque"), systemImage: "moon.stars.fill", coordinate: $0.item.placemark.coordinate).tint(rgb(0x1FAE86)).tag($0.id) }
                }
                .mapStyle(.standard(pointsOfInterest: .excludingAll))
                .frame(height: 320).clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).stroke(.white.opacity(0.25), lineWidth: 1))
                if finder.denied { Text(tr("locationOff")).font(.subheadline).foregroundStyle(.white.opacity(0.8)).multilineTextAlignment(.center) }
                if finder.searching { ProgressView().padding() } else if finder.list.isEmpty {
                    VStack(spacing: 10) {
                        Text(tr(finder.failed ? "mosqueNet" : "noMosques")).foregroundStyle(.white.opacity(0.8)).multilineTextAlignment(.center)
                        Button(tr("tryAgain")) { finder.find(near: prayer.place) }.font(.headline)
                    }
                    .padding()
                } else {
                    card {
                        ForEach(Array(finder.list.enumerated()), id: \.element.id) { index, mosque in
                            if index > 0 { line }
                            Button { mosque.item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking]) } label: {
                                HStack(spacing: 12) {
                                    Tile(icon: "moon.stars.fill", color: mosque.id == chosen ? 0xE39A45 : 0x1FAE86)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(mosque.item.name ?? tr("mosque")).font(.headline).multilineTextAlignment(.leading)
                                        Text(say("\(num(max(1, Int(mosque.meters * 1.3 / 80)))) \(tr("minutesWalk"))")).font(.caption).foregroundStyle(.white.opacity(0.7))
                                    }
                                    Spacer()
                                    Text(distance(mosque.meters)).font(.subheadline.weight(.semibold)).foregroundStyle(Color.mintAccent)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Text(tr("mosqueSource")).font(.caption).foregroundStyle(.white.opacity(0.6)).multilineTextAlignment(.center)
            }
            .padding(16)
        }
        .studyScreen(tr("mosques"))
        .onAppear { finder.find(near: prayer.place) }
        .onReceive(finder.$center) { center in
            if let center { withAnimation { camera = .region(MKCoordinateRegion(center: center, latitudinalMeters: 2600, longitudinalMeters: 2600)) } }
        }
    }
    private func distance(_ meters: Double) -> String {
        if meters < 1000 { return say("\(num(Int((meters / 10).rounded()) * 10)) \(tr("meters"))") }
        let tenths = Int((meters / 100).rounded())
        return say("\(num(tenths / 10))\(Digits.areLatin ? "." : "٫")\(num(tenths % 10)) \(tr("km"))")
    }
}

final class MosqueFinder: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published var list: [Mosque] = []
    @Published var center: CLLocationCoordinate2D?
    @Published var searching = false
    @Published var failed = false
    @Published var denied = false
    private let manager = CLLocationManager()
    private var city: Place?

    func find(near place: Place?) {
        guard !searching else { return }
        city = place
        center = nil
        searching = true
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        if manager.authorizationStatus == .notDetermined { manager.requestWhenInUseAuthorization() } else { locate() }
    }
    private func locate() {
        switch manager.authorizationStatus {
        case .notDetermined: break
        case .denied, .restricted:
            denied = true
            useCity()
        default:
            denied = false
            manager.requestLocation()
            // Indoors it can take long, then the city is good enough
            DispatchQueue.main.asyncAfter(deadline: .now() + 7) { [weak self] in if let self, self.searching, self.center == nil { self.useCity() } }
        }
    }
    /// Without the place of the iPhone, the middle of the chosen city.
    private func useCity() {
        guard let city else { searching = false; failed = true; return }
        search(CLLocationCoordinate2D(latitude: city.lat, longitude: city.lng))
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) { if searching { locate() } }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard searching, center == nil, let here = locations.last?.coordinate else { return }
        search(here)
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) { if searching { useCity() } }

    private func search(_ here: CLLocationCoordinate2D) {
        center = here
        Task { @MainActor in
            let start = CLLocation(latitude: here.latitude, longitude: here.longitude)
            var found: [Mosque] = [], problem = false
            for word in ["mosque", "مسجد", "مزگەوت", "جامع"] {
                let request = MKLocalSearch.Request()
                request.naturalLanguageQuery = word
                request.resultTypes = .pointOfInterest
                request.region = MKCoordinateRegion(center: here, latitudinalMeters: 6000, longitudinalMeters: 6000)
                do {
                    for item in try await MKLocalSearch(request: request).start().mapItems {
                        let spot = CLLocation(latitude: item.placemark.coordinate.latitude, longitude: item.placemark.coordinate.longitude), meters = spot.distance(from: start)
                        let same = found.contains { $0.item.name == item.name && abs($0.meters - meters) < 60 }
                        if meters < 12_000 && !same { found.append(Mosque(item: item, meters: meters)) }
                    }
                } catch { if (error as? MKError)?.code != .placemarkNotFound { problem = true } }
            }
            list = Array(found.sorted { $0.meters < $1.meters }.prefix(20))
            failed = problem && list.isEmpty
            searching = false
        }
    }
}
