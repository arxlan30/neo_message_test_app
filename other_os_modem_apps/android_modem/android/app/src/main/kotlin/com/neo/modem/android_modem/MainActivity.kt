package com.neo.modem.android_modem

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.usb.UsbConstants
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbDeviceConnection
import android.hardware.usb.UsbEndpoint
import android.hardware.usb.UsbInterface
import android.hardware.usb.UsbManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/**
 * Android modem — USB host side (AOA handshake + bulk I/O).
 *
 * Platform channels:
 * - MethodChannel `neo_aoa_host/methods`
 * - EventChannel  `neo_aoa_host/data`
 */
class MainActivity : FlutterActivity() {

    companion object {
        private const val TAG = "NeoAoaHost"
        private const val METHOD_CHANNEL = "neo_aoa_host/methods"
        private const val EVENT_CHANNEL = "neo_aoa_host/data"
        private const val ACTION_USB_PERMISSION = "com.neo.modem.android_modem.USB_PERMISSION"

        private const val AOA_GET_PROTOCOL = 51
        private const val AOA_SEND_STRING = 52
        private const val AOA_START_ACCESSORY = 53

        private const val AOA_STRING_MANUFACTURER = 0
        private const val AOA_STRING_MODEL = 1
        private const val AOA_STRING_DESCRIPTION = 2
        private const val AOA_STRING_VERSION = 3
        private const val AOA_STRING_URI = 4
        private const val AOA_STRING_SERIAL = 5

        // Must match packages/neo_protocol AoaIdentity
        private const val MANUFACTURER = "NeoMessaging"
        private const val MODEL = "NeoOne"
        private const val DESCRIPTION = "Neo One Messaging Accessory"
        private const val VERSION = "1.0"
        private const val URI = ""
        private const val SERIAL = ""

        private const val GOOGLE_VID = 0x18D1
        private const val AOA_PID = 0x2D01
        private const val AOA_PID_ADB = 0x2D00
        private const val USB_TIMEOUT_MS = 5000
    }

    private lateinit var methodChannel: MethodChannel
    private var dataEventSink: EventChannel.EventSink? = null

    private var usbManager: UsbManager? = null
    private var usbConnection: UsbDeviceConnection? = null
    private var epIn: UsbEndpoint? = null
    private var epOut: UsbEndpoint? = null

    @Volatile private var reading = false
    @Volatile private var aoaOpen = false
    private val handshakeLock = Any()

    private val permissionReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            if (intent.action == ACTION_USB_PERMISSION) {
                val granted = intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false)
                val device: UsbDevice? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    intent.getParcelableExtra(UsbManager.EXTRA_DEVICE, UsbDevice::class.java)
                } else {
                    @Suppress("DEPRECATION")
                    intent.getParcelableExtra(UsbManager.EXTRA_DEVICE)
                }
                if (granted && device != null) {
                    thread { performAoaHandshake(device) }
                }
            }
        }
    }

    private val attachReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                UsbManager.ACTION_USB_DEVICE_ATTACHED -> {
                    val device: UsbDevice? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        intent.getParcelableExtra(UsbManager.EXTRA_DEVICE, UsbDevice::class.java)
                    } else {
                        @Suppress("DEPRECATION")
                        intent.getParcelableExtra(UsbManager.EXTRA_DEVICE)
                    }
                    device?.let { requestPermissionAndConnect(it) }
                }
                UsbManager.ACTION_USB_DEVICE_DETACHED -> {
                    stopReading()
                    closeUsb()
                    notifyFlutter("onAccessoryDisconnected")
                }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        usbManager = getSystemService(Context.USB_SERVICE) as UsbManager

        val permFilter = IntentFilter(ACTION_USB_PERMISSION)
        val attachFilter = IntentFilter().apply {
            addAction(UsbManager.ACTION_USB_DEVICE_ATTACHED)
            addAction(UsbManager.ACTION_USB_DEVICE_DETACHED)
        }

        registerReceiver(permissionReceiver, permFilter, Context.RECEIVER_NOT_EXPORTED)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(attachReceiver, attachFilter, Context.RECEIVER_EXPORTED)
        } else {
            registerReceiver(attachReceiver, attachFilter)
        }

        methodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL,
        )
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "connect" -> {
                    scanConnectedDevices()
                    if (aoaOpen && usbConnection != null) {
                        notifyFlutter("onAccessoryConnected")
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
                    stopReading()
                    closeUsb()
                    notifyFlutter("onAccessoryDisconnected")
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

        Handler(Looper.getMainLooper()).postDelayed({ scanConnectedDevices() }, 1500)
    }

    private fun scanConnectedDevices() {
        val devices = usbManager?.deviceList ?: emptyMap()
        Log.d(TAG, "Scanning ${devices.size} USB device(s)")
        devices.values.forEach { device ->
            Log.d(TAG, "Device VID=${device.vendorId} PID=${device.productId}")
            requestPermissionAndConnect(device)
        }
    }

    private fun schedulePostHandshakeRescan() {
        Handler(Looper.getMainLooper()).postDelayed({
            Log.d(TAG, "Post-handshake rescan for AOA device")
            scanConnectedDevices()
        }, 2000)
    }

    private fun requestPermissionAndConnect(device: UsbDevice) {
        if (usbManager?.hasPermission(device) == true) {
            thread { performAoaHandshake(device) }
        } else {
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                PendingIntent.FLAG_MUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            } else {
                0
            }
            val intent = Intent(ACTION_USB_PERMISSION).apply { setPackage(packageName) }
            val pi = PendingIntent.getBroadcast(this, 0, intent, flags)
            usbManager?.requestPermission(device, pi)
        }
    }

    private fun performAoaHandshake(device: UsbDevice) {
        synchronized(handshakeLock) {
            if (device.vendorId == GOOGLE_VID &&
                (device.productId == AOA_PID || device.productId == AOA_PID_ADB)
            ) {
                Log.d(TAG, "Already AOA device — opening")
                openAoaDevice(device)
                return
            }

            val connection = usbManager?.openDevice(device) ?: run {
                Log.e(TAG, "Failed to open device VID=${device.vendorId}")
                return
            }
            val buffer = ByteArray(2)

            val protocol = connection.controlTransfer(
                0xC0, AOA_GET_PROTOCOL, 0, 0, buffer, 2, USB_TIMEOUT_MS,
            )
            Log.d(TAG, "AOA protocol=$protocol version=${buffer[0].toInt()}")

            if (protocol < 0 || buffer[0].toInt() == 0) {
                Log.w(TAG, "Device does not support AOA (VID=${device.vendorId})")
                connection.close()
                return
            }

            fun sendString(index: Int, str: String) {
                val bytes = str.toByteArray(Charsets.UTF_8)
                connection.controlTransfer(
                    0x40, AOA_SEND_STRING, 0, index, bytes, bytes.size, USB_TIMEOUT_MS,
                )
            }

            sendString(AOA_STRING_MANUFACTURER, MANUFACTURER)
            sendString(AOA_STRING_MODEL, MODEL)
            sendString(AOA_STRING_DESCRIPTION, DESCRIPTION)
            sendString(AOA_STRING_VERSION, VERSION)
            sendString(AOA_STRING_URI, URI)
            sendString(AOA_STRING_SERIAL, SERIAL)

            val started = connection.controlTransfer(
                0x40, AOA_START_ACCESSORY, 0, 0, null, 0, USB_TIMEOUT_MS,
            )
            Log.d(TAG, "AOA_START_ACCESSORY result=$started — waiting for re-enumeration")
            connection.close()
            schedulePostHandshakeRescan()
        }
    }

    private fun openAoaDevice(device: UsbDevice) {
        if (aoaOpen && usbConnection != null && reading) {
            Log.d(TAG, "AOA already open — re-notifying Flutter")
            notifyFlutter("onAccessoryConnected")
            return
        }

        closeUsb()

        val connection = usbManager?.openDevice(device) ?: run {
            Log.e(TAG, "openAoaDevice: failed to open device")
            return
        }

        var iface: UsbInterface? = null
        var endpointIn: UsbEndpoint? = null
        var endpointOut: UsbEndpoint? = null

        outer@ for (i in 0 until device.interfaceCount) {
            val intf = device.getInterface(i)
            var tmpIn: UsbEndpoint? = null
            var tmpOut: UsbEndpoint? = null
            for (j in 0 until intf.endpointCount) {
                val ep = intf.getEndpoint(j)
                if (ep.type == UsbConstants.USB_ENDPOINT_XFER_BULK) {
                    if (ep.direction == UsbConstants.USB_DIR_IN) tmpIn = ep
                    if (ep.direction == UsbConstants.USB_DIR_OUT) tmpOut = ep
                }
            }
            if (tmpIn != null && tmpOut != null) {
                iface = intf
                endpointIn = tmpIn
                endpointOut = tmpOut
                break@outer
            }
        }

        if (iface == null || endpointIn == null || endpointOut == null) {
            Log.e(TAG, "No bulk IN/OUT endpoints found")
            connection.close()
            return
        }

        if (!connection.claimInterface(iface, true)) {
            Log.e(TAG, "Failed to claim USB interface")
            connection.close()
            return
        }

        usbConnection = connection
        epIn = endpointIn
        epOut = endpointOut
        aoaOpen = true

        Log.d(TAG, "AOA device opened — notifying Flutter")
        notifyFlutter("onAccessoryConnected")
        startReadLoop()
    }

    private fun startReadLoop() {
        reading = true
        thread(name = "modem-aoa-read") {
            val buf = ByteArray(16384)
            try {
                while (reading) {
                    val conn = usbConnection ?: break
                    val inEp = epIn ?: break
                    val n = conn.bulkTransfer(inEp, buf, buf.size, USB_TIMEOUT_MS)
                    if (n > 0) {
                        val chunk = buf.copyOf(n)
                        runOnUiThread { dataEventSink?.success(chunk) }
                    }
                }
            } catch (_: Exception) {
                runOnUiThread { notifyFlutter("onAccessoryDisconnected") }
            }
        }
    }

    private fun sendData(bytes: ByteArray) {
        thread(name = "modem-aoa-write") {
            usbConnection?.bulkTransfer(epOut, bytes, bytes.size, USB_TIMEOUT_MS)
        }
    }

    private fun stopReading() {
        reading = false
    }

    private fun closeUsb() {
        stopReading()
        aoaOpen = false
        try { usbConnection?.close() } catch (_: Exception) {}
        usbConnection = null
        epIn = null
        epOut = null
    }

    private fun notifyFlutter(method: String) {
        runOnUiThread { methodChannel.invokeMethod(method, null) }
    }

    override fun onDestroy() {
        super.onDestroy()
        stopReading()
        try { unregisterReceiver(permissionReceiver) } catch (_: Exception) {}
        try { unregisterReceiver(attachReceiver) } catch (_: Exception) {}
        closeUsb()
    }
}
