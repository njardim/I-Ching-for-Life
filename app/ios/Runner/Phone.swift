import AVFoundation
import Flutter
import LocalAuthentication
import UIKit

/// The only native code of the app: settings, the folder of the journal,
/// sharing, the lock, backups, two sounds and the shake. The other side is
/// `lib/device.dart`. iOS itself asks the user before the first use of the face
/// and before it saves a shared picture to the photos.
final class Phone: NSObject, FlutterStreamHandler {
  private static let settingsKey = "settings"

  private var players: [String: AVAudioPlayer] = [:]
  private var observer: NSObjectProtocol?
  private var cover: UIView?
  private let files = Files()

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
        case "askForOwner":
          Phone.askForOwner(call.arguments as? String ?? "", result)
        case "randomBytes":
          result(FlutterStandardTypedData(bytes: BackupCipher.random(call.arguments as? Int ?? 0)))
        case "seal":
          Phone.cipher(call, result) { try $0.seal($1) }
        case "unseal":
          Phone.cipher(call, result) { try $0.open($1) }
        case "keepFile":
          let asked = call.arguments as? [String: Any]
          guard let name = asked?["name"] as? String,
            let file = asked?["file"] as? FlutterStandardTypedData, let page = Phone.page
          else { return result(FlutterError(code: "files", message: nil, details: nil)) }
          self?.files.keep(name, file.data, on: page, result)
        case "pickFile":
          guard let most = call.arguments as? Int, let page = Phone.page
          else { return result(FlutterError(code: "files", message: nil, details: nil)) }
          self?.files.pick(most, on: page, result)
        case "forgetEverything":
          UserDefaults.standard.removeObject(forKey: Phone.settingsKey)
          result(nil)
        case "uncover":
          self?.cover?.removeFromSuperview()
          self?.cover = nil
          result(nil)
        case "play":
          self?.play(call.arguments as? String ?? "")
          result(nil)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    FlutterEventChannel(name: "com.cristallumnis.iching/shakes", binaryMessenger: messenger)
      .setStreamHandler(self)
    // Before iOS takes the picture for the list of open apps.
    NotificationCenter.default.addObserver(
      forName: UIScene.willDeactivateNotification, object: nil, queue: nil
    ) { [weak self] note in self?.hidePages(of: note.object as? UIWindowScene) }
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
    guard let item, let page = Phone.page else {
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

  /// Where the pages of the system open.
  private static var page: UIViewController? {
    UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }?.rootViewController
  }

  /// Away from the pages: the key alone takes a moment.
  private static func cipher(
    _ call: FlutterMethodCall, _ result: @escaping FlutterResult,
    _ work: @escaping (BackupCipher, Data) throws -> Data?
  ) {
    let asked = call.arguments as? [String: Any]
    func bytes(_ key: String) -> Data? { (asked?[key] as? FlutterStandardTypedData)?.data }
    guard let passphrase = asked?["passphrase"] as? String, let salt = bytes("salt"),
      let iterations = asked?["iterations"] as? Int, let nonce = bytes("nonce"),
      let header = bytes("header"), let content = bytes("content")
    else { return result(FlutterError(code: "cipher", message: nil, details: nil)) }
    let cipher = BackupCipher(
      passphrase: passphrase, salt: salt, iterations: UInt32(iterations), nonce: nonce, header: header)
    DispatchQueue.global(qos: .userInitiated).async {
      let answer: Any?
      do {
        answer = try work(cipher, content).map { FlutterStandardTypedData(bytes: $0) }
      } catch {
        answer = FlutterError(code: "cipher", message: nil, details: nil)
      }
      DispatchQueue.main.async { result(answer) }
    }
  }

  /// Asks for the face, the finger or the code of the phone. The answers are the
  /// names of `Owner` in `lib/device.dart`.
  private static func askForOwner(_ reason: String, _ result: @escaping FlutterResult) {
    let lock = LAContext()
    var problem: NSError?
    guard lock.canEvaluatePolicy(.deviceOwnerAuthentication, error: &problem) else {
      result(problem?.code == LAError.Code.passcodeNotSet.rawValue ? "noCode" : "notHere")
      return
    }
    lock.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { here, _ in
      DispatchQueue.main.async { result(here ? "here" : "notHere") }
    }
  }

  /// Puts the first page of the app, which is only paper, over everything. The
  /// Dart side takes it away when it has drawn what may be seen.
  private func hidePages(of scene: UIWindowScene?) {
    let settings = UserDefaults.standard.dictionary(forKey: Phone.settingsKey)
    guard settings?["lock"] as? Bool == true, cover == nil,
      let window = scene?.windows.first(where: { $0.isKeyWindow }) ?? scene?.windows.first,
      let paper = UIStoryboard(name: "LaunchScreen", bundle: nil).instantiateInitialViewController()?.view
    else { return }
    paper.frame = window.bounds
    paper.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    window.addSubview(paper)
    cover = paper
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
