import CommonCrypto
import CryptoKit
import Foundation

/// The cipher of a backup, by the cryptography of the phone. `BackupCipher.kt` must do
/// exactly the same, and `docs/backup-format.md` says what that is.
struct BackupCipher {
  let passphrase: String
  let salt: Data
  let iterations: UInt32
  let nonce: Data
  let header: Data

  /// AES-256-GCM: the content that nobody else can read, and a tag of 16 bytes
  /// that proves it whole.
  func seal(_ content: Data) throws -> Data {
    let box = try AES.GCM.seal(
      content, using: key(), nonce: AES.GCM.Nonce(data: nonce), authenticating: header)
    return box.ciphertext + box.tag
  }

  /// The content again, or nil with another passphrase or if one byte has
  /// changed.
  func open(_ sealed: Data) throws -> Data? {
    let box = try AES.GCM.SealedBox(
      nonce: AES.GCM.Nonce(data: nonce), ciphertext: sealed.dropLast(16), tag: sealed.suffix(16))
    do {
      return try AES.GCM.open(box, using: key(), authenticating: header)
    } catch CryptoKitError.authenticationFailure {
      return nil
    }
  }

  /// PBKDF2 with HMAC-SHA256. The passphrase is in NFC, so that "ã" is one
  /// letter whatever keyboard wrote it, and in UTF-8.
  private func key() throws -> SymmetricKey {
    let letters = Array(passphrase.precomposedStringWithCanonicalMapping.utf8CString)
    var key = [UInt8](repeating: 0, count: 32)
    let status = CCKeyDerivationPBKDF(
      CCPBKDFAlgorithm(kCCPBKDF2),
      letters, letters.count - 1,  // Without the zero that ends it.
      Array(salt), salt.count,
      CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), iterations,
      &key, key.count)
    guard status == Int32(kCCSuccess) else { throw CipherError.key }
    return SymmetricKey(data: key)
  }

  enum CipherError: Error { case key }

  /// Bytes from the secure source of the phone.
  static func random(_ length: Int) -> Data {
    Data((0..<length).map { _ in UInt8.random(in: .min ... .max) })
  }
}
