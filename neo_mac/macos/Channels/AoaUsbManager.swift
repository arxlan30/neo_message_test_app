// macos/Runner/Channels/AoaUsbManager.swift
// Full AOA 2.0 protocol implementation over IOKit on macOS.
// Handles:
//   1. Enumerate USB devices
//   2. AOA version query (control transfer 51)
//   3. Send accessory identification strings (control transfer 52)
//   4. Start accessory mode (control transfer 53)
//   5. Re-enumerate and find the device in accessory mode (VID 0x18D1)
//   6. Claim bulk-in / bulk-out endpoints
//   7. Continuous read loop → sends events to Flutter
//   8. Write (send) arbitrary data

import Foundation
import FlutterMacOS
import IOKit
import IOKit.usb
import IOKit.usb.IOUSBLib

// C macros from IOUSBLib.h / IOCFPlugIn.h are not visible to Swift imports.
private let kIOUSBDeviceUserClientTypeID = CFUUIDGetConstantUUIDWithBytes(
    nil, 0x9d, 0xc7, 0xb7, 0x80, 0x9e, 0xc0, 0x11, 0xD4,
    0xa5, 0x4f, 0x00, 0x0a, 0x27, 0x05, 0x28, 0x61
)
private let kIOUSBInterfaceUserClientTypeID = CFUUIDGetConstantUUIDWithBytes(
    nil, 0x2d, 0x97, 0x86, 0xc6, 0x9e, 0xf3, 0x11, 0xD4,
    0xad, 0x51, 0x00, 0x0a, 0x27, 0x05, 0x28, 0x61
)
private let kIOCFPlugInInterfaceID = CFUUIDGetConstantUUIDWithBytes(
    nil, 0xC2, 0x44, 0xE8, 0x58, 0x10, 0x9C, 0x11, 0xD4,
    0x91, 0xD4, 0x00, 0x50, 0xE4, 0xC6, 0x42, 0x6F
)
private let kIOUSBDeviceInterfaceID320 = CFUUIDGetConstantUUIDWithBytes(
    kCFAllocatorSystemDefault, 0x01, 0xA2, 0xD0, 0xE9, 0x42, 0xF6, 0x4A, 0x87,
    0x8B, 0x8B, 0x77, 0x05, 0x7C, 0x8C, 0xE0, 0xCE
)
private let kIOUSBInterfaceInterfaceID300 = CFUUIDGetConstantUUIDWithBytes(
    nil, 0xBC, 0xEA, 0xAD, 0xDC, 0x88, 0x4D, 0x4F, 0x27,
    0x83, 0x40, 0x36, 0xD6, 0x9F, 0xAB, 0x90, 0xF6
)
private let kIOUSBFindInterfaceDontCare: UInt16 = 0xFFFF

// AOA Vendor ID when device is in accessory mode
private let kAOA_VID: UInt16 = 0x18D1
private let kAOA_PID_ACCESSORY: UInt16         = 0x2D00
private let kAOA_PID_ACCESSORY_ADB: UInt16     = 0x2D01
private let kAOA_PID_AUDIO: UInt16             = 0x2D02
private let kAOA_PID_AUDIO_ADB: UInt16         = 0x2D03
private let kAOA_PID_ACCESSORY_AUDIO: UInt16   = 0x2D04
private let kAOA_PID_ACCESSORY_AUDIO_ADB: UInt16 = 0x2D05

// AOA Control request types
private let kAOA_REQUEST_GET_PROTOCOL: UInt8 = 51
private let kAOA_REQUEST_SEND_STRING:  UInt8 = 52
private let kAOA_REQUEST_START:        UInt8 = 53

// AOA String Indices
private let kAOA_STRING_MANUFACTURER: UInt16 = 0
private let kAOA_STRING_MODEL:        UInt16 = 1
private let kAOA_STRING_DESCRIPTION:  UInt16 = 2
private let kAOA_STRING_VERSION:      UInt16 = 3
private let kAOA_STRING_URI:          UInt16 = 4
private let kAOA_STRING_SERIAL:       UInt16 = 5

class AoaUsbManager {

    var onEvent: ((String, Any?) -> Void)?
    private(set) var isConnected = false

    private var deviceInterface: UnsafeMutablePointer<UnsafeMutablePointer<IOUSBDeviceStruct320>>?
    private var bulkInPipe: UInt8 = 0
    private var bulkOutPipe: UInt8 = 0
    private var interfaceInterface: UnsafeMutablePointer<UnsafeMutablePointer<IOUSBInterfaceStruct300>>?
    private var readThread: Thread?
    private var shouldRead = false

    // MARK: - Public API

    /// Main entry: find Android device, do AOA handshake, connect.
    func findAndConnectAOADevice() -> String {
        // 1. Check if already in accessory mode
        if let iface = findAccessoryInterface() {
            return openAccessory(interface: iface)
        }

        // 2. Find any Android device (broad search) and switch it
        guard let (dev, vid, pid) = findAndroidDevice() else {
            return "No Android device found. Make sure USB debugging / accessory mode is allowed."
        }
        _ = (vid, pid) // suppress unused warning

        // 3. Send AOA handshake
        let handshakeResult = performAOAHandshake(device: dev)
        IOObjectRelease(dev)
        if !handshakeResult {
            return "AOA handshake failed. Device may not support AOA."
        }

        // 4. Wait for device to re-enumerate (up to 5 seconds)
        for _ in 0..<10 {
            Thread.sleep(forTimeInterval: 0.5)
            if let iface = findAccessoryInterface() {
                return openAccessory(interface: iface)
            }
        }
        return "Device did not re-enumerate in accessory mode. Try again."
    }

    func send(data: Data) -> Bool {
        guard isConnected, let iface = interfaceInterface else { return false }
        var mutableData = [UInt8](data)
        let size = UInt32(mutableData.count)
        let kr = iface.pointee.pointee.WritePipe(iface, bulkOutPipe, &mutableData, size)
        return kr == kIOReturnSuccess
    }

    func disconnect() {
        shouldRead = false
        isConnected = false
        if let iface = interfaceInterface {
            iface.pointee.pointee.USBInterfaceClose(iface)
            iface.pointee.pointee.Release(iface)
        }
        interfaceInterface = nil
        if let dev = deviceInterface {
            dev.pointee.pointee.USBDeviceClose(dev)
            dev.pointee.pointee.Release(dev)
        }
        deviceInterface = nil
        onEvent?("disconnected", nil)
    }

    // MARK: - Private: Device discovery

    /// Find a device already in AOA accessory mode
    private func findAccessoryInterface() -> io_service_t? {
        let accessoryPIDs: [UInt16] = [
            kAOA_PID_ACCESSORY, kAOA_PID_ACCESSORY_ADB,
            kAOA_PID_AUDIO, kAOA_PID_AUDIO_ADB,
            kAOA_PID_ACCESSORY_AUDIO, kAOA_PID_ACCESSORY_AUDIO_ADB,
        ]
        for pid in accessoryPIDs {
            if let dev = findUSBDevice(vid: kAOA_VID, pid: pid) {
                return dev
            }
        }
        return nil
    }

    /// Broad Android device scan: known Android VIDs
    private func findAndroidDevice() -> (io_service_t, UInt16, UInt16)? {
        // Common Android manufacturer USB VIDs
        let androidVIDs: [UInt16] = [
            0x18D1, // Google
            0x04E8, // Samsung
            0x22D9, // OPPO/OnePlus
            0x2717, // Xiaomi
            0x1BBB, // Motorola
            0x0FCE, // Sony
            0x0BB4, // HTC
            0x1004, // LG
            0x12D1, // Huawei
            0x2A45, // Meizu
        ]
        // Scan ALL USB devices and match VID
        let matchDict = IOServiceMatching(kIOUSBDeviceClassName) as NSMutableDictionary
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMasterPortDefault, matchDict, &iterator) == kIOReturnSuccess else {
            return nil
        }
        defer { IOObjectRelease(iterator) }

        var service = IOIteratorNext(iterator)
        while service != 0 {
            if let vID = getUSBPropertyAsUInt16(service: service, key: kUSBVendorID),
               let pID = getUSBPropertyAsUInt16(service: service, key: kUSBProductID) {
                if androidVIDs.contains(vID) {
                    // Retain and return — caller must release
                    return (service, vID, pID)
                }
            }
            IOObjectRelease(service)
            service = IOIteratorNext(iterator)
        }
        return nil
    }

    private func findUSBDevice(vid: UInt16, pid: UInt16) -> io_service_t? {
        let matchDict = IOServiceMatching(kIOUSBDeviceClassName) as NSMutableDictionary
        matchDict[kUSBVendorID]  = vid
        matchDict[kUSBProductID] = pid
        let service = IOServiceGetMatchingService(kIOMasterPortDefault, matchDict)
        return service != 0 ? service : nil
    }

    private func getUSBProperty(service: io_service_t, key: String) -> Any? {
        return IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    }

    private func getUSBPropertyAsUInt16(service: io_service_t, key: String) -> UInt16? {
        guard let value = getUSBProperty(service: service, key: key) else { return nil }
        if let intVal = value as? Int { return UInt16(intVal) }
        if let numVal = value as? NSNumber { return numVal.uint16Value }
        return nil
    }

    // MARK: - Private: AOA Handshake

    private func performAOAHandshake(device: io_service_t) -> Bool {
        guard let devIface = openDeviceInterface(service: device) else {
            return false
        }
        defer {
            devIface.pointee.pointee.USBDeviceClose(devIface)
            devIface.pointee.pointee.Release(devIface)
        }

        // Open device
        var kr = devIface.pointee.pointee.USBDeviceOpen(devIface)
        guard kr == kIOReturnSuccess || kr == kIOReturnExclusiveAccess else {
            return false
        }

        // Step 1: Get AOA protocol version
        var version: UInt16 = 0
        withUnsafeMutablePointer(to: &version) { versionPtr in
            var request = IOUSBDevRequest(
                bmRequestType: 0xC0,           // Device-to-host, Vendor, Device
                bRequest: kAOA_REQUEST_GET_PROTOCOL,
                wValue: 0, wIndex: 0,
                wLength: 2,
                pData: versionPtr,
                wLenDone: 0
            )
            kr = devIface.pointee.pointee.DeviceRequest(devIface, &request)
        }
        guard kr == kIOReturnSuccess, version >= 1 else {
            return false
        }

        // Step 2: Send identification strings
        let strings: [(UInt16, String)] = [
            (kAOA_STRING_MANUFACTURER, "AoaChat"),
            (kAOA_STRING_MODEL,        "AoaChatAccessory"),
            (kAOA_STRING_DESCRIPTION,  "AOA USB Chat"),
            (kAOA_STRING_VERSION,      "1.0"),
            (kAOA_STRING_URI,          "https://example.com"),
            (kAOA_STRING_SERIAL,       "000001"),
        ]
        for (index, str) in strings {
            if !sendAOAString(devIface: devIface, index: index, string: str) {
                return false
            }
        }

        // Step 3: Start accessory mode
        var startRequest = IOUSBDevRequest(
            bmRequestType: 0x40,           // Host-to-device, Vendor, Device
            bRequest: kAOA_REQUEST_START,
            wValue: 0, wIndex: 0,
            wLength: 0,
            pData: nil,
            wLenDone: 0
        )
        kr = devIface.pointee.pointee.DeviceRequest(devIface, &startRequest)
        return kr == kIOReturnSuccess
    }

    private func sendAOAString(
        devIface: UnsafeMutablePointer<UnsafeMutablePointer<IOUSBDeviceStruct320>>,
        index: UInt16,
        string: String
    ) -> Bool {
        var bytes = Array(string.utf8) + [0]
        let byteCount = UInt16(bytes.count)
        return bytes.withUnsafeMutableBufferPointer { buffer in
            guard let baseAddress = buffer.baseAddress else { return false }
            var request = IOUSBDevRequest(
                bmRequestType: 0x40,
                bRequest: kAOA_REQUEST_SEND_STRING,
                wValue: 0,
                wIndex: index,
                wLength: byteCount,
                pData: baseAddress,
                wLenDone: 0
            )
            let kr = devIface.pointee.pointee.DeviceRequest(devIface, &request)
            return kr == kIOReturnSuccess
        }
    }

    // MARK: - Private: Open accessory & bulk pipes

    private func openAccessory(interface iface: io_service_t) -> String {
        defer { IOObjectRelease(iface) }
        guard let devIface = openDeviceInterface(service: iface) else {
            return "Failed to open device interface"
        }

        var kr = devIface.pointee.pointee.USBDeviceOpen(devIface)
        guard kr == kIOReturnSuccess || kr == kIOReturnExclusiveAccess else {
            devIface.pointee.pointee.Release(devIface)
            return "Cannot open USB device (kr=\(kr))"
        }

        guard let bulkIface = findBulkInterface(device: devIface) else {
            devIface.pointee.pointee.USBDeviceClose(devIface)
            devIface.pointee.pointee.Release(devIface)
            return "No bulk interface found on accessory device"
        }

        kr = bulkIface.pointee.pointee.USBInterfaceOpen(bulkIface)
        guard kr == kIOReturnSuccess else {
            bulkIface.pointee.pointee.Release(bulkIface)
            devIface.pointee.pointee.USBDeviceClose(devIface)
            devIface.pointee.pointee.Release(devIface)
            return "Cannot open USB interface (kr=\(kr))"
        }

        // Find bulk-in and bulk-out pipe numbers
        var numPipes: UInt8 = 0
        bulkIface.pointee.pointee.GetNumEndpoints(bulkIface, &numPipes)

        var inPipe: UInt8 = 0
        var outPipe: UInt8 = 0

        for i: UInt8 in 1...numPipes {
            var direction: UInt8 = 0
            var number: UInt8 = 0
            var transferType: UInt8 = 0
            var maxPacketSize: UInt16 = 0
            var interval: UInt8 = 0
            bulkIface.pointee.pointee.GetPipeProperties(
                bulkIface, i, &direction, &number, &transferType, &maxPacketSize, &interval
            )
            if transferType == kUSBBulk {
                if direction == kUSBIn  { inPipe = i }
                if direction == kUSBOut { outPipe = i }
            }
        }

        guard inPipe != 0, outPipe != 0 else {
            bulkIface.pointee.pointee.USBInterfaceClose(bulkIface)
            bulkIface.pointee.pointee.Release(bulkIface)
            devIface.pointee.pointee.USBDeviceClose(devIface)
            devIface.pointee.pointee.Release(devIface)
            return "Could not find bulk IN/OUT endpoints"
        }

        self.deviceInterface   = devIface
        self.interfaceInterface = bulkIface
        self.bulkInPipe  = inPipe
        self.bulkOutPipe = outPipe
        self.isConnected = true
        self.shouldRead  = true

        onEvent?("connected", nil)

        // Start background read loop
        readThread = Thread { [weak self] in self?.readLoop() }
        readThread?.start()

        return "Connected"
    }

    // MARK: - Private: Continuous read loop

    private func readLoop() {
        let bufferSize = 64 * 1024  // 64 KB
        var buffer = [UInt8](repeating: 0, count: bufferSize)

        while shouldRead {
            guard let iface = interfaceInterface else { break }
            var size = UInt32(bufferSize)
            let kr = iface.pointee.pointee.ReadPipe(iface, bulkInPipe, &buffer, &size)

            if kr == kIOReturnSuccess && size > 0 {
                let data = Data(buffer[0..<Int(size)])
                onEvent?("data", FlutterStandardTypedData(bytes: data))
            } else if kr == kIOReturnNoDevice || kr == kIOReturnNotOpen {
                isConnected = false
                onEvent?("disconnected", nil)
                break
            } else if kr != kIOReturnSuccess {
                // Transient error — small sleep and retry
                Thread.sleep(forTimeInterval: 0.05)
            }
        }
    }

    // MARK: - Private: IOKit helpers

    private func openDeviceInterface(
        service: io_service_t
    ) -> UnsafeMutablePointer<UnsafeMutablePointer<IOUSBDeviceStruct320>>? {
        var plugInInterface: UnsafeMutablePointer<UnsafeMutablePointer<IOCFPlugInInterface>?>?
        var score: Int32 = 0

        let kr = IOCreatePlugInInterfaceForService(
            service,
            kIOUSBDeviceUserClientTypeID,
            kIOCFPlugInInterfaceID,
            &plugInInterface,
            &score
        )
        guard kr == kIOReturnSuccess,
              let plugInPtr = plugInInterface,
              let plug = plugInPtr.pointee else { return nil }
        defer {
            IODestroyPlugInInterface(plugInPtr)
        }

        var deviceInterface: UnsafeMutablePointer<UnsafeMutablePointer<IOUSBDeviceStruct320>>?
        let usbDeviceUUID = kIOUSBDeviceInterfaceID320
        // QueryInterface expects the plugin handle (**) as its first argument.
        let res = withUnsafeMutablePointer(to: &deviceInterface) {
            $0.withMemoryRebound(to: Optional<LPVOID>.self, capacity: 1) { ptr in
                plug.pointee.QueryInterface(
                    plugInPtr,
                    CFUUIDGetUUIDBytes(usbDeviceUUID),
                    ptr
                )
            }
        }
        guard res == S_OK else { return nil }
        return deviceInterface
    }

    private func findBulkInterface(
        device: UnsafeMutablePointer<UnsafeMutablePointer<IOUSBDeviceStruct320>>
    ) -> UnsafeMutablePointer<UnsafeMutablePointer<IOUSBInterfaceStruct300>>? {
        var request = IOUSBFindInterfaceRequest(
            bInterfaceClass: kIOUSBFindInterfaceDontCare,
            bInterfaceSubClass: kIOUSBFindInterfaceDontCare,
            bInterfaceProtocol: kIOUSBFindInterfaceDontCare,
            bAlternateSetting: kIOUSBFindInterfaceDontCare
        )
        var iterator: io_iterator_t = 0
        device.pointee.pointee.CreateInterfaceIterator(device, &request, &iterator)
        defer { IOObjectRelease(iterator) }

        var iface = IOIteratorNext(iterator)
        while iface != 0 {
            var plugInInterface: UnsafeMutablePointer<UnsafeMutablePointer<IOCFPlugInInterface>?>?
            var score: Int32 = 0
            let kr = IOCreatePlugInInterfaceForService(
                iface,
                kIOUSBInterfaceUserClientTypeID,
                kIOCFPlugInInterfaceID,
                &plugInInterface,
                &score
            )
            IOObjectRelease(iface)
            guard kr == kIOReturnSuccess,
                  let plugInPtr = plugInInterface,
                  let plug = plugInPtr.pointee else {
                iface = IOIteratorNext(iterator)
                continue
            }

            var ifaceInterface: UnsafeMutablePointer<UnsafeMutablePointer<IOUSBInterfaceStruct300>>?
            let usbIfaceUUID = kIOUSBInterfaceInterfaceID300
            let res = withUnsafeMutablePointer(to: &ifaceInterface) {
                $0.withMemoryRebound(to: Optional<LPVOID>.self, capacity: 1) { ptr in
                    plug.pointee.QueryInterface(
                        plugInPtr,
                        CFUUIDGetUUIDBytes(usbIfaceUUID),
                        ptr
                    )
                }
            }
            IODestroyPlugInInterface(plugInPtr)

            if res == S_OK, let result = ifaceInterface {
                return result
            }
            iface = IOIteratorNext(iterator)
        }
        return nil
    }
}
