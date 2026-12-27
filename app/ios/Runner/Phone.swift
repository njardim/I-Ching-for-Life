import AVFoundation
import Flutter
import UIKit

/// The only native code of the app: settings, the folder of the journal, two
/// sounds and the shake. The other side is `lib/device.dart`. It needs no
/// permission.
final class Phone: NSObject, FlutterStreamHandler {
  private static let settingsKey = "settings"

  private var players: [String: AVAudioPlayer] = [:]
  private var observer: NSObjectProtocol?

  init(messenger: FlutterBinaryMessenger) {
    super.init()
    // "Ambient" keeps quiet when the phone is silenced and lets music go on.
    try? AVAudioSession.sharedInstance().setCategory(.ambient)
    FlutterMethodChannel(name: "com.cristallumnis.iching/device", binaryMessenger: messenger)
      .setMethodCallHandler { [weak self] call, result in
        switch call.method {
        case "loadSettings":
          result(UserDefaults.standard.dictionary(forKey: Phone.settingsKey) ?? [:])
        case "saveSetting":
          self?.save(call.arguments as? [String: Any] ?? [:])
          result(nil)
        case "journalFolder":
          do {
            result(try Phone.journalFolder().path)
          } catch {
            result(FlutterError(code: "folder", message: nil, details: nil))
          }
        case "play":
          self?.play(call.arguments as? String ?? "")
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    FlutterEventChannel(name: "com.cristallumnis.iching/shakes", binaryMessenger: messenger)
      .setStreamHandler(self)
  }

  private func save(_ setting: [String: Any]) {
    guard let key = setting["key"] as? String else { return }
    var settings = UserDefaults.standard.dictionary(forKey: Phone.settingsKey) ?? [:]
    switch setting["value"] {
    case let value as Bool: settings[key] = value
    case let value as String: settings[key] = value
    default: settings[key] = nil
    }
    UserDefaults.standard.set(settings, forKey: Phone.settingsKey)
  }

  /// A folder that iCloud and a computer never copy, and that cannot be read
  /// while the phone is locked. New files in it are protected like the folder.
  private static func journalFolder() throws -> URL {
    let files = FileManager.default
    let support = try files.url(
      for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
    var folder = support.appendingPathComponent("journal", isDirectory: true)
    try files.createDirectory(at: folder, withIntermediateDirectories: true)
    try files.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: folder.path)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    try folder.setResourceValues(values)
    return folder
  }

  private func play(_ sound: String) {
    if players[sound] == nil {
      let key = FlutterDartProject.lookupKey(forAsset: sound)
      guard let path = Bundle.main.path(forResource: key, ofType: nil) else { return }
      players[sound] = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
    }
    players[sound]?.currentTime = 0
    players[sound]?.play()
  }

  func onListen(
    withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    observer = NotificationCenter.default.addObserver(
      forName: .phoneWasShaken, object: nil, queue: .main
    ) { _ in events(nil) }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    if let observer { NotificationCenter.default.removeObserver(observer) }
    observer = nil
    return nil
  }
}

extension Notification.Name {
  static let phoneWasShaken = Notification.Name("phoneWasShaken")
}

extension UIWindow {
  /// Motion that no view handles ends here.
  open override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
    super.motionEnded(motion, with: event)
    if motion == .motionShake {
      NotificationCenter.default.post(name: .phoneWasShaken, object: nil)
    }
  }
}
