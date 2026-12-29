// Adapted from dji-vibe-mic's USB input path (MIT, © 2026 Misakago).
import AppKit
import IOKit
import IOKit.hid
import RemoteCore

@MainActor
final class Receiver {
    static let vendor = 0x2ca3
    /// DJI Mic Mini 2S USB receiver Product IDs: 0x4015 (2-ch) and 0x4115 (4-ch / quadraphonic).
    static let productIDs: [Int] = [0x4015, 0x4115]

    static func isSupportedProduct(_ product: Int) -> Bool {
        productIDs.contains(product)
    }

    static func matchingDictionaries(location: UInt32? = nil) -> [[String: Any]] {
        productIDs.map { product in
            var filter: [String: Any] = [
                kIOHIDVendorIDKey: vendor,
                kIOHIDProductIDKey: product,
                kIOHIDTransportKey: "USB",
                kIOHIDPrimaryUsagePageKey: 12,
                kIOHIDPrimaryUsageKey: 1,
            ]
            if let location { filter[kIOHIDLocationIDKey] = location }
            return filter
        }
    }
    private let status: (DeviceStatus) -> Void
    private let tap: () -> Void
    private var timer: Timer?
    private var manager: IOHIDManager?
    private var source: IOHIDDevice?
    private var port: UInt32?
    private var pulse = Pulse()
    private var origin: (pid: pid_t, time: Int)?
    private var lastStatus: DeviceStatus?

    init(status: @escaping (DeviceStatus) -> Void, tap: @escaping () -> Void) {
        self.status = status
        self.tap = tap
    }

    func start() {
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
        refresh()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        close()
        lastStatus = nil
    }

    isolated deinit { stop() }

    private func report(_ value: DeviceStatus) {
        guard lastStatus != value else { return }
        lastStatus = value
        status(value)
    }

    private enum Inventory: Equatable {
        case none, multiple, unavailable, single(UInt32)
    }

    // Enumerate USB hosts first so a second receiver (including mixed 0x4015/0x4115) is never seized for discovery.
    private static func inventory() -> Inventory {
        let filter: [String: Any] = [
            kIOProviderClassKey: "IOUSBHostDevice",
            kIOPropertyMatchKey: ["idVendor": vendor],
        ]
        var iterator: io_iterator_t = IO_OBJECT_NULL
        guard IOServiceGetMatchingServices(kIOMainPortDefault, filter as CFDictionary, &iterator) == KERN_SUCCESS
        else { return .unavailable }
        defer { IOObjectRelease(iterator) }
        var matchedLocation: UInt32?
        while case let device = IOIteratorNext(iterator), device != IO_OBJECT_NULL {
            defer { IOObjectRelease(device) }
            guard let productNumber = IORegistryEntryCreateCFProperty(
                device, "idProduct" as CFString, kCFAllocatorDefault, 0
            )?.takeRetainedValue() as? NSNumber else {
                return .unavailable
            }
            guard isSupportedProduct(productNumber.intValue) else { continue }
            if matchedLocation != nil { return .multiple }
            guard let id = IORegistryEntryCreateCFProperty(
                device, "locationID" as CFString, kCFAllocatorDefault, 0
            )?.takeRetainedValue() as? NSNumber, id.uint32Value != 0 else {
                return .unavailable
            }
            matchedLocation = id.uint32Value
        }
        guard IOIteratorIsValid(iterator) != 0 else { return .unavailable }
        return matchedLocation.map(Inventory.single) ?? .none
    }

    private func refresh() {
        guard timer != nil else { return }
        guard IOHIDCheckAccess(kIOHIDRequestTypeListenEvent) == kIOHIDAccessTypeGranted else {
            close()
            report(.inputMonitoring)
            return
        }
        switch Self.inventory() {
        case .none: close(); report(.waitingForReceiver)
        case .multiple: close(); report(.multipleReceivers)
        case .unavailable: close(); report(.unavailable)
        case .single(let location):
            guard port != location || source == nil else { return }
            close()
            open(location)
        }
    }

    private func open(_ location: UInt32) {
        let hid = IOHIDManagerCreate(kCFAllocatorDefault, 0)
        IOHIDManagerSetDeviceMatchingMultiple(hid, Self.matchingDictionaries(location: location) as CFArray)
        IOHIDManagerSetInputValueMatchingMultiple(hid, [0xe9, 0xea].map {
            [kIOHIDElementUsagePageKey: 12, kIOHIDElementUsageKey: $0]
        } as CFArray)
        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(hid, { context, result, _, device in
            guard let context else { return }
            MainActor.assumeIsolated {
                let owner = Unmanaged<Receiver>.fromOpaque(context).takeUnretainedValue()
                guard owner.manager != nil, owner.source == nil else { return }
                guard result == kIOReturnSuccess else { owner.failed(); return }
                owner.source = device
                owner.pulse.reset(at: Receiver.now)
                owner.report(.connected)
            }
        }, context)
        IOHIDManagerRegisterDeviceRemovalCallback(hid, { context, _, _, device in
            guard let context else { return }
            MainActor.assumeIsolated {
                let owner = Unmanaged<Receiver>.fromOpaque(context).takeUnretainedValue()
                guard owner.source == device else { return }
                owner.source = nil
                owner.origin = nil
                owner.report(.waitingForReceiver)
            }
        }, context)
        IOHIDManagerRegisterInputValueCallback(hid, { context, result, _, value in
            guard let context else { return }
            MainActor.assumeIsolated {
                let owner = Unmanaged<Receiver>.fromOpaque(context).takeUnretainedValue()
                guard result == kIOReturnSuccess else { owner.failed(); return }
                owner.handle(value)
            }
        }, context)
        manager = hid
        port = location
        IOHIDManagerScheduleWithRunLoop(hid, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        guard IOHIDManagerOpen(hid, IOOptionBits(kIOHIDOptionsTypeSeizeDevice)) == kIOReturnSuccess else {
            close()
            report(.retrying)
            return
        }
        if source == nil { report(.connecting) }
    }

    private func failed() {
        source = nil
        origin = nil
        report(.retrying)
    }

    private func close() {
        source = nil
        origin = nil
        port = nil
        guard let manager else { return }
        self.manager = nil
        IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
    }

    private static let clockScale: Double = {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        return Double(info.numer) / Double(info.denom) / 1_000_000
    }()
    private static var now: Int { Int(Double(mach_absolute_time()) * clockScale) }

    private func handle(_ value: IOHIDValue) {
        let element = IOHIDValueGetElement(value)
        guard let source, let port, IOHIDElementGetDevice(element) == source else { return }
        let timestamp = IOHIDValueGetTimeStamp(value)
        let time = timestamp == 0 ? Self.now : Int(Double(timestamp) * Self.clockScale)
        guard let edge = pulse.receive(
            page: IOHIDElementGetUsagePage(element), usage: IOHIDElementGetUsage(element),
            pressed: IOHIDValueGetIntegerValue(value) != 0, at: time, now: Self.now
        ) else { return }
        let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier
        switch edge {
        case .down:
            origin = pid.map { ($0, time) }
        case .tap:
            defer { origin = nil }
            guard let origin, origin.pid == pid, Self.inventory() == .single(port) else { return }
            let elapsed = Double(Self.now - origin.time + 1) / 1000
            let events: [CGEventType] = [
                .leftMouseDown, .rightMouseDown, .otherMouseDown, .keyDown, .keyUp, .flagsChanged, .scrollWheel,
            ]
            guard events.allSatisfy({
                CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) > elapsed
            }) else { return }
            tap()
        }
    }
}
