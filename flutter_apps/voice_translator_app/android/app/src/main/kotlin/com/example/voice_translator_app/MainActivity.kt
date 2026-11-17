package com.example.voice_translator_app

import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.media.ToneGenerator
import android.os.Build
import android.speech.tts.TextToSpeech
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale
import kotlin.concurrent.thread
import kotlin.math.PI
import kotlin.math.sin

class MainActivity : FlutterActivity(), TextToSpeech.OnInitListener {
    private var ringtonePlayer: MediaPlayer? = null
    private var fallbackRingThread: Thread? = null
    @Volatile
    private var isRingtoneRunning = false
    private var activeToneGenerator: ToneGenerator? = null
    private var tts: TextToSpeech? = null
    private var ttsReady = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        tts = TextToSpeech(applicationContext, this)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "voice_translator_app/ringtone"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    startRingtone()
                    result.success(null)
                }
                "stop" -> {
                    stopRingtone()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "voice_translator_app/call_audio"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "ringingBeep" -> {
                    playTone(ToneGenerator.TONE_SUP_RINGTONE, 950)
                    result.success(null)
                }
                "connected" -> {
                    stopTones()
                    playTone(ToneGenerator.TONE_PROP_ACK, 260)
                    result.success(null)
                }
                "stopTone" -> {
                    stopTones()
                    result.success(null)
                }
                "speakText" -> {
                    val text = call.argument<String>("text") ?: ""
                    val lang = call.argument<String>("lang") ?: "en-US"
                    val pitch = (call.argument<Double>("pitch") ?: 1.0).toFloat().coerceIn(0.4f, 2.0f)
                    val rate = (call.argument<Double>("rate") ?: 1.0).toFloat().coerceIn(0.5f, 1.8f)
                    speakTts(text, lang, pitch, rate)
                    result.success(null)
                }
                "stopSpeaking" -> {
                    tts?.stop()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onInit(status: Int) {
        ttsReady = (status == TextToSpeech.SUCCESS)
        if (ttsReady) {
            tts?.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
            )
        }
    }

    override fun onStop() {
        stopRingtone()
        stopTones()
        super.onStop()
    }

    override fun onDestroy() {
        stopRingtone()
        stopTones()
        tts?.stop()
        tts?.shutdown()
        super.onDestroy()
    }

    private fun speakTts(text: String, langCode: String, pitch: Float, rate: Float) {
        if (!ttsReady || text.isBlank()) return
        val locale = Locale.forLanguageTag(langCode.replace('_', '-'))
        tts?.language = locale
        tts?.setPitch(pitch)
        tts?.setSpeechRate(rate)
        tts?.speak(text, TextToSpeech.QUEUE_FLUSH, null, "skayhigh_tts_${System.currentTimeMillis()}")
    }

    private fun startRingtone() {
        stopRingtone()
        isRingtoneRunning = true

        val ringtoneUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)

        if (ringtoneUri != null) {
            val player = MediaPlayer()
            try {
                player.setDataSource(applicationContext, ringtoneUri)
                player.setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                player.isLooping = true
                player.setVolume(1.0f, 1.0f)
                player.prepare()
                player.start()
                ringtonePlayer = player
                return
            } catch (_: Exception) {
                try {
                    player.release()
                } catch (_: Exception) {}
            }
        }

        // Synthesized repeating chime fallback for emulators / devices without ringtone URI
        fallbackRingThread = thread(start = true, isDaemon = true) {
            playSynthesizedRingLoop()
        }
    }

    private fun playSynthesizedRingLoop() {
        val sampleRate = 16000
        val ringSamples = ShortArray(sampleRate)
        for (i in ringSamples.indices) {
            val t = i.toDouble() / sampleRate
            val freq = if (t < 0.45) 659.25 else 830.61
            val s = 0.42 * sin(2.0 * PI * freq * t) + 0.25 * sin(2.0 * PI * freq * 1.5 * t)
            ringSamples[i] = (s * 32767.0).toInt().coerceIn(-32768, 32767).toShort()
        }

        while (isRingtoneRunning) {
            var track: AudioTrack? = null
            try {
                val minBuf = AudioTrack.getMinBufferSize(
                    sampleRate,
                    AudioFormat.CHANNEL_OUT_MONO,
                    AudioFormat.ENCODING_PCM_16BIT
                )
                track = AudioTrack.Builder()
                    .setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    .setAudioFormat(
                        AudioFormat.Builder()
                            .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                            .setSampleRate(sampleRate)
                            .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                            .build()
                    )
                    .setBufferSizeInBytes(maxOf(minBuf, ringSamples.size * 2))
                    .setTransferMode(AudioTrack.MODE_STATIC)
                    .build()
                track.write(ringSamples, 0, ringSamples.size)
                track.play()
                Thread.sleep(1050)
            } catch (_: Exception) {
                break
            } finally {
                try {
                    track?.stop()
                    track?.release()
                } catch (_: Exception) {}
            }
            if (isRingtoneRunning) {
                try {
                    Thread.sleep(900)
                } catch (_: InterruptedException) {
                    break
                }
            }
        }
    }

    private fun stopRingtone() {
        isRingtoneRunning = false
        fallbackRingThread?.interrupt()
        fallbackRingThread = null
        ringtonePlayer?.run {
            try {
                if (isPlaying) stop()
                release()
            } catch (_: Exception) {}
        }
        ringtonePlayer = null
    }

    private fun stopTones() {
        try {
            activeToneGenerator?.stopTone()
            activeToneGenerator?.release()
        } catch (_: Exception) {}
        activeToneGenerator = null
    }

    private fun playTone(toneType: Int, durationMs: Int) {
        stopTones()
        try {
            val toneGenerator = ToneGenerator(AudioManager.STREAM_MUSIC, 92)
            activeToneGenerator = toneGenerator
            toneGenerator.startTone(toneType, durationMs)
            window.decorView.postDelayed({
                if (activeToneGenerator === toneGenerator) {
                    try {
                        toneGenerator.release()
                    } catch (_: Exception) {}
                    activeToneGenerator = null
                }
            }, durationMs + 140L)
        } catch (_: Exception) {}
    }
}
