package com.cristallumnis.iching

import java.security.SecureRandom
import java.text.Normalizer
import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

/**
 * The cipher of a backup, by the cryptography of the phone. `ios/Runner/BackupCipher.swift` must do
 * exactly the same, and `docs/backup-format.md` says what that is.
 */
internal class BackupCipher(
    private val passphrase: String,
    private val salt: ByteArray,
    private val iterations: Int,
    private val nonce: ByteArray,
    private val header: ByteArray,
) {
    /** AES-256-GCM: the content that nobody else can read, and a tag of 16 bytes that proves it whole. */
    fun seal(content: ByteArray): ByteArray = cipher(Cipher.ENCRYPT_MODE).doFinal(content)

    /** The content again, or null with another passphrase or if one byte has changed. */
    fun open(sealed: ByteArray): ByteArray? =
        try {
            cipher(Cipher.DECRYPT_MODE).doFinal(sealed)
        } catch (_: AEADBadTagException) {
            null
        }

    private fun cipher(mode: Int) = Cipher.getInstance("AES/GCM/NoPadding").apply {
        init(mode, SecretKeySpec(key(), "AES"), GCMParameterSpec(TAG_BITS, nonce))
        updateAAD(header)
    }

    /**
     * PBKDF2 with HMAC-SHA256. The passphrase is in NFC, so that "ã" is one letter whatever keyboard
     * wrote it. Android turns it into UTF-8.
     */
    private fun key(): ByteArray {
        val letters = Normalizer.normalize(passphrase, Normalizer.Form.NFC).toCharArray()
        return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
            .generateSecret(PBEKeySpec(letters, salt, iterations, KEY_BITS))
            .encoded
    }

    companion object {
        private const val KEY_BITS = 256
        private const val TAG_BITS = 128

        fun random(length: Int) = ByteArray(length).also { SecureRandom().nextBytes(it) }
    }
}
