// macOS AOA 2.0 host over IOKit — mirrors android_modem Kotlin handshake.
// Identity strings match packages/neo_protocol AoaIdentity (NeoMessaging/NeoOne/1.0).

import Foundation
import FlutterMacOS
import IOKit
import IOKit.usb
import IOKit.usb.IOUSBLib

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

private let kAOA_VID: UInt16 = 0x18D1
private let kAOA_PID_ACCESSORY: UInt16 = 0x2D00
private let kAOA_PID_ACCESSORY_ADB: UInt16 = 0x2D01
private let kAOA_PID_AUDIO: UInt16 = 0x2D02
private let kAOA_PID_AUDIO_ADB: UInt16 = 0x2D03
private let kAOA_PID_ACCESSORY_AUDIO: UInt16 = 0x2D04
private let kAOA_PID_ACCESSORY_AUDIO_ADB: UInt16 = 0x2D05

private let kAOA_REQUEST_GET_PROTOCOL: UInt8 = 51
private let kAOA_REQUEST_SEND_STRING: UInt8 = 52
private let kAOA_REQUEST_START: UInt8 = 53

private let kAOA_STRING_MANUFACTURER: UInt16 = 0
private let kAOA_STRING_MODEL: UInt16 = 1
private let kAOA_STRING_DESCRIPTION: UInt16 = 2
private let kAOA_STRING_VERSION: UInt16 = 3
private let kAOA_STRING_URI: UInt16 = 4
private let kAOA_STRING_SERIAL: UInt16 = 5

/// Must match packages/neo_protocol/lib/src/constants/aoa_identity.dart
private enum AoaIdentity {
    static let manufacturer = "NeoMessaging"
    static let model = "NeoOne"
    static let description = "Neo One Messaging Accessory"
    static let version = "1.0"
    static let uri = ""
    static let serial = ""
}

enum AoaHostEvent {
    case connected
    case disconnected
    case data(FlutterStandardTypedData)
}

final class AoaUsbHostManager {
    var onEvent: ((AoaHostEvent) -> Void)?

    private(set) var isConnected = false

    private var deviceInterface: UnsafeMutablePointer<UnsafeMutablePointer<IOUSBDeviceStruct320>>?
    private var bulkInPipe: UInt8 = 0
    private var bulkOutPipe: UInt8 = 0
    private var interfaceInterface: UnsafeMutablePointer<UnsafeMutablePointer<IOUSBInterfaceStruct300>>?
    private var readThread: Thread?
    private var shouldRead = false
    private let handshakeLock = NSLock()

    /// Scan for an AOA accessory or perform handshake on a connected Android device.
    func scanAndConnect() {
        handshakeLock.lock()
        defer { handshakeLock.unlock() }

        if isConnected {
            onEvent?(.connected)
            return
        }

        if let iface = findAccessoryInterface() {
            _ = openAccessory(interface: iface)
            return
        }

        guard let (dev, _, _) = findAndroidDevice() else {
            return
        }

        let handshakeOk = performAOAHandshake(device: dev)
        IOObjectRelease(dev)
        guard handshakeOk else { return }

        for _ in 0..<10 {
            Thread.sleep(forTimeInterval: 0.5)
            if let iface = findAccessoryInterface() {
                _ = openAccessory(interface: iface)
                return
            }
        }
    }

    func send(data: Data) -> Bool {
        guard isConnected, let iface = interfaceInterface else { return false }
        var mutableData = [UInt8](data)
        let size = UInt32(mutableData.count)
        let kr = iface.pointee.pointee.WritePipe(iface, bulkOutPipe, &mutableData, size)
        return kr == kIOReturnSuccess
    }

    func disconnect() {
        releaseResources(notify: true)
    }

    private func releaseResources(notify: Bool) {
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
        if notify {
            onEvent?(.disconnected)
        }
    }

    // MARK: - Device discovery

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

    private func findAndroidDevice() -> (io_service_t, UInt16, UInt16)? {
        let androidVIDs: [UInt16] = [
            0x18D1, 0x04E8, 0x22D9, 0x2717, 0x1BBB,
            0x0FCE, 0x0BB4, 0x1004, 0x12D1, 0x2A45,
        ]
        let matchDict = IOServiceMatching(kIOUSBDeviceClassName) as NSMutableDictionary
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMasterPortDefault, matchDict, &iterator) == kIOReturnSuccess else {
            return nil
        }
        defer { IOObjectRelease(iterator) }

        var service = IOIteratorNext(iterator)
        while service != 0 {
            if let vID = getUSBPropertyAsUInt16(service: service, key: kUSBVendorID),
               let pID = getUSBPropertyAsUInt16(service: service, key: kUSBProductID),
               androidVIDs.contains(vID) {
                return (service, vID, pID)
            }
            IOObjectRelease(service)
            service = IOIteratorNext(iterator)
        }
        return nil
    }

    private func findUSBDevice(vid: UInt16, pid: UInt16) -> io_service_t? {
        let matchDict = IOServiceMatching(kIOUSBDeviceClassName) as NSMutableDictionary
        matchDict[kUSBVendorID] = vid
        matchDict[kUSBProductID] = pid
        let service = IOServiceGetMatchingService(kIOMasterPortDefault, matchDict)
        return service != 0 ? service : nil
    }

    private func getUSBProperty(service: io_service_t, key: String) -> Any? {
        IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    }

    private func getUSBPropertyAsUInt16(service: io_service_t, key: String) -> UInt16? {
        guard let value = getUSBProperty(service: service, key: key) else { return nil }
        if let intVal = value as? Int { return UInt16(intVal) }
        if let numVal = value as? NSNumber { return numVal.uint16Value }
        return nil
    }

    // MARK: - AOA handshake

    private func performAOAHandshake(device: io_service_t) -> Bool {
        guard let devIface = openDeviceInterface(service: device) else { return false }
        defer {
            devIface.pointee.pointee.USBDeviceClose(devIface)
            devIface.pointee.pointee.Release(devIface)
        }

        var kr = devIface.pointee.pointee.USBDeviceOpen(devIface)
        guard kr == kIOReturnSuccess || kr == kIOReturnExclusiveAccess else { return false }

        var version: UInt16 = 0
        withUnsafeMutablePointer(to: &version) { versionPtr in
            var request = IOUSBDevRequest(
                bmRequestType: 0xC0,
                bRequest: kAOA_REQUEST_GET_PROTOCOL,
                wValue: 0, wIndex: 0,
                wLength: 2,
                pData: versionPtr,
                wLenDone: 0
            )
            kr = devIface.pointee.pointee.DeviceRequest(devIface, &request)
        }
        guard kr == kIOReturnSuccess, version >= 1 else { return false }

        let strings: [(UInt16, String)] = [
            (kAOA_STRING_MANUFACTURER, AoaIdentity.manufacturer),
            (kAOA_STRING_MODEL, AoaIdentity.model),
            (kAOA_STRING_DESCRIPTION, AoaIdentity.description),
            (kAOA_STRING_VERSION, AoaIdentity.version),
            (kAOA_STRING_URI, AoaIdentity.uri),
            (kAOA_STRING_SERIAL, AoaIdentity.serial),
        ]
        for (index, str) in strings {
            if !sendAOAString(devIface: devIface, index: index, string: str) {
                return false
            }
        }

        var startRequest = IOUSBDevRequest(
            bmRequestType: 0x40,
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

    // MARK: - Open accessory

    @discardableResult
    private func openAccessory(interface iface: io_service_t) -> Bool {
        defer { IOObjectRelease(iface) }
        guard let devIface = openDeviceInterface(service: iface) else { return false }

        var kr = devIface.pointee.pointee.USBDeviceOpen(devIface)
        guard kr == kIOReturnSuccess || kr == kIOReturnExclusiveAccess else {
            devIface.pointee.pointee.Release(devIface)
            return false
        }

        guard let bulkIface = findBulkInterface(device: devIface) else {
            devIface.pointee.pointee.USBDeviceClose(devIface)
            devIface.pointee.pointee.Release(devIface)
            return false
        }

        kr = bulkIface.pointee.pointee.USBInterfaceOpen(bulkIface)
        guard kr == kIOReturnSuccess else {
            bulkIface.pointee.pointee.Release(bulkIface)
            devIface.pointee.pointee.USBDeviceClose(devIface)
            devIface.pointee.pointee.Release(devIface)
            return false
        }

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
                if direction == kUSBIn { inPipe = i }
                if direction == kUSBOut { outPipe = i }
            }
        }

        guard inPipe != 0, outPipe != 0 else {
            bulkIface.pointee.pointee.USBInterfaceClose(bulkIface)
            bulkIface.pointee.pointee.Release(bulkIface)
            devIface.pointee.pointee.USBDeviceClose(devIface)
            devIface.pointee.pointee.Release(devIface)
            return false
        }

        deviceInterface = devIface
        interfaceInterface = bulkIface
        bulkInPipe = inPipe
        bulkOutPipe = outPipe
        isConnected = true
        shouldRead = true

        onEvent?(.connected)

        readThread = Thread { [weak self] in self?.readLoop() }
        readThread?.start()
        return true
    }

    // MARK: - Read loop

    private func readLoop() {
        let bufferSize = 64 * 1024
        var buffer = [UInt8](repeating: 0, count: bufferSize)

        while shouldRead {
            guard let iface = interfaceInterface else { break }
            var size = UInt32(bufferSize)
            let kr = iface.pointee.pointee.ReadPipe(iface, bulkInPipe, &buffer, &size)

            if kr == kIOReturnSuccess && size > 0 {
                let data = Data(buffer[0..<Int(size)])
                onEvent?(.data(FlutterStandardTypedData(bytes: data)))
            } else if kr == kIOReturnNoDevice || kr == kIOReturnNotOpen {
                releaseResources(notify: true)
                break
            } else if kr != kIOReturnSuccess {
                Thread.sleep(forTimeInterval: 0.05)
            }
        }
    }

    // MARK: - IOKit helpers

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
        defer { IODestroyPlugInInterface(plugInPtr) }

        var deviceInterface: UnsafeMutablePointer<UnsafeMutablePointer<IOUSBDeviceStruct320>>?
        let usbDeviceUUID = kIOUSBDeviceInterfaceID320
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
