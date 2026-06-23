package com.example.neo_mac

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.usb.UsbAccessory
import android.hardware.usb.UsbManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "com.example.aoa_chat/usb"
        private const val EVENT_CHANNEL = "com.example.aoa_chat/usb_events"
        private const val ACTION_USB_PERMISSION = "com.example.neo_mac.USB_PERMISSION"
    }

    private var accessoryManager: AoaAccessoryManager? = null
    private var eventSink: EventChannel.EventSink? = null

    private val usbReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                ACTION_USB_PERMISSION -> {
                    val accessory = getAccessoryExtra(intent)
                    val granted = intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false)
                    if (granted && accessory != null) {
                        connectInBackground(accessory)
                    }
                }
                UsbManager.ACTION_USB_ACCESSORY_ATTACHED -> {
                    val accessory = getAccessoryExtra(intent)
                    if (accessory != null) {
                        requestPermissionAndConnect(accessory)
                    }
                }
                UsbManager.ACTION_USB_ACCESSORY_DETACHED -> {
                    accessoryManager?.disconnect()
                }
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        registerUsbReceivers()
        handleUsbIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleUsbIntent(intent)
    }

    override fun onDestroy() {
        try { unregisterReceiver(usbReceiver) } catch (_: Exception) {}
        accessoryManager?.disconnect()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        accessoryManager = AoaAccessoryManager(this).apply {
            onEvent = { type, data -> sendEvent(type, data) }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "connectDevice" -> {
                        Thread {
                            val msg = accessoryManager?.findAndConnect() ?: "Manager not ready"
                            runOnUiThread { result.success(msg) }
                        }.start()
                    }
                    "sendData" -> {
                        @Suppress("UNCHECKED_CAST")
                        val args = call.arguments as? Map<String, Any>
                        val data = args?.get("data") as? ByteArray
                        if (data == null) {
                            result.error("BAD_ARGS", "Expected data", null)
                            return@setMethodCallHandler
                        }
                        Thread {
                            val ok = accessoryManager?.send(data) ?: false
                            runOnUiThread { result.success(ok) }
                        }.start()
                    }
                    "disconnect" -> {
                        accessoryManager?.disconnect()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun registerUsbReceivers() {
        val filter = IntentFilter().apply {
            addAction(ACTION_USB_PERMISSION)
            addAction(UsbManager.ACTION_USB_ACCESSORY_ATTACHED)
            addAction(UsbManager.ACTION_USB_ACCESSORY_DETACHED)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(usbReceiver, filter, RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(usbReceiver, filter)
        }
    }

    private fun handleUsbIntent(intent: Intent?) {
        if (intent?.action == UsbManager.ACTION_USB_ACCESSORY_ATTACHED) {
            val accessory = getAccessoryExtra(intent)
            if (accessory != null) {
                requestPermissionAndConnect(accessory)
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun getAccessoryExtra(intent: Intent): UsbAccessory? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(UsbManager.EXTRA_ACCESSORY, UsbAccessory::class.java)
        } else {
            intent.getParcelableExtra(UsbManager.EXTRA_ACCESSORY)
        }
    }

    private fun requestPermissionAndConnect(accessory: UsbAccessory) {
        val manager = getSystemService(USB_SERVICE) as UsbManager
        if (manager.hasPermission(accessory)) {
            connectInBackground(accessory)
            return
        }

        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_MUTABLE
        } else {
            0
        }
        val permissionIntent = PendingIntent.getBroadcast(
            this, 0, Intent(ACTION_USB_PERMISSION), flags
        )
        manager.requestPermission(accessory, permissionIntent)
    }

    private fun connectInBackground(accessory: UsbAccessory) {
        Thread {
            accessoryManager?.connectAccessory(accessory)
        }.start()
    }

    private fun sendEvent(type: String, data: Any?) {
        runOnUiThread {
            val event = mutableMapOf<String, Any?>("type" to type)
            if (data != null) event["data"] = data
            eventSink?.success(event)
        }
    }
}
