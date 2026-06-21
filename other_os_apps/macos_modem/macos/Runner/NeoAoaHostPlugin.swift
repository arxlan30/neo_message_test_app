import Cocoa
import FlutterMacOS

/// macOS AOA host plugin — platform channels match Android/Windows modem apps.
///
/// Full IOKit/libusb bulk I/O is not yet implemented; `connect` returns a clear
/// error until USB support is added. UI and TCP bridge can still be tested.
class NeoAoaHostPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  private static let methodChannelName = "neo_aoa_host/methods"
  private static let eventChannelName = "neo_aoa_host/data"

  private var eventSink: FlutterEventSink?
  private var connected = false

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
    registrar.addMethodCallDelegate(instance, channel: method)
    events.setStreamHandler(instance)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "connect":
      // TODO(aoa-native): IOKit USB host + AOA handshake (NeoMessaging/NeoOne/1.0)
      connected = false
      result(FlutterError(
        code: "AOA_CONNECT_FAILED",
        message: "macOS USB AOA not yet implemented. Install libusb/IOKit support.",
        details: nil
      ))
    case "sendData":
      guard connected, let args = call.arguments as? [String: Any],
            let bytes = args["bytes"] as? FlutterStandardTypedData else {
        result(FlutterError(code: "NOT_CONNECTED", message: "AOA not connected", details: nil))
        return
      }
      _ = bytes.data
      result(nil)
    case "disconnect":
      connected = false
      result(nil)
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
}
