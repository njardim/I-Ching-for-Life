import Flutter
import UIKit
import UniformTypeIdentifiers

/// Puts a file where the user chooses, on the page of the system, and reads one
/// that they choose there. The app sees that one file and nothing else.
///
/// The page may show the clouds that the user has. iOS or the app of the cloud
/// does the rest: this one has no network.
final class Files: NSObject, UIDocumentPickerDelegate {
  /// What to do with the answer of the page that is open.
  private var waiting: ((URL?) -> Void)?

  /// Answers whether the user chose a place for `file`.
  func keep(_ name: String, _ file: Data, on page: UIViewController, _ result: @escaping FlutterResult) {
    let folder = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    let copy = folder.appendingPathComponent(name)
    do {
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
      try file.write(to: copy, options: .completeFileProtection)
    } catch {
      try? FileManager.default.removeItem(at: folder)
      return result(Files.failure("files"))
    }
    open(UIDocumentPickerViewController(forExporting: [copy], asCopy: true), on: page) { place in
      try? FileManager.default.removeItem(at: folder)
      result(place != nil)
    }
  }

  /// Answers with the file that the user chose, or nil. One of more than `most`
  /// bytes fails.
  func pick(_ most: Int, on page: UIViewController, _ result: @escaping FlutterResult) {
    // iOS gives a copy of the file, which is deleted here.
    open(UIDocumentPickerViewController(forOpeningContentTypes: [.data], asCopy: true), on: page) { copy in
      guard let copy else { return result(nil) }
      DispatchQueue.global(qos: .userInitiated).async {
        let answer: Any
        do {
          let size = try copy.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
          if size > most {
            answer = Files.failure("large")
          } else {
            answer = FlutterStandardTypedData(bytes: try Data(contentsOf: copy))
          }
        } catch {
          answer = Files.failure("files")
        }
        try? FileManager.default.removeItem(at: copy)
        DispatchQueue.main.async { result(answer) }
      }
    }
  }

  private func open(
    _ picker: UIDocumentPickerViewController, on page: UIViewController,
    then: @escaping (URL?) -> Void
  ) {
    waiting = then
    picker.delegate = self
    page.present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    answer(urls.first)
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    answer(nil)
  }

  private func answer(_ place: URL?) {
    waiting?(place)
    waiting = nil
  }

  /// Only the kind of failure is said: a message could hold the name of a file.
  private static func failure(_ code: String) -> FlutterError {
    FlutterError(code: code, message: nil, details: nil)
  }
}
