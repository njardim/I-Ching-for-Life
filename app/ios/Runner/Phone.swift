import AVFoundation
import Flutter
import UIKit

/// The only native code of the app: settings, the folder of the journal,
/// sharing, two sounds and the shake. The other side is `lib/device.dart`. Only
/// saving a shared picture to the photos asks for a permission, and iOS does it.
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
        case "shareText":
          self?.share(call.arguments as? String, result)
        case "shareImage":
          let png = (call.arguments as? FlutterStandardTypedData)?.data
          self?.share(png.flatMap { UIImage(data: $0) }, result)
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

  /// Opens the share page of the system. A picture goes from memory to the app
  /// that the user chooses, so no file is left behind.
  private func share(_ item: Any?, _ result: FlutterResult) {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
    guard let item, let page = windows.first(where: { $0.isKeyWindow })?.rootViewController else {
      result(FlutterError(code: "share", message: nil, details: nil))
      return
    }
    let sheet = UIActivityViewController(activityItems: [item], applicationActivities: nil)
    // An iPad shows it as a bubble, which must have a place to come from.
    if let bubble = sheet.popoverPresentationController {
      bubble.sourceView = page.view
      bubble.sourceRect = CGRect(x: page.view.bounds.midX, y: page.view.bounds.midY, width: 0, height: 0)
      bubble.permittedArrowDirections = []
    }
    page.present(sheet, animated: true)
    result(nil)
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
