public enum DockOrientation: Equatable {
    case bottom, left, right, unknown

    public init(preference: String?) {
        switch preference {
        case nil, "bottom": self = .bottom
        case "left": self = .left
        case "right": self = .right
        default: self = .unknown
        }
    }
}

public enum PermissionWording: Equatable {
    case accessibility, accessibilityOrDeviceControl

    public init(macOSMajorVersion: Int) {
        self = macOSMajorVersion >= 26 ? .accessibilityOrDeviceControl : .accessibility
    }

    public var settingsName: String {
        switch self {
        case .accessibility: return "Accessibility"
        case .accessibilityOrDeviceControl: return "Accessibility (or Device Control and Data Access)"
        }
    }
}

public enum TapHealth: Equatable {
    case checking, paused, sleeping
    case instanceConflict(String), instanceLockBusy, instanceLockUnavailable
    case unsupportedOrientation(DockOrientation)
    case missingPermission, authorizationMismatch
    case missingDock, creationFailed, disabled, attached
}

public enum TapObservation: Equatable {
    case absent, enabled, disabled, creationFailed
}

public func tapHealth(paused: Bool, sleeping: Bool, instance: InstanceDisposition,
                      orientation: DockOrientation, accessibilityTrusted: Bool,
                      postEventAllowed: Bool, previouslyAttached: Bool, dockAvailable: Bool,
                      tap: TapObservation) -> TapHealth {
    switch instance {
    case .proceed: break
    case .conflict(let id): return .instanceConflict(id)
    case .leaseBusy, .revealExisting: return .instanceLockBusy
    case .leaseUnavailable: return .instanceLockUnavailable
    }
    if sleeping { return .sleeping }
    if paused { return .paused }
    if orientation != .bottom { return .unsupportedOrientation(orientation) }
    if !accessibilityTrusted {
        return postEventAllowed || previouslyAttached ? .authorizationMismatch : .missingPermission
    }
    if !dockAvailable { return .missingDock }
    switch tap {
    case .absent: return .checking
    case .enabled: return .attached
    case .disabled: return .disabled
    case .creationFailed: return postEventAllowed ? .creationFailed : .authorizationMismatch
    }
}

public struct TapRetry {
    private var failureCount = 0
    public private(set) var deadline: Double = 0

    public init() {}

    public func isReady(at uptime: Double) -> Bool { uptime >= deadline }

    public mutating func recordFailure(at uptime: Double) {
        let delays: [Double] = [1, 2, 4, 8, 16, 30]
        deadline = uptime + delays[failureCount]
        failureCount = min(failureCount + 1, delays.count - 1)
    }

    public mutating func reset() {
        failureCount = 0
        deadline = 0
    }
}
