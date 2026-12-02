package com.recordsportal.student_portal_app

import android.Manifest
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.media.MediaPlayer
import android.net.Uri
import android.net.wifi.WifiManager
import android.nfc.NdefMessage
import android.nfc.NdefRecord
import android.nfc.NfcAdapter
import android.nfc.Tag
import android.nfc.tech.Ndef
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.charset.Charset
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL_NAME = "com.recordsportal.app/device_bridge"
        private const val REQ_CAMERA_PERMISSION = 4102

        private val URI_PREFIX_MAP = arrayOf(
            "",
            "http://www.",
            "https://www.",
            "http://",
            "https://",
            "tel:",
            "mailto:",
            "ftp://anonymous:anonymous@",
            "ftp://ftp.",
            "ftps://",
            "sftp://",
            "smb://",
            "nfs://",
            "ftp://",
            "dav://",
            "news:",
            "telnet://",
            "imap:",
            "rtsp://",
            "urn:",
            "pop:",
            "sip:",
            "sips:",
            "tftp:",
            "btspp://",
            "btl2cap://",
            "btgoep://",
            "tcpobex://",
            "irdaobex://",
            "file://",
            "urn:epc:id:",
            "urn:epc:tag:",
            "urn:epc:pat:",
            "urn:epc:raw:",
            "urn:epc:",
            "urn:nfc:"
        )
    }

    private var methodChannel: MethodChannel? = null
    private var pendingCameraResult: MethodChannel.Result? = null
    private var nfcReaderWanted: Boolean = false
    private var nfcReaderAttached: Boolean = false
    private val sfxExecutor = Executors.newFixedThreadPool(8)
    private val bgmRadioExecutor = Executors.newSingleThreadExecutor()
    private val sfxLastPlayedAtMs = java.util.concurrent.ConcurrentHashMap<Int, Long>()
    private val activeSfxTracks = AtomicInteger(0)
    @Volatile private var radioMediaPlayer: MediaPlayer? = null
    private val radioStreamToken = AtomicInteger(0)
    @Volatile private var bgmAudioTrack: AudioTrack? = null
    private val bgmSessionToken = AtomicLong(0L)
    @Volatile private var bgmWantedPlaying: Boolean = false
    @Volatile private var bgmVolume: Float = 0.72f
    @Volatile private var wifiMulticastLock: WifiManager.MulticastLock? = null

    private val nfcReaderCallback = NfcAdapter.ReaderCallback { tag ->
        if (tag != null && nfcReaderWanted) {
            handleDiscoveredTag(tag)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
        methodChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getHardwareStatus" -> {
                    result.success(getHardwareStatusMap())
                }
                "requestCameraPermission" -> {
                    if (isCameraGranted()) {
                        result.success(true)
                    } else {
                        pendingCameraResult?.success(false)
                        pendingCameraResult = result
                        requestPermissions(
                            arrayOf(Manifest.permission.CAMERA),
                            REQ_CAMERA_PERMISSION
                        )
                    }
                }
                "setNfcReaderActive" -> {
                    val active = call.argument<Boolean>("active") ?: false
                    nfcReaderWanted = active
                    if (active) {
                        enableNfcReaderIfPossible()
                    } else {
                        disableNfcReader()
                    }
                    result.success(getHardwareStatusMap())
                }
                "openNfcSettings" -> {
                    result.success(launchNfcSettings())
                }
                "openAppSettings" -> {
                    result.success(launchAppDetailsSettings())
                }
                "saveTextToDownloads" -> {
                    val fileName = call.argument<String>("fileName") ?: "Reviewer_Outline.txt"
                    val content = call.argument<String>("content") ?: ""
                    try {
                        val savedInfo = savePlainTextToDownloads(fileName, content)
                        result.success(savedInfo)
                    } catch (e: Throwable) {
                        result.error("SAVE_FAILED", e.message ?: "Unable to save text file", null)
                    }
                }
                "saveBytesToDownloads" -> {
                    val fileName = call.argument<String>("fileName") ?: "MIS_QR_Pass.png"
                    val mimeType = call.argument<String>("mimeType") ?: "image/png"
                    val bytes = call.argument<ByteArray>("bytes")
                    if (bytes == null || bytes.isEmpty()) {
                        result.error("INVALID_ARGS", "File bytes cannot be empty", null)
                    } else {
                        try {
                            val savedInfo = saveBinaryFileToDownloads(fileName, mimeType, bytes)
                            result.success(savedInfo)
                        } catch (e: Throwable) {
                            result.error("SAVE_FAILED", e.message ?: "Unable to save file", null)
                        }
                    }
                }
                "playWavBytes" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val volume = (call.argument<Double>("volume") ?: 0.85).toFloat().coerceIn(0f, 1f)
                    if (bytes != null && bytes.size > 44) {
                        playNativePcmWav(bytes, volume)
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                "startLoopingBgmWav" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val volume = (call.argument<Double>("volume") ?: 0.72).toFloat().coerceIn(0f, 1f)
                    if (bytes != null && bytes.size > 44) {
                        startNativeLoopingBgmWav(bytes, volume)
                        result.success(true)
                    } else {
                        result.success(false)
                    }
                }
                "setBgmVolume" -> {
                    val volume = (call.argument<Double>("volume") ?: 0.72).toFloat().coerceIn(0f, 1f)
                    setNativeBgmVolume(volume)
                    result.success(true)
                }
                "stopLoopingBgm" -> {
                    stopNativeLoopingBgm()
                    result.success(true)
                }
                "setRadioStream" -> {
                    val url = call.argument<String>("url") ?: ""
                    val fallbacks = call.argument<List<String>>("fallbackUrls") ?: emptyList()
                    val playing = call.argument<Boolean>("playing") ?: false
                    setNativeRadioStream(url, fallbacks, playing)
                    result.success(true)
                }
                "stopRadioStream" -> {
                    stopNativeRadioStream()
                    result.success(true)
                }
                "setWifiMulticastLock" -> {
                    val acquire = call.argument<Boolean>("acquire") ?: false
                    result.success(setNativeWifiMulticastLock(acquire))
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        stopNativeLoopingBgm()
        stopNativeRadioStream()
        setNativeWifiMulticastLock(false)
        try {
            sfxExecutor.shutdownNow()
        } catch (_: Throwable) {
        }
        try {
            bgmRadioExecutor.shutdownNow()
        } catch (_: Throwable) {
        }
        super.onDestroy()
    }

    @Synchronized
    private fun setNativeWifiMulticastLock(acquire: Boolean): Boolean {
        return try {
            if (acquire) {
                val wifiManager = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
                    ?: return false
                val lock = wifiMulticastLock ?: wifiManager
                    .createMulticastLock("mis_shs_lobby_lan_multicast")
                    .apply { setReferenceCounted(false) }
                    .also { wifiMulticastLock = it }
                if (!lock.isHeld) {
                    lock.acquire()
                }
                lock.isHeld
            } else {
                val existing = wifiMulticastLock
                wifiMulticastLock = null
                if (existing != null && existing.isHeld) {
                    existing.release()
                }
                true
            }
        } catch (_: Throwable) {
            false
        }
    }

    private fun readWavSampleRate(wavBytes: ByteArray): Int {
        if (wavBytes.size < 28) return 22050
        val b0 = wavBytes[24].toInt() and 0xFF
        val b1 = (wavBytes[25].toInt() and 0xFF) shl 8
        val b2 = (wavBytes[26].toInt() and 0xFF) shl 16
        val b3 = (wavBytes[27].toInt() and 0xFF) shl 24
        val rate = b0 or b1 or b2 or b3
        return rate.coerceIn(8000, 48000)
    }

    private fun playNativePcmWav(wavBytes: ByteArray, volume: Float = 0.85f) {
        if (volume <= 0.005f) return
        // Prevent hitting Android's hardware AudioTrack ceiling during multi-hit bursts
        val nowMs = android.os.SystemClock.elapsedRealtime()
        val cueSig = wavBytes.size xor ((if (wavBytes.size > 60) wavBytes[52].toInt() else 0) shl 16)
        val prevMs = sfxLastPlayedAtMs[cueSig] ?: 0L
        if (nowMs - prevMs < 35L) return
        if (activeSfxTracks.incrementAndGet() > 8) {
            activeSfxTracks.decrementAndGet()
            return
        }
        sfxLastPlayedAtMs[cueSig] = nowMs
        try {
            sfxExecutor.execute {
                var track: AudioTrack? = null
                try {
                    val pcmOffset = 44
                    val pcmLen = wavBytes.size - pcmOffset
                    if (pcmLen <= 0) return@execute

                    val sampleRate = readWavSampleRate(wavBytes)
                    val minBuf = AudioTrack.getMinBufferSize(
                        sampleRate,
                        AudioFormat.CHANNEL_OUT_MONO,
                        AudioFormat.ENCODING_PCM_16BIT
                    )
                    val bufSize = maxOf(pcmLen, minBuf.coerceAtLeast(1024))

                    val attrs = AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_GAME)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()

                    val format = AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(sampleRate)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build()

                    track = AudioTrack(
                        attrs,
                        format,
                        bufSize,
                        AudioTrack.MODE_STATIC,
                        android.media.AudioManager.AUDIO_SESSION_ID_GENERATE
                    )
                    val written = track.write(wavBytes, pcmOffset, pcmLen)
                    if (written > 0 && track.state == AudioTrack.STATE_INITIALIZED) {
                        track.setVolume(volume.coerceIn(0f, 1f))
                        track.play()
                        val durationMs = ((pcmLen / 2L) * 1000L / sampleRate) + 75L
                        Thread.sleep(durationMs.coerceIn(45L, 2200L))
                        try {
                            track.stop()
                        } catch (_: Throwable) {
                        }
                    }
                } catch (_: Throwable) {
                } finally {
                    try {
                        track?.release()
                    } catch (_: Throwable) {
                    }
                    activeSfxTracks.decrementAndGet()
                }
            }
        } catch (_: Throwable) {
            activeSfxTracks.decrementAndGet()
        }
    }

    @Synchronized
    private fun stopNativeLoopingBgm() {
        bgmSessionToken.incrementAndGet()
        bgmWantedPlaying = false
        val old = bgmAudioTrack
        bgmAudioTrack = null
        if (old != null) {
            try {
                bgmRadioExecutor.execute {
                    try {
                        old.stop()
                    } catch (_: Throwable) {
                    } finally {
                        try {
                            old.release()
                        } catch (_: Throwable) {
                        }
                    }
                }
            } catch (_: Throwable) {
                try {
                    old.release()
                } catch (_: Throwable) {
                }
            }
        }
    }

    @Synchronized
    private fun setNativeBgmVolume(volume: Float) {
        bgmVolume = volume.coerceIn(0f, 1f)
        try {
            bgmAudioTrack?.setVolume(bgmVolume)
        } catch (_: Throwable) {
        }
    }

    @Synchronized
    private fun startNativeLoopingBgmWav(wavBytes: ByteArray, volume: Float) {
        stopNativeLoopingBgm()
        val myToken = bgmSessionToken.incrementAndGet()
        bgmVolume = volume.coerceIn(0f, 1f)
        bgmWantedPlaying = true
        try {
            bgmRadioExecutor.execute {
                var track: AudioTrack? = null
                try {
                    val pcmOffset = 44
                    val pcmLen = wavBytes.size - pcmOffset
                    val totalFrames = pcmLen / 2
                    if (totalFrames <= 64 || !bgmWantedPlaying || bgmSessionToken.get() != myToken) {
                        return@execute
                    }

                    val sampleRate = readWavSampleRate(wavBytes)
                    val minBuf = AudioTrack.getMinBufferSize(
                        sampleRate,
                        AudioFormat.CHANNEL_OUT_MONO,
                        AudioFormat.ENCODING_PCM_16BIT
                    )
                    val bufSize = maxOf(pcmLen, minBuf.coerceAtLeast(2048))

                    val attrs = AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_GAME)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()

                    val format = AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(sampleRate)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build()

                    track = AudioTrack(
                        attrs,
                        format,
                        bufSize,
                        AudioTrack.MODE_STATIC,
                        android.media.AudioManager.AUDIO_SESSION_ID_GENERATE
                    )
                    val written = track.write(wavBytes, pcmOffset, pcmLen)
                    if (written > 0 &&
                        track.state == AudioTrack.STATE_INITIALIZED &&
                        bgmWantedPlaying &&
                        bgmSessionToken.get() == myToken
                    ) {
                        track.setLoopPoints(0, totalFrames, -1)
                        track.setVolume(bgmVolume)
                        track.play()
                        synchronized(this@MainActivity) {
                            if (bgmWantedPlaying && bgmSessionToken.get() == myToken) {
                                bgmAudioTrack = track
                                track = null
                            }
                        }
                    }
                } catch (_: Throwable) {
                } finally {
                    try {
                        track?.stop()
                    } catch (_: Throwable) {
                    }
                    try {
                        track?.release()
                    } catch (_: Throwable) {
                    }
                }
            }
        } catch (_: Throwable) {
        }
    }

    private fun stopNativeRadioStream() {
        radioStreamToken.incrementAndGet()
        val old = radioMediaPlayer
        radioMediaPlayer = null
        if (old != null) {
            try {
                bgmRadioExecutor.execute {
                    try {
                        if (old.isPlaying) {
                            old.stop()
                        }
                    } catch (_: Throwable) {
                    } finally {
                        try {
                            old.release()
                        } catch (_: Throwable) {
                        }
                    }
                }
            } catch (_: Throwable) {
                try {
                    old.release()
                } catch (_: Throwable) {
                }
            }
        }
    }

    private fun setNativeRadioStream(
        primaryUrl: String,
        fallbackUrls: List<String>,
        playing: Boolean
    ) {
        stopNativeRadioStream()
        if (!playing || primaryUrl.isBlank()) return

        val candidates = (listOf(primaryUrl) + fallbackUrls)
            .map { it.trim() }
            .filter { it.isNotEmpty() }
            .distinct()
        if (candidates.isEmpty()) return

        val token = radioStreamToken.incrementAndGet()
        tryRadioCandidate(candidates, 0, token)
    }

    private fun tryRadioCandidate(candidates: List<String>, index: Int, token: Int) {
        if (token != radioStreamToken.get() || index >= candidates.size) return
        val streamUrl = candidates[index]

        try {
            bgmRadioExecutor.execute {
                if (token != radioStreamToken.get()) return@execute
                var mp: MediaPlayer? = null
                try {
                    mp = MediaPlayer()
                    mp.setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                            .build()
                    )
                    mp.setOnPreparedListener { player ->
                        if (token == radioStreamToken.get()) {
                            try {
                                player.setVolume(0.85f, 0.85f)
                                player.start()
                                runOnUiThread {
                                    methodChannel?.invokeMethod(
                                        "onRadioStateChanged",
                                        mapOf("playing" to true, "url" to streamUrl)
                                    )
                                }
                            } catch (_: Throwable) {
                            }
                        } else {
                            try {
                                player.release()
                            } catch (_: Throwable) {
                            }
                        }
                    }
                    mp.setOnErrorListener { player, _, _ ->
                        try {
                            player.release()
                        } catch (_: Throwable) {
                        }
                        if (token == radioStreamToken.get() && index + 1 < candidates.size) {
                            tryRadioCandidate(candidates, index + 1, token)
                        }
                        true
                    }
                    mp.setDataSource(streamUrl)
                    radioMediaPlayer = mp
                    mp.prepareAsync()
                    mp = null // ownership transferred cleanly to radioMediaPlayer/callbacks
                } catch (_: Throwable) {
                    try {
                        mp?.release()
                    } catch (_: Throwable) {
                    }
                    if (token == radioStreamToken.get() && index + 1 < candidates.size) {
                        tryRadioCandidate(candidates, index + 1, token)
                    }
                }
            }
        } catch (_: Throwable) {
        }
    }

    override fun onResume() {
        super.onResume()
        if (nfcReaderWanted) {
            enableNfcReaderIfPossible()
        }
        if (bgmWantedPlaying) {
            try {
                bgmAudioTrack?.play()
            } catch (_: Throwable) {
            }
        }
        methodChannel?.invokeMethod("onHardwareStatusChanged", getHardwareStatusMap())
    }

    override fun onPause() {
        if (nfcReaderAttached) {
            disableNfcReader()
        }
        try {
            bgmAudioTrack?.pause()
        } catch (_: Throwable) {
        }
        super.onPause()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (!nfcReaderWanted) return
        val tag: Tag? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(NfcAdapter.EXTRA_TAG, Tag::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(NfcAdapter.EXTRA_TAG)
        }
        if (tag != null) {
            handleDiscoveredTag(tag)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_CAMERA_PERMISSION) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            val callback = pendingCameraResult
            pendingCameraResult = null
            callback?.success(granted)
            methodChannel?.invokeMethod("onHardwareStatusChanged", getHardwareStatusMap())
        }
    }

    private fun isCameraGranted(): Boolean {
        return checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
    }

    private fun getHardwareStatusMap(): Map<String, Any> {
        val adapter = NfcAdapter.getDefaultAdapter(this)
        return mapOf(
            "cameraGranted" to isCameraGranted(),
            "nfcSupported" to (adapter != null),
            "nfcEnabled" to (adapter?.isEnabled == true),
            "nfcReaderAttached" to nfcReaderAttached
        )
    }

    private fun enableNfcReaderIfPossible() {
        val adapter = NfcAdapter.getDefaultAdapter(this)
        if (adapter == null || !adapter.isEnabled) {
            nfcReaderAttached = false
            return
        }
        try {
            val flags = NfcAdapter.FLAG_READER_NFC_A or
                NfcAdapter.FLAG_READER_NFC_B or
                NfcAdapter.FLAG_READER_NFC_F or
                NfcAdapter.FLAG_READER_NFC_V or
                NfcAdapter.FLAG_READER_NFC_BARCODE or
                NfcAdapter.FLAG_READER_NO_PLATFORM_SOUNDS

            val extras = Bundle().apply {
                putInt(NfcAdapter.EXTRA_READER_PRESENCE_CHECK_DELAY, 250)
            }
            adapter.enableReaderMode(this, nfcReaderCallback, flags, extras)
            nfcReaderAttached = true
        } catch (_: Throwable) {
            nfcReaderAttached = false
        }
    }

    private fun disableNfcReader() {
        val adapter = NfcAdapter.getDefaultAdapter(this)
        try {
            adapter?.disableReaderMode(this)
        } catch (_: Throwable) {
        } finally {
            nfcReaderAttached = false
        }
    }

    private fun handleDiscoveredTag(tag: Tag) {
        val uidHex = tag.id?.joinToString(":") { b -> String.format("%02X", b) } ?: ""
        var ndefExtracted: String? = null

        try {
            val ndef = Ndef.get(tag)
            if (ndef != null) {
                var message: NdefMessage? = ndef.cachedNdefMessage
                if (message == null) {
                    try {
                        ndef.connect()
                        message = ndef.ndefMessage
                    } catch (_: Throwable) {
                    } finally {
                        try {
                            ndef.close()
                        } catch (_: Throwable) {
                        }
                    }
                }
                if (message != null) {
                    for (record in message.records) {
                        val decoded = decodeNdefRecord(record)
                        if (!decoded.isNullOrBlank()) {
                            ndefExtracted = decoded.trim()
                            break
                        }
                    }
                }
            }
        } catch (_: Throwable) {
        }

        val finalId = if (!ndefExtracted.isNullOrBlank()) ndefExtracted else uidHex
        if (finalId.isBlank()) return

        val payload = mapOf(
            "id" to finalId,
            "uid" to uidHex,
            "source" to if (!ndefExtracted.isNullOrBlank()) "NDEF" else "UID"
        )

        runOnUiThread {
            methodChannel?.invokeMethod("onNfcTagDiscovered", payload)
        }
    }

    private fun decodeNdefRecord(record: NdefRecord): String? {
        val payload = record.payload ?: return null
        if (payload.isEmpty()) return null

        // NFC Forum Well-Known Text ('T')
        if (record.tnf == NdefRecord.TNF_WELL_KNOWN &&
            record.type.contentEquals(NdefRecord.RTD_TEXT)
        ) {
            val status = payload[0].toInt() and 0xFF
            val langLen = status and 0x3F
            val start = 1 + langLen
            if (payload.size <= start) return null
            val charset: Charset = if ((status and 0x80) != 0) {
                Charsets.UTF_16
            } else {
                Charsets.UTF_8
            }
            return String(payload, start, payload.size - start, charset).trim()
        }

        // NFC Forum Well-Known URI ('U')
        if (record.tnf == NdefRecord.TNF_WELL_KNOWN &&
            record.type.contentEquals(NdefRecord.RTD_URI) &&
            payload.size > 1
        ) {
            val prefixCode = payload[0].toInt() and 0xFF
            val prefix = if (prefixCode in URI_PREFIX_MAP.indices) {
                URI_PREFIX_MAP[prefixCode]
            } else {
                ""
            }
            val rest = String(payload, 1, payload.size - 1, Charsets.UTF_8)
            return (prefix + rest).trim()
        }

        // MIME or External UTF-8 text payload
        if (record.tnf == NdefRecord.TNF_MIME_MEDIA ||
            record.tnf == NdefRecord.TNF_EXTERNAL_TYPE ||
            record.tnf == NdefRecord.TNF_ABSOLUTE_URI
        ) {
            return String(payload, Charsets.UTF_8).trim()
        }

        return null
    }

    private fun launchNfcSettings(): Boolean {
        val candidates = listOf(
            Intent(Settings.ACTION_NFC_SETTINGS),
            Intent(Settings.ACTION_WIRELESS_SETTINGS),
            Intent(Settings.ACTION_SETTINGS)
        )
        for (intent in candidates) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(intent)
                return true
            } catch (_: Throwable) {
            }
        }
        return false
    }

    private fun launchAppDetailsSettings(): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", packageName, null)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Throwable) {
            false
        }
    }

    private fun savePlainTextToDownloads(rawFileName: String, content: String): Map<String, Any> {
        val cleaned = rawFileName
            .replace(Regex("[^A-Za-z0-9._ -]"), "_")
            .trim()
            .let { if (it.isBlank()) "Reviewer_Outline.txt" else it }
            .let { if (it.lowercase().endsWith(".txt")) it else "$it.txt" }

        return saveBinaryFileToDownloads(
            cleaned,
            "text/plain; charset=utf-8",
            content.toByteArray(Charsets.UTF_8)
        )
    }

    private fun saveBinaryFileToDownloads(
        rawFileName: String,
        mimeType: String,
        bytes: ByteArray
    ): Map<String, Any> {
        val cleaned = rawFileName
            .replace(Regex("[^A-Za-z0-9._ -]"), "_")
            .trim()
            .let { if (it.isBlank()) "MIS_SHS_File" else it }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, cleaned)
                put(MediaStore.Downloads.MIME_TYPE, mimeType)
                put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val resolver = applicationContext.contentResolver
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("Could not create file in Downloads")

            resolver.openOutputStream(uri)?.use { out ->
                out.write(bytes)
                out.flush()
            } ?: throw IllegalStateException("Could not open Downloads output stream")

            val readyValues = ContentValues().apply {
                put(MediaStore.Downloads.IS_PENDING, 0)
            }
            resolver.update(uri, readyValues, null, null)

            return mapOf(
                "success" to true,
                "fileName" to cleaned,
                "displayPath" to "Downloads/$cleaned",
                "uri" to uri.toString()
            )
        } else {
            @Suppress("DEPRECATION")
            val downloadsDir = Environment.getExternalStoragePublicDirectory(
                Environment.DIRECTORY_DOWNLOADS
            )
            val targetDir = if (downloadsDir != null && (downloadsDir.exists() || downloadsDir.mkdirs()) && downloadsDir.canWrite()) {
                downloadsDir
            } else {
                getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: filesDir
            }
            val targetFile = File(targetDir, cleaned)
            targetFile.writeBytes(bytes)
            return mapOf(
                "success" to true,
                "fileName" to cleaned,
                "displayPath" to targetFile.absolutePath,
                "uri" to Uri.fromFile(targetFile).toString()
            )
        }
    }
}
