package vn.tour.tour_ride

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import com.google.android.gms.nearby.Nearby
import com.google.android.gms.nearby.connection.*
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class NearbyRoom(private val activity: MainActivity, messenger: BinaryMessenger) {
    private val bridge = MethodChannel(messenger, "tour/nearby")
    private val client by lazy { Nearby.getConnectionsClient(activity) }
    private val handler = Handler(Looper.getMainLooper())
    private val active = mutableSetOf<String>()
    private val waiting = mutableSetOf<String>()
    private val handshake = mutableMapOf<String,Int>()
    private var ticket=0
    private val found = mutableSetOf<String>()
    private var generation = 0
    private var host = false
    private var running = false
    private var label = ""
    private var request: MethodChannel.Result? = null
    private var scanning = false
    private var inFlight = 0
    private val service = "vn.tour.tour_ride.intercom.v1"

    init {
        bridge.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "permissions" -> {
                        if (request != null) {
                            result.error("busy", "Đang xin quyền", null)
                            return@setMethodCallHandler
                        }
                        val sdk = Build.VERSION.SDK_INT
                        val permissions = mutableListOf<String>()
                        if (sdk <= 32) permissions.addAll(listOf(Manifest.permission.ACCESS_COARSE_LOCATION, Manifest.permission.ACCESS_FINE_LOCATION))
                        if (sdk >= 31) permissions.addAll(listOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT, Manifest.permission.BLUETOOTH_ADVERTISE))
                        if (sdk >= 33) permissions.add(Manifest.permission.NEARBY_WIFI_DEVICES)
                        if (sdk >= 37) permissions.add("android.permission.ACCESS_LOCAL_NETWORK")
                        val missing = permissions.filter { activity.checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }
                        if (missing.isEmpty()) result.success(true)
                        else {
                            request = result
                            activity.requestPermissions(missing.toTypedArray(), 4232)
                        }
                    }
                    "start" -> {
                        stop()
                        label = call.argument<String>("label") ?: error("room")
                        require(label.matches(Regex("Tour-[0-9a-f]{16}")))
                        host = call.argument<Boolean>("host") == true
                        running = true
                        val session = generation
                        if (host) {
                            val options = AdvertisingOptions.Builder().setStrategy(Strategy.P2P_STAR).build()
                            client.startAdvertising(label, service, lifecycle(session), options)
                                .addOnFailureListener { fail(session) }
                        } else discover(session)
                        result.success(null)
                    }
                    "frame" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val except = call.argument<String>("except")
                        val targets = active.filter { it != except }
                        if (running && bytes != null && bytes.size in 29..998 && targets.isNotEmpty() && inFlight < 16) {
                            val session = generation
                            inFlight++
                            client.sendPayload(targets, Payload.fromBytes(bytes)).addOnCompleteListener {
                                if (generation == session) inFlight--
                            }
                        }
                        result.success(null)
                    }
                    "stop" -> { stop(); result.success(null) }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                request = null
                result.error("nearby", "Kiểm tra Bluetooth, Wi-Fi và Google Play services", null)
            }
        }
    }

    fun permissions(grants: IntArray) {
        request?.success(grants.isNotEmpty() && grants.all { it == PackageManager.PERMISSION_GRANTED })
        request = null
    }

    private fun valid(session: Int) = running && generation == session
    private fun fail(session: Int) {
        if (!valid(session)) return
        stop()
        bridge.invokeMethod("lost", null)
    }

    private fun discover(session: Int) {
        if (!valid(session) || scanning || active.isNotEmpty()) return
        scanning = true
        found.clear()
        val options = DiscoveryOptions.Builder().setStrategy(Strategy.P2P_STAR).build()
        client.startDiscovery(service, object : EndpointDiscoveryCallback() {
            override fun onEndpointFound(id: String, info: DiscoveredEndpointInfo) {
                if (valid(session) && info.endpointName == label) {
                    found.add(id)
                    connect(session)
                }
            }
            override fun onEndpointLost(id: String) {
                if (valid(session)) found.remove(id)
            }
        }, options).addOnFailureListener { fail(session) }
    }

    private fun connect(session: Int) {
        if (!valid(session) || host || active.isNotEmpty() || waiting.isNotEmpty()) return
        val id = found.firstOrNull() ?: return
        waiting.add(id)
        client.requestConnection(label, id, lifecycle(session)).addOnFailureListener { retry(session,id) }
        timeout(session,id)
    }

    private fun timeout(session: Int, id: String) {
        val marker=++ticket
        handshake[id]=marker
        handler.postDelayed({
            if (valid(session) && handshake[id]==marker && waiting.contains(id)) {
                client.disconnectFromEndpoint(id)
                retry(session,id)
            }
        },12000)
    }

    private fun retry(session: Int, id: String) {
        if (!valid(session)) return
        waiting.remove(id)
        handshake.remove(id)
        if (active.remove(id)) bridge.invokeMethod("down", id)
        if (!host) handler.postDelayed({
            if (valid(session)) {
                discover(session)
                connect(session)
            }
        },1500)
    }

    private fun lifecycle(session: Int) = object : ConnectionLifecycleCallback() {
        override fun onConnectionInitiated(id: String, info: ConnectionInfo) {
            if (!valid(session)) return
            if (info.endpointName != label || (!host && id !in waiting) || (host && active.size+waiting.size >= 11)) {
                client.rejectConnection(id)
                return
            }
            if (waiting.add(id)) timeout(session,id)
            client.acceptConnection(id, object : PayloadCallback() {
                override fun onPayloadReceived(peer: String, payload: Payload) {
                    if (!valid(session) || peer !in active || payload.type != Payload.Type.BYTES) return
                    val frame = payload.asBytes() ?: return
                    if (frame.size in 29..998) bridge.invokeMethod("frame", mapOf("from" to peer, "bytes" to frame))
                }
                override fun onPayloadTransferUpdate(peer: String, update: PayloadTransferUpdate) {}
            }).addOnFailureListener { retry(session,id) }
        }
        override fun onConnectionResult(id: String, resolution: ConnectionResolution) {
            if (!valid(session)) return
            if (!resolution.status.isSuccess || !waiting.remove(id)) {
                client.disconnectFromEndpoint(id)
                retry(session,id)
                return
            }
            if (!host) {client.stopDiscovery(); scanning=false}
            handshake.remove(id)
            active.add(id)
            bridge.invokeMethod("up",id)
        }
        override fun onDisconnected(id: String) = retry(session,id)
    }

    fun stop() {
        generation++
        handler.removeCallbacksAndMessages(null)
        if (running) {
            runCatching { client.stopAdvertising() }
            runCatching { client.stopDiscovery() }
            runCatching { client.stopAllEndpoints() }
        }
        running=false
        scanning=false
        inFlight=0
        active.clear()
        waiting.clear()
        handshake.clear()
        found.clear()
    }
}
