package com.cristallumnis.iching

import android.app.Activity
import android.app.KeyguardManager
import android.hardware.biometrics.BiometricManager.Authenticators.BIOMETRIC_WEAK
import android.hardware.biometrics.BiometricManager.Authenticators.DEVICE_CREDENTIAL
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.view.WindowManager.LayoutParams.FLAG_SECURE
import io.flutter.plugin.common.MethodChannel

/**
 * Asks whether the owner of the phone is there, and hides the pages from the list of open apps.
 * The answers are the names of `Owner` in `lib/device.dart`.
 */
internal class Lock(private val activity: Activity) {
    /** Before Android 13 this also stops the user's pictures of the screen: there is no other way. */
    fun hidePages(hide: Boolean) = when {
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU -> activity.setRecentsScreenshotEnabled(!hide)
        hide -> activity.window.addFlags(FLAG_SECURE)
        else -> activity.window.clearFlags(FLAG_SECURE)
    }

    fun ask(reason: String, result: MethodChannel.Result) {
        if (!activity.getSystemService(KeyguardManager::class.java).isDeviceSecure) return result.success("noCode")
        BiometricPrompt.Builder(activity)
            .setTitle(reason)
            .setAllowedAuthenticators(BIOMETRIC_WEAK or DEVICE_CREDENTIAL)
            // A face is enough: to open the app needs no second touch.
            .setConfirmationRequired(false)
            .build()
            .authenticate(
                CancellationSignal(),
                activity.mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(answer: BiometricPrompt.AuthenticationResult) =
                        result.success("here")

                    override fun onAuthenticationError(code: Int, message: CharSequence) = result.success(
                        if (code == BiometricPrompt.BIOMETRIC_ERROR_NO_DEVICE_CREDENTIAL) "noCode" else "notHere",
                    )
                },
            )
    }
}
