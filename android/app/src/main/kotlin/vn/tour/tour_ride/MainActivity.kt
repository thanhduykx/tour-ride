package vn.tour.tour_ride

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var nearbyRoom: NearbyRoom? = null
    private var permissionRequest: MethodChannel.Result? = null

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        nearbyRoom = NearbyRoom(this, engine.dartExecutor.binaryMessenger)
        val bridge = MethodChannel(engine.dartExecutor.binaryMessenger, "tour/radio")
        RadioService.events = bridge
        bridge.setMethodCallHandler { call, result ->
            when (call.method) {
                "enable" -> {
                    if (permissionRequest != null) {
                        result.error("busy", "Đang xin quyền", null)
                        return@setMethodCallHandler
                    }
                    val permissions = mutableListOf(Manifest.permission.RECORD_AUDIO)
                    if (Build.VERSION.SDK_INT >= 31) permissions.add(Manifest.permission.BLUETOOTH_CONNECT)
                    if (Build.VERSION.SDK_INT >= 33) permissions.add(Manifest.permission.POST_NOTIFICATIONS)
                    if (Build.VERSION.SDK_INT >= 37) permissions.add("android.permission.ACCESS_LOCAL_NETWORK")
                    val missing = permissions.filter { checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }
                    if (missing.isEmpty()) startRadio(result)
                    else {
                        permissionRequest = result
                        requestPermissions(missing.toTypedArray(), 4231)
                    }
                }
                "disable" -> {
                    RadioService.pending?.error("cancel", "Đã dừng", null)
                    RadioService.pending = null
                    stopService(Intent(this, RadioService::class.java))
                    result.success(null)
                }
                "audio" -> {
                    RadioService.instance?.play(call.arguments as ByteArray)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun startRadio(result: MethodChannel.Result) {
        try {
            RadioService.pending = result
            val intent = Intent(this, RadioService::class.java)
            if (Build.VERSION.SDK_INT >= 26) startForegroundService(intent) else startService(intent)
        } catch (e: Exception) {
            RadioService.pending = null
            result.error("start", "Mở lại Tour và bật bộ đàm", null)
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 4232) {
            nearbyRoom?.permissions(grantResults)
            return
        }
        if (requestCode != 4231) return
        val result = permissionRequest ?: return
        permissionRequest = null
        if (grantResults.isEmpty() || grantResults.any { it != PackageManager.PERMISSION_GRANTED }) {
            result.error("permission", "Cần quyền mic, thiết bị gần và thông báo", null)
        } else startRadio(result)
    }

    override fun cleanUpFlutterEngine(engine: FlutterEngine) {
        RadioService.events = null
        stopService(Intent(this, RadioService::class.java))
        nearbyRoom?.stop()
        nearbyRoom = null
        super.cleanUpFlutterEngine(engine)
    }
}
