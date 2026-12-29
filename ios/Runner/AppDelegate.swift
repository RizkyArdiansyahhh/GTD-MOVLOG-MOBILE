import CoreLocation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, CLLocationManagerDelegate {
  private let locationChannelName = "com.gtd.movlog/location"
  private lazy var locationManager: CLLocationManager = {
    let manager = CLLocationManager()
    manager.delegate = self
    manager.desiredAccuracy = kCLLocationAccuracyBest
    return manager
  }()
  private var pendingResult: FlutterResult?
  private var timeoutWorkItem: DispatchWorkItem?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: locationChannelName,
        binaryMessenger: controller.binaryMessenger
      )
      channel.setMethodCallHandler { [weak self] call, result in
        guard let self = self else { return }
        if call.method == "getCurrentLocation" {
          self.handleGetCurrentLocation(result: result)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func handleGetCurrentLocation(result: @escaping FlutterResult) {
    if let existing = pendingResult {
      existing(["error": "Permintaan lokasi sebelumnya dibatalkan."])
      pendingResult = nil
    }
    timeoutWorkItem?.cancel()

    let status: CLAuthorizationStatus
    if #available(iOS 14.0, *) {
      status = locationManager.authorizationStatus
    } else {
      status = CLLocationManager.authorizationStatus()
    }

    switch status {
    case .notDetermined:
      pendingResult = result
      locationManager.requestWhenInUseAuthorization()
    case .restricted, .denied:
      result(["error": "Izin akses lokasi ditolak. Aktifkan di Pengaturan iOS."])
    case .authorizedWhenInUse, .authorizedAlways:
      requestFreshLocation(result: result)
    @unknown default:
      result(["error": "Status izin lokasi tidak diketahui."])
    }
  }

  private func requestFreshLocation(result: @escaping FlutterResult) {
    if let cached = locationManager.location,
       abs(cached.timestamp.timeIntervalSinceNow) < 120 {
      result([
        "latitude": cached.coordinate.latitude,
        "longitude": cached.coordinate.longitude,
      ])
      return
    }

    pendingResult = result
    let workItem = DispatchWorkItem { [weak self] in
      guard let self = self, let pending = self.pendingResult else { return }
      self.pendingResult = nil
      if let fallback = self.locationManager.location {
        pending([
          "latitude": fallback.coordinate.latitude,
          "longitude": fallback.coordinate.longitude,
        ])
      } else {
        pending(["error": "Sinyal lokasi GPS belum ditemukan. Coba lagi."])
      }
    }
    timeoutWorkItem = workItem
    DispatchQueue.main.asyncAfter(deadline: .now() + 8.0, execute: workItem)
    locationManager.requestLocation()
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    guard let pending = pendingResult else { return }
    let status: CLAuthorizationStatus
    if #available(iOS 14.0, *) {
      status = manager.authorizationStatus
    } else {
      status = CLLocationManager.authorizationStatus()
    }

    if status == .authorizedWhenInUse || status == .authorizedAlways {
      pendingResult = nil
      requestFreshLocation(result: pending)
    } else if status == .denied || status == .restricted {
      pendingResult = nil
      timeoutWorkItem?.cancel()
      pending(["error": "Izin akses lokasi ditolak. Aktifkan di Pengaturan iOS."])
    }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard let location = locations.last, let pending = pendingResult else { return }
    pendingResult = nil
    timeoutWorkItem?.cancel()
    pending([
      "latitude": location.coordinate.latitude,
      "longitude": location.coordinate.longitude,
    ])
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    guard let pending = pendingResult else { return }
    pendingResult = nil
    timeoutWorkItem?.cancel()
    if let fallback = manager.location {
      pending([
        "latitude": fallback.coordinate.latitude,
        "longitude": fallback.coordinate.longitude,
      ])
    } else {
      pending(["error": "Gagal mengambil lokasi GPS: \(error.localizedDescription)"])
    }
  }
}
