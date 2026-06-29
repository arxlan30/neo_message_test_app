import Cocoa
import FlutterMacOS

/// macOS AOA host plugin — platform channels match Android modem app.
///
/// MethodChannel `neo_aoa_host/methods` — connect, sendData, disconnect
/// EventChannel  `neo_aoa_host/data`   — raw bytes from NEO accessory
/// Method callbacks: onAccessoryConnected, onAccessoryDisconnected
class NeoAoaHostPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  private static let methodChannelName = "neo_aoa_host/methods"
  private static let eventChannelName = "neo_aoa_host/data"

  private var methodChannel: FlutterMethodChannel?
  private var eventSink: FlutterEventSink?
  private var usbManager: AoaUsbHostManager?
  private let workQueue = DispatchQueue(label: "com.neo.modem.macos.aoa", qos: .userInitiated)

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = NeoAoaHostPlugin()
    let method = FlutterMethodChannel(
      name: methodChannelName,
      binaryMessenger: registrar.messenger
    )
    let events = FlutterEventChannel(
      name: eventChannelName,
      binaryMessenger: registrar.messenger
    )
    instance.methodChannel = method
    registrar.addMethodCallDelegate(instance, channel: method)
    events.setStreamHandler(instance)

    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
      instance.scanConnectedDevices()
    }
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "connect":
      scanConnectedDevices()
      if usbManager?.isConnected == true {
        notifyFlutter("onAccessoryConnected")
      }
      result(nil)

    case "sendData":
      guard let manager = usbManager, manager.isConnected,
            let args = call.arguments as? [String: Any],
            let bytes = args["bytes"] as? FlutterStandardTypedData else {
        result(FlutterError(code: "NOT_CONNECTED", message: "AOA not connected", details: nil))
        return
      }
      workQueue.async {
        _ = manager.send(data: bytes.data)
        DispatchQueue.main.async { result(nil) }
      }

    case "disconnect":
      workQueue.async { [weak self] in
        self?.usbManager?.disconnect()
        self?.usbManager = nil
        DispatchQueue.main.async {
          self?.notifyFlutter("onAccessoryDisconnected")
          result(nil)
        }
      }

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    eventSink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    return nil
  }

  private func scanConnectedDevices() {
    workQueue.async { [weak self] in
      guard let self else { return }
      if self.usbManager == nil {
        let manager = AoaUsbHostManager()
        manager.onEvent = { [weak self] event in
          self?.handleUsbEvent(event)
        }
        self.usbManager = manager
      }
      self.usbManager?.scanAndConnect()
    }
  }

  private func handleUsbEvent(_ event: AoaHostEvent) {
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      switch event {
      case .connected:
        self.notifyFlutter("onAccessoryConnected")
      case .disconnected:
        self.notifyFlutter("onAccessoryDisconnected")
      case .data(let typedData):
        self.eventSink?(typedData.data)
      }
    }
  }

  private func notifyFlutter(_ method: String) {
    methodChannel?.invokeMethod(method, arguments: nil)
  }
}
