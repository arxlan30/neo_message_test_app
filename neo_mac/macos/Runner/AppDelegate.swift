// macos/Runner/AppDelegate.swift
// macOS AOA USB Host implementation using IOKit
// This file implements the full AOA handshake and USB bulk transfer communication.

import Cocoa
import FlutterMacOS
import IOKit
import IOKit.usb
import IOKit.usb.IOUSBLib

@main
class AppDelegate: FlutterAppDelegate {

    private var usbManager: AoaUsbManager?
    private var methodChannel: FlutterMethodChannel?
    private var eventChannel: FlutterEventChannel?
    private var eventSink: FlutterEventSink?

    override func applicationDidFinishLaunching(_ notification: Notification) {
        let controller = mainFlutterWindow?.contentViewController as! FlutterViewController

        methodChannel = FlutterMethodChannel(
            name: "com.example.aoa_chat/usb",
            binaryMessenger: controller.engine.binaryMessenger
        )

        eventChannel = FlutterEventChannel(
            name: "com.example.aoa_chat/usb_events",
            binaryMessenger: controller.engine.binaryMessenger
        )
        eventChannel?.setStreamHandler(self)

        methodChannel?.setMethodCallHandler { [weak self] call, result in
            self?.handleMethodCall(call, result: result)
        }
    }

    private func handleMethodCall(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "connectDevice":
            connectDevice(result: result)
        case "sendData":
            if let args = call.arguments as? [String: Any],
               let data = args["data"] as? FlutterStandardTypedData {
                sendData(data: data.data, result: result)
            } else {
                result(FlutterError(code: "BAD_ARGS", message: "Expected data", details: nil))
            }
        case "disconnect":
            usbManager?.disconnect()
            usbManager = nil
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func connectDevice(result: @escaping FlutterResult) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            let manager = AoaUsbManager()
            manager.onEvent = { [weak self] type, data in
                self?.sendEvent(type: type, data: data)
            }
            let connectResult = manager.findAndConnectAOADevice()
            self.usbManager = manager
            DispatchQueue.main.async {
                result(connectResult)
            }
        }
    }

    private func sendData(data: Data, result: @escaping FlutterResult) {
        guard let manager = usbManager, manager.isConnected else {
            result(false)
            return
        }
        DispatchQueue.global(qos: .userInitiated).async {
            let success = manager.send(data: data)
            DispatchQueue.main.async { result(success) }
        }
    }

    private func sendEvent(type: String, data: Any?) {
        DispatchQueue.main.async { [weak self] in
            var event: [String: Any] = ["type": type]
            if let typedData = data as? FlutterStandardTypedData {
                event["data"] = FlutterStandardTypedData(bytes: typedData.data)
            } else if let d = data {
                event["data"] = d
            }
            self?.eventSink?(event)
        }
    }

    override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return true
    }
}

// MARK: - FlutterStreamHandler
extension AppDelegate: FlutterStreamHandler {
    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        return nil
    }
    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        return nil
    }
}
