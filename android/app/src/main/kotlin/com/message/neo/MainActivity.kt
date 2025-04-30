package com.message.neo

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterActivity() {

    private val USB_CHANNEL = "usb_connection"
    private var eventSink: EventChannel.EventSink? = null

    private val usbReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == "android.hardware.usb.action.USB_STATE") {
                val connected = intent.extras?.getBoolean("connected") ?: false
                eventSink?.success(connected)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: io.flutter.embedding.engine.FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, USB_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    // Register the receiver when Flutter starts listening
                    val filter = IntentFilter("android.hardware.usb.action.USB_STATE")
                    registerReceiver(usbReceiver, filter)
                }

                override fun onCancel(arguments: Any?) {
                    // Unregister when Flutter cancels listening
                    unregisterReceiver(usbReceiver)
                    eventSink = null
                }
            }
        )
    }
}
