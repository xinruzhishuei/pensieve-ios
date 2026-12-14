import Foundation
import CoreLocation

/// 轻量定位：录音开始时取一次城市+区县，失败返回 nil，不阻塞主流程
final class LocationHelper: NSObject, CLLocationManagerDelegate {
    static let shared = LocationHelper()

    private let manager = CLLocationManager()
    private var completion: ((String?) -> Void)?
    private var timeout: Timer?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func requestPlace(completion: @escaping (String?) -> Void) {
        self.completion = completion
        let status = manager.authorizationStatus
        if status == .notDetermined {
            manager.requestWhenInUseAuthorization()
            // 授权回调里再发起定位
        } else if status == .authorizedWhenInUse || status == .authorizedAlways {
            manager.requestLocation()
        } else {
            completion(nil)
            self.completion = nil
        }
        timeout = Timer.scheduledTimer(withTimeInterval: 5, repeats: false) { [weak self] _ in
            self?.finish(nil)
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let s = manager.authorizationStatus
        if s == .authorizedWhenInUse || s == .authorizedAlways {
            manager.requestLocation()
        } else if s == .denied || s == .restricted {
            finish(nil)
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        CLGeocoder().reverseGeocodeLocation(loc) { [weak self] places, _ in
            guard let p = places?.first else { self?.finish(nil); return }
            var parts: [String] = []
            if let city = p.locality { parts.append(city) }
            else if let admin = p.administrativeArea { parts.append(admin) }
            if let district = p.subLocality { parts.append(district) }
            self?.finish(parts.isEmpty ? nil : parts.joined(separator: " · "))
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        finish(nil)
    }

    private func finish(_ place: String?) {
        timeout?.invalidate(); timeout = nil
        let c = completion
        completion = nil
        c?(place)
    }
}
