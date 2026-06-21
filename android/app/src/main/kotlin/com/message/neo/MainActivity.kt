package com.message.neo

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.usb.UsbAccessory
import android.hardware.usb.UsbManager
import android.os.Build
import android.os.ParcelFileDescriptor
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException
import kotlin.concurrent.thread

/**
 * NEO device — USB accessory side (AOA).
 *
 * Platform channels:
 * - MethodChannel `neo_aoa/methods`
 * - EventChannel  `neo_aoa/data`
 *
 * Legacy USB tether state remains on `usb_connection` for existing IP flow.
 */
class MainActivity : FlutterActivity() {

    companion object {
        private const val TAG = "NeoAoaAccessory"
        private const val METHOD_CHANNEL = "neo_aoa/methods"
        private const val EVENT_CHANNEL = "neo_aoa/data"
        private const val USB_STATE_CHANNEL = "usb_connection"
        private const val ACTION_USB_PERMISSION = "com.message.neo.USB_ACCESSORY_PERMISSION"
    }

    private lateinit var methodChannel: MethodChannel
    private var dataEventSink: EventChannel.EventSink? = null
    private var usbStateSink: EventChannel.EventSink? = null

    private var usbManager: UsbManager? = null
    private var accessory: UsbAccessory? = null
    private var pfd: ParcelFileDescriptor? = null
    private var inputStream: FileInputStream? = null
    private var outputStream: FileOutputStream? = null

    @Volatile private var reading = false
    @Volatile private var accessoryOpen = false

    private val usbPermissionReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == ACTION_USB_PERMISSION) {
                val granted = intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false)
                val acc = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(UsbManager.EXTRA_ACCESSORY, UsbAccessory::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    intent.getParcelableExtra(UsbManager.EXTRA_ACCESSORY)
                }
                if (granted && acc != null) {
                    openAccessory(acc)
                } else {
                    notifyFlutter("onDisconnected")
                }
            }
        }
    }

    private val usbAttachReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                UsbManager.ACTION_USB_ACCESSORY_ATTACHED -> {
                    val acc = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        intent.getParcelableExtra(UsbManager.EXTRA_ACCESSORY, UsbAccessory::class.java)
                    } else {
                        @Suppress("DEPRECATION")
                        intent.getParcelableExtra(UsbManager.EXTRA_ACCESSORY)
                    }
                    acc?.let { requestPermissionAndOpen(it) }
                }
                UsbManager.ACTION_USB_ACCESSORY_DETACHED -> {
                    closeAccessory()
                    notifyFlutter("onDisconnected")
                }
            }
        }
    }

    private val usbTetherReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == "android.hardware.usb.action.USB_STATE") {
                val connected = intent.extras?.getBoolean("connected") ?: false
                usbStateSink?.success(connected)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        usbManager = getSystemService(Context.USB_SERVICE) as UsbManager

        val permFilter = IntentFilter(ACTION_USB_PERMISSION)
        val attachFilter = IntentFilter().apply {
            addAction(UsbManager.ACTION_USB_ACCESSORY_ATTACHED)
            addAction(UsbManager.ACTION_USB_ACCESSORY_DETACHED)
        }

        registerReceiver(usbPermissionReceiver, permFilter, Context.RECEIVER_NOT_EXPORTED)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(usbAttachReceiver, attachFilter, Context.RECEIVER_EXPORTED)
        } else {
            registerReceiver(usbAttachReceiver, attachFilter)
        }

        methodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL,
        )
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "connect" -> {
                    checkAlreadyAttached()
                    if (accessoryOpen && pfd != null) {
                        notifyFlutter("onConnected")
                    }
                    result.success(null)
                }
                "sendData" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    if (bytes != null) {
                        sendData(bytes)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARG", "bytes missing", null)
                    }
                }
                "disconnect" -> {
                    closeAccessory()
                    notifyFlutter("onDisconnected")
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    dataEventSink = events
                }
                override fun onCancel(arguments: Any?) {
                    dataEventSink = null
                }
            })

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, USB_STATE_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    usbStateSink = events
                    val filter = IntentFilter("android.hardware.usb.action.USB_STATE")
                    registerReceiver(usbTetherReceiver, filter)
                }
                override fun onCancel(arguments: Any?) {
                    unregisterReceiver(usbTetherReceiver)
                    usbStateSink = null
                }
            })

        checkAlreadyAttached()
    }

    private fun checkAlreadyAttached() {
        val accessories = usbManager?.accessoryList
        if (!accessories.isNullOrEmpty()) {
            requestPermissionAndOpen(accessories[0])
        }
    }

    private fun requestPermissionAndOpen(acc: UsbAccessory) {
        accessory = acc
        if (usbManager?.hasPermission(acc) == true) {
            openAccessory(acc)
        } else {
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            } else {
                0
            }
            val intent = Intent(ACTION_USB_PERMISSION).apply { setPackage(packageName) }
            val pi = PendingIntent.getBroadcast(this, 0, intent, flags)
            usbManager?.requestPermission(acc, pi)
        }
    }

    private fun openAccessory(acc: UsbAccessory) {
        if (accessoryOpen && pfd != null && reading) {
            Log.d(TAG, "Accessory already open — re-notifying Flutter")
            notifyFlutter("onConnected")
            return
        }

        closeAccessory()

        pfd = usbManager?.openAccessory(acc) ?: run {
            Log.e(TAG, "openAccessory failed")
            accessoryOpen = false
            notifyFlutter("onDisconnected")
            return
        }
        val fd = pfd!!.fileDescriptor
        inputStream = FileInputStream(fd)
        outputStream = FileOutputStream(fd)
        accessoryOpen = true
        Log.d(TAG, "Accessory opened — notifying Flutter")
        notifyFlutter("onConnected")
        startReadLoop()
    }

    private fun startReadLoop() {
        reading = true
        thread(name = "neo-aoa-read") {
            val buffer = ByteArray(16384)
            try {
                while (reading) {
                    val n = inputStream?.read(buffer) ?: break
                    if (n > 0) {
                        val data = buffer.copyOf(n)
                        runOnUiThread { dataEventSink?.success(data) }
                    }
                }
            } catch (_: IOException) {
                runOnUiThread { notifyFlutter("onDisconnected") }
            }
        }
    }

    private fun sendData(bytes: ByteArray) {
        thread(name = "neo-aoa-write") {
            try {
                outputStream?.write(bytes)
                outputStream?.flush()
            } catch (_: IOException) {
                runOnUiThread { notifyFlutter("onDisconnected") }
            }
        }
    }

    private fun closeAccessory() {
        reading = false
        accessoryOpen = false
        try { inputStream?.close() } catch (_: IOException) {}
        try { outputStream?.close() } catch (_: IOException) {}
        try { pfd?.close() } catch (_: IOException) {}
        inputStream = null
        outputStream = null
        pfd = null
        accessory = null
    }

    private fun notifyFlutter(method: String) {
        runOnUiThread { methodChannel.invokeMethod(method, null) }
    }

    override fun onDestroy() {
        super.onDestroy()
        reading = false
        try { unregisterReceiver(usbPermissionReceiver) } catch (_: Exception) {}
        try { unregisterReceiver(usbAttachReceiver) } catch (_: Exception) {}
        try { unregisterReceiver(usbTetherReceiver) } catch (_: Exception) {}
        closeAccessory()
    }
}
