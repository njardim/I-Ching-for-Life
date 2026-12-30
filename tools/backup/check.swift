// Checks the cipher of the iOS app with the example that Android must open too.
//
//     cd tools/backup
//     swiftc ../../app/ios/Runner/BackupCipher.swift check.swift -o check && ./check
//
// swiftc needs the top-level code in a file named main.swift, so this has an
// entry point instead.
import Foundation

@main
struct Check {
  static func main() throws {
    let file = try Data(contentsOf: URL(fileURLWithPath: "example.iching"))
    let content = try Data(contentsOf: URL(fileURLWithPath: "example.json"))
    let header = file.prefix(40)
    let sealed = file.dropFirst(40)
    func cipher(_ passphrase: String) -> BackupCipher {
      BackupCipher(
        passphrase: passphrase, salt: header[12..<28],
        iterations: header[8..<12].reduce(0) { $0 << 8 | UInt32($1) }, nonce: header[28..<40],
        header: header)
    }
    let passphrase = "a montanha não tem pressa"
    // The same letters, with the accents apart.
    let apart = passphrase.decomposedStringWithCanonicalMapping
    var damaged = Data(sealed)
    damaged[3] ^= 1
    let checks = [
      ("opens the example", try cipher(passphrase).open(sealed) == content),
      ("makes the example", try cipher(passphrase).seal(content) == sealed),
      ("takes accents written apart", try cipher(apart).open(sealed) == content),
      ("refuses another passphrase", try cipher("a montanha").open(sealed) == nil),
      ("refuses a damaged file", try cipher(passphrase).open(damaged) == nil),
      ("gives random bytes", BackupCipher.random(28).count == 28 && BackupCipher.random(28) != BackupCipher.random(28)),
    ]
    for (name, passed) in checks { print(passed ? "ok  " : "FAIL", name) }
    if !checks.allSatisfy({ $0.1 }) { exit(1) }
  }
}
