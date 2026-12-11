import Cocoa
import CoreLocation
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}

/// Geolocator's macOS permission check uses a deprecated Core Location call that
/// stays "denied" after System Settings has already allowed the app.
class MacLocationAuth: NSObject, CLLocationManagerDelegate {
  static let shared = MacLocationAuth()
  private let manager = CLLocationManager()
  private var pending: FlutterResult?

  func register(messenger: FlutterBinaryMessenger) {
    manager.delegate = self
    let channel = FlutterMethodChannel(name: "avarex/macos_location", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(false)
        return
      }
      switch call.method {
      case "granted":
        result(self.isGranted(self.manager.authorizationStatus))
      case "request":
        self.request(result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func request(_ result: @escaping FlutterResult) {
    if pending != nil {
      result(false)
      return
    }
    manager.delegate = self
    let status = manager.authorizationStatus
    if status == .notDetermined {
      pending = result
      manager.requestAlwaysAuthorization()
      return
    }
    result(isGranted(status))
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    finish(manager.authorizationStatus)
  }

  func locationManager(_ manager: CLLocationManager, didChangeAuthorization status: CLAuthorizationStatus) {
    finish(status)
  }

  private func finish(_ status: CLAuthorizationStatus) {
    guard status != .notDetermined, let pending else {
      return
    }
    self.pending = nil
    pending(isGranted(status))
  }

  private func isGranted(_ status: CLAuthorizationStatus) -> Bool {
    switch status.rawValue {
    case CLAuthorizationStatus.authorizedAlways.rawValue, 4:
      return true
    default:
      return false
    }
  }
}
