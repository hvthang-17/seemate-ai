package dev.example.flutteragenticstarter

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/** Reads Android's default network without sending a connectivity probe. */
internal class OnlineNetworkChannel(context: Context, messenger: BinaryMessenger) :
    EventChannel.StreamHandler {
    private val manager = context.getSystemService(ConnectivityManager::class.java)
    private val main = Handler(Looper.getMainLooper())
    private val methods = MethodChannel(messenger, "seemate/online_network")
    private val events = EventChannel(messenger, "seemate/online_network_changes")
    private var callback: ConnectivityManager.NetworkCallback? = null

    init {
        methods.setMethodCallHandler { call, result ->
            if (call.method == "current") result.success(snapshot()) else result.notImplemented()
        }
        events.setStreamHandler(this)
    }

    private fun snapshot(): String {
        val capabilities = try {
            manager?.getNetworkCapabilities(manager.activeNetwork)
        } catch (_: SecurityException) {
            null
        } ?: return "offline"
        val wifi = capabilities.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
        val validated = capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
        return when {
            wifi && validated -> "wifi"
            wifi -> "wifiNoInternet"
            validated -> "other"
            else -> "offline"
        }
    }

    override fun onListen(arguments: Any?, sink: EventChannel.EventSink) {
        onCancel(null)
        val connectivity = manager
        if (connectivity == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            sink.error("unavailable", null, null)
            return
        }
        val listener = object : ConnectivityManager.NetworkCallback() {
            private fun publish() {
                main.post {
                    if (callback === this) sink.success(snapshot())
                }
            }
            override fun onAvailable(network: Network) = publish()
            override fun onLost(network: Network) = publish()
            override fun onCapabilitiesChanged(network: Network, capabilities: NetworkCapabilities) = publish()
        }
        try {
            connectivity.registerDefaultNetworkCallback(listener)
            callback = listener
            sink.success(snapshot())
        } catch (_: RuntimeException) {
            sink.error("unavailable", null, null)
        }
    }

    override fun onCancel(arguments: Any?) {
        val listener = callback ?: return
        callback = null
        manager?.unregisterNetworkCallback(listener)
    }

    fun close() {
        onCancel(null)
        methods.setMethodCallHandler(null)
        events.setStreamHandler(null)
    }
}
