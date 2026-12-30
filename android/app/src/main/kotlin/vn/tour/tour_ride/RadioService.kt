package vn.tour.tour_ride

import android.app.*
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.*
import android.net.*
import android.net.wifi.WifiManager
import android.os.*
import io.flutter.plugin.common.MethodChannel

class RadioService : Service() {
    companion object {
        var events: MethodChannel? = null
        var pending: MethodChannel.Result? = null
        var instance: RadioService? = null
        private const val CHANNEL = "tour_radio"
        private const val LEAVE = "vn.tour.tour_ride.LEAVE"
    }

    private val handler = Handler(Looper.getMainLooper())
    private val audio by lazy { getSystemService(AudioManager::class.java) }
    private val network by lazy { getSystemService(ConnectivityManager::class.java) }
    private var player: AudioTrack? = null
    private var cpu: PowerManager.WakeLock? = null
    private var multicast: WifiManager.MulticastLock? = null
    private var previousMode = AudioManager.MODE_NORMAL
    private var deviceId = -1
    private var stopping = false

    private val wifi = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(net: Network) = notifyChange()
        override fun onLost(net: Network) = notifyChange()
        override fun onLinkPropertiesChanged(net: Network, properties: LinkProperties) = notifyChange()
        private fun notifyChange() {
            handler.post { if (!stopping) events?.invokeMethod("network", null) }
        }
    }

    private val devices = object : AudioDeviceCallback() {
        override fun onAudioDevicesRemoved(removed: Array<out AudioDeviceInfo>) {
            if (removed.any { it.id == deviceId }) endRoom()
        }
    }

    private fun endRoom() {
        if (stopping) return
        stopping = true
        events?.invokeMethod("ended", null)
        stopSelf()
    }

    private fun startNotification() {
        if (Build.VERSION.SDK_INT >= 26) {
            getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL, "Bộ đàm Tour", NotificationManager.IMPORTANCE_LOW))
        }
        val back = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP), PendingIntent.FLAG_IMMUTABLE)
        val exit = PendingIntent.getService(this, 1, Intent(this, RadioService::class.java)
            .setAction(LEAVE), PendingIntent.FLAG_IMMUTABLE)
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, CHANNEL)
            else Notification.Builder(this)
        val note = builder.setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setContentTitle("Tour • Bộ đàm Bluetooth")
            .setContentText("Mic đang nghe để phát khi có giọng nói")
            .setOngoing(true).setContentIntent(back)
            .addAction(Notification.Action.Builder(null, "Rời phòng", exit).build()).build()
        if (Build.VERSION.SDK_INT >= 30) {
            startForeground(723, note, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE or
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else startForeground(723, note)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == LEAVE || events == null) {
            endRoom()
            return START_NOT_STICKY
        }
        try {
            startNotification()
            previousMode = audio.mode
            audio.mode = AudioManager.MODE_IN_COMMUNICATION
            if (Build.VERSION.SDK_INT >= 31) {
                val headset = audio.availableCommunicationDevices.firstOrNull {
                    it.type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO || it.type == AudioDeviceInfo.TYPE_BLE_HEADSET
                } ?: error("Thiếu tai nghe gọi thoại Bluetooth")
                deviceId = headset.id
                check(audio.setCommunicationDevice(headset)) { "Không chuyển được sang tai nghe" }
            } else {
                check(audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS).any { it.type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO }) {
                    "Cần kết nối tai nghe Bluetooth có mic"
                }
                audio.startBluetoothSco()
                audio.isBluetoothScoOn = true
            }
            audio.registerAudioDeviceCallback(devices,handler)
            cpu = getSystemService(PowerManager::class.java)
                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "Tour:radio").apply { acquire() }
            multicast = (applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager)
                .createMulticastLock("Tour:discovery").apply { acquire() }
            network.registerNetworkCallback(NetworkRequest.Builder()
                .addTransportType(NetworkCapabilities.TRANSPORT_WIFI).build(),wifi)
            instance = this
            checkRoute(24)
        } catch (e: Exception) {
            pending?.error("headset", e.message ?: "Kiểm tra tai nghe Bluetooth", null)
            pending = null
            stopSelf()
        }
        return START_NOT_STICKY
    }

    private fun checkRoute(retries: Int) {
        if (stopping) return
        val ready = if (Build.VERSION.SDK_INT >= 31) audio.communicationDevice?.id == deviceId
            else audio.isBluetoothScoOn
        if (!ready) {
            if (retries > 0) handler.postDelayed({checkRoute(retries-1)},250)
            else {
                pending?.error("route", "Mất đường âm thanh Bluetooth", null)
                pending = null
                endRoom()
            }
            return
        }
        if (pending != null) {
            pending?.success(true)
            pending = null
        }
        handler.postDelayed({checkRoute(0)},1000)
    }

    fun play(bytes: ByteArray) {
        if (stopping || bytes.isEmpty() || bytes.size > 960) return
        try {
            val track = player ?: AudioTrack.Builder()
                .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_VOICE_COMMUNICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
                .setAudioFormat(AudioFormat.Builder().setSampleRate(16000)
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT).setChannelMask(AudioFormat.CHANNEL_OUT_MONO).build())
                .setBufferSizeInBytes(maxOf(6400,AudioTrack.getMinBufferSize(16000,AudioFormat.CHANNEL_OUT_MONO,AudioFormat.ENCODING_PCM_16BIT)))
                .build().also { player = it; it.play() }
            if (track.write(bytes,0,bytes.size,AudioTrack.WRITE_NON_BLOCKING)<0) endRoom()
        } catch (e: Exception) { endRoom() }
    }

    override fun onTaskRemoved(rootIntent: Intent?) { endRoom() }

    override fun onDestroy() {
        stopping = true
        instance = null
        handler.removeCallbacksAndMessages(null)
        pending?.error("stopped", "Dịch vụ đã dừng", null)
        pending = null
        runCatching { network.unregisterNetworkCallback(wifi) }
        runCatching { audio.unregisterAudioDeviceCallback(devices) }
        player?.release()
        if (cpu?.isHeld == true) cpu?.release()
        if (multicast?.isHeld == true) multicast?.release()
        runCatching {
            if (Build.VERSION.SDK_INT >= 31) audio.clearCommunicationDevice()
            else { audio.isBluetoothScoOn = false; audio.stopBluetoothSco() }
            audio.mode = previousMode
        }
        super.onDestroy()
    }

    override fun onBind(intent: Intent?) : IBinder? = null
}
