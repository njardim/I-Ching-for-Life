package com.cristallumnis.iching

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.os.Process
import android.os.SystemClock
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import kotlin.math.sqrt

/**
 * The only door to the native code of the app: settings, the folder of the journal, sharing, the
 * lock, backups, two sounds and the shake. The other side is `lib/device.dart`.
 */
class MainActivity : FlutterActivity() {
    private var sounds: Sounds? = null
    private var shakes: Shakes? = null
    private var sharing: Sharing? = null
    private val lock = Lock(this)
    private val files = Files(this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val sounds = Sounds(this).also { this.sounds = it }
        val shakes = Shakes(this).also { this.shakes = it }
        val sharing = Sharing(this).also { this.sharing = it }
        lock.hidePages(settings().getBoolean("lock", false))
        MethodChannel(messenger, "com.cristallumnis.iching/device").setMethodCallHandler { call, result ->
            when (call.method) {
                "loadSettings" -> result.success(settings().all)
                "saveSetting" -> {
                    save(call)
                    result.success(null)
                }
                // The system never copies this folder to a cloud or to another phone.
                "journalFolder" -> result.success(File(noBackupFilesDir, "journal").apply { mkdirs() }.path)
                "shareText" -> share(result) { sharing.text(call.arguments as String) }
                "shareImage" -> share(result) { sharing.image(call.arguments as ByteArray) }
                "askForOwner" -> lock.ask(call.arguments as String, result)
                "randomBytes" -> result.success(BackupCipher.random(call.arguments as Int))
                "seal" -> cipher(call, result) { seal(it) }
                "unseal" -> cipher(call, result) { open(it) }
                "keepFile" -> files.keep(call.argument("name")!!, call.argument("file")!!, result)
                "pickFile" -> files.pick(call.arguments as Int, result)
                "forgetShared" -> {
                    sharing.forget()
                    result.success(null)
                }
                // For the measures of the test versions.
                "startedAt" -> result.success(
                    System.currentTimeMillis() - SystemClock.elapsedRealtime() + Process.getStartElapsedRealtime(),
                )
                // Only iOS covers the app.
                "uncover" -> result.success(null)
                "play" -> {
                    sounds.play(call.arguments as String)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        EventChannel(messenger, "com.cristallumnis.iching/shakes").setStreamHandler(shakes)
        volumeControlStream = AudioManager.STREAM_MUSIC
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        sounds?.release()
        shakes?.onCancel(null)
        sharing?.release()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onResume() {
        super.onResume()
        shakes?.awake = true
        sharing?.returned()
    }

    override fun onPause() {
        shakes?.awake = false
        super.onPause()
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        files.answered(requestCode, resultCode, data?.data)
    }

    /** Only the kind of failure is said: a message could hold the name of a file. */
    private fun share(result: MethodChannel.Result, open: () -> Unit) =
        try {
            open()
            result.success(null)
        } catch (_: IOException) {
            result.error("share", null, null)
        } catch (_: ActivityNotFoundException) {
            result.error("share", null, null)
        }

    /** Away from the pages: the key alone takes a second or more. */
    private fun cipher(call: MethodCall, result: MethodChannel.Result, work: BackupCipher.(ByteArray) -> ByteArray?) {
        val cipher = BackupCipher(
            passphrase = call.argument("passphrase")!!,
            salt = call.argument("salt")!!,
            iterations = call.argument("iterations")!!,
            nonce = call.argument("nonce")!!,
            header = call.argument("header")!!,
        )
        val content = call.argument<ByteArray>("content")!!
        Thread {
            val answer = runCatching { cipher.work(content) }
            runOnUiThread {
                answer.fold({ result.success(it) }, { result.error("cipher", null, null) })
            }
        }.start()
    }

    private fun settings() = getSharedPreferences("settings", Context.MODE_PRIVATE)

    private fun save(call: MethodCall) {
        val key = call.argument<String>("key")!!
        val editor = settings().edit()
        when (val value = call.argument<Any>("value")) {
            is Boolean -> editor.putBoolean(key, value)
            is String -> editor.putString(key, value)
            else -> editor.remove(key)
        }
        editor.apply()
        if (key == "lock") lock.hidePages(call.argument<Any>("value") == true)
    }
}

/** Plays the sounds that Flutter packed as assets, unless the phone is silenced. */
private class Sounds(private val context: Context) {
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val loaded = mutableMapOf<String, Int>()
    private val ready = mutableSetOf<Int>()
    private val pool = SoundPool.Builder()
        .setMaxStreams(2)
        .setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build(),
        )
        .build()

    init {
        pool.setOnLoadCompleteListener { _, id, status -> if (status == 0) ready += id }
        for (sound in listOf("sounds/coins.wav", "sounds/brush.wav")) {
            val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(sound)
            loaded[sound] = context.assets.openFd(key).use { pool.load(it, 1) }
        }
    }

    fun play(sound: String) {
        if (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL) return
        val id = loaded[sound] ?: return
        if (id in ready) pool.play(id, 1f, 1f, 1, 0, 1f)
    }

    fun release() = pool.release()
}

/** Says when the phone is shaken, and uses the sensor only while somebody listens. */
private class Shakes(context: Context) : EventChannel.StreamHandler, SensorEventListener {
    private val manager = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var listener: EventChannel.EventSink? = null
    private var lastPeak = 0L
    private var lastShake = 0L

    /** Whether the app is in front. */
    var awake = false
        set(value) {
            field = value
            update()
        }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        listener = events
        update()
    }

    override fun onCancel(arguments: Any?) {
        listener = null
        update()
    }

    private fun update() {
        manager.unregisterListener(this)
        if (awake && listener != null) {
            manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)?.let {
                manager.registerListener(this, it, SensorManager.SENSOR_DELAY_GAME)
            }
        }
    }

    override fun onSensorChanged(event: SensorEvent) {
        val (x, y, z) = event.values
        val force = sqrt(x * x + y * y + z * z) / SensorManager.GRAVITY_EARTH
        if (force < PEAK) return
        val now = SystemClock.elapsedRealtime()
        // Two peaks, there and back: one alone is a phone put on a table.
        val sincePeak = now - lastPeak
        if (sincePeak < SAME_PEAK) return
        lastPeak = now
        if (sincePeak < THERE_AND_BACK && now - lastShake > REST) {
            lastShake = now
            listener?.success(null)
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    private companion object {
        /** In times the pull of the Earth. */
        const val PEAK = 2.1f

        // Milliseconds.
        const val SAME_PEAK = 90L
        const val THERE_AND_BACK = 600L
        const val REST = 900L
    }
}
