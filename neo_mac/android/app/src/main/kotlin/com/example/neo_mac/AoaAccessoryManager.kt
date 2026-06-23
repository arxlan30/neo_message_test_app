package com.example.neo_mac

import android.content.Context
import android.hardware.usb.UsbAccessory
import android.hardware.usb.UsbManager
import android.os.ParcelFileDescriptor
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Android AOA accessory side — opens bulk read/write when Mac initiates AOA handshake.
 * Manufacturer/model must match strings sent by macOS AoaUsbManager.
 */
class AoaAccessoryManager(private val context: Context) {

    var onEvent: ((String, Any?) -> Unit)? = null

    @Volatile
    var isConnected: Boolean = false
        private set

    private var accessory: UsbAccessory? = null
    private var pfd: ParcelFileDescriptor? = null
    private var inputStream: FileInputStream? = null
    private var outputStream: FileOutputStream? = null
    private var readThread: Thread? = null
    private val shouldRead = AtomicBoolean(false)

    private val usbManager: UsbManager
        get() = context.getSystemService(Context.USB_SERVICE) as UsbManager

    fun findAndConnect(): String {
        val accessories = usbManager.accessoryList
        if (accessories.isNullOrEmpty()) {
            return "No Mac accessory detected. Plug USB into Mac, then tap Connect USB on Mac app."
        }

        val acc = accessories.firstOrNull { isAoaChatAccessory(it) } ?: accessories[0]
        return openAccessory(acc)
    }

    fun connectAccessory(acc: UsbAccessory): String = openAccessory(acc)

    private fun isAoaChatAccessory(acc: UsbAccessory): Boolean {
        return acc.manufacturer.equals("AoaChat", ignoreCase = true) &&
            acc.model.equals("AoaChatAccessory", ignoreCase = true)
    }

    private fun openAccessory(acc: UsbAccessory): String {
        if (isConnected) return "Connected"

        if (!usbManager.hasPermission(acc)) {
            return "USB permission not granted. Re-plug cable or accept permission dialog."
        }

        val fd = try {
            usbManager.openAccessory(acc)
        } catch (e: Exception) {
            return "Failed to open accessory: ${e.message}"
        } ?: return "Failed to open accessory (null file descriptor)."

        accessory = acc
        pfd = fd
        inputStream = FileInputStream(fd.fileDescriptor)
        outputStream = FileOutputStream(fd.fileDescriptor)
        isConnected = true
        shouldRead.set(true)

        onEvent?.invoke("connected", null)

        readThread = Thread { readLoop() }.also { it.start() }
        return "Connected"
    }

    fun send(data: ByteArray): Boolean {
        if (!isConnected) return false
        return try {
            outputStream?.write(data)
            outputStream?.flush()
            true
        } catch (_: Exception) {
            false
        }
    }

    fun disconnect() {
        shouldRead.set(false)
        isConnected = false

        readThread?.interrupt()
        readThread = null

        try { inputStream?.close() } catch (_: Exception) {}
        try { outputStream?.close() } catch (_: Exception) {}
        try { pfd?.close() } catch (_: Exception) {}

        inputStream = null
        outputStream = null
        pfd = null
        accessory = null

        onEvent?.invoke("disconnected", null)
    }

    private fun readLoop() {
        val buffer = ByteArray(64 * 1024)
        val input = inputStream ?: return

        while (shouldRead.get()) {
            try {
                val size = input.read(buffer)
                when {
                    size > 0 -> onEvent?.invoke("data", buffer.copyOf(size))
                    size < 0 -> break
                }
            } catch (_: Exception) {
                if (shouldRead.get()) {
                    try { Thread.sleep(50) } catch (_: InterruptedException) { break }
                }
            }
        }

        if (isConnected) {
            isConnected = false
            onEvent?.invoke("disconnected", null)
        }
    }
}
