import Foundation

public enum DockStopEdition: String, CaseIterable {
    case development = "app.dockstop.dev"
    case community = "app.dockstop.community"
    case appStore = "app.dockstop.mas"
    case legacy = "local.stevem.dockstay"
    case probe = "app.dockstop.appstore-probe"
}

public func instanceLockURL(edition: DockStopEdition, applicationSupport: URL?, groupContainer: URL?) -> URL? {
    let directory = groupContainer ?? applicationSupport?.appendingPathComponent(edition.rawValue, isDirectory: true)
    return directory?.appendingPathComponent("filter.lock", isDirectory: false)
}

public struct RunningInstance: Equatable {
    public let pid: Int32
    public let bundleID: String
    public let launchedAt: Double

    public init(pid: Int32, bundleID: String, launchedAt: Double = 0) {
        self.pid = pid
        self.bundleID = bundleID
        self.launchedAt = launchedAt
    }
}

public enum InstanceLeaseStatus: Equatable {
    case owned, busy, unavailable
}

public enum InstanceDisposition: Equatable {
    case proceed
    case revealExisting(Int32)
    case conflict(String)
    case leaseBusy
    case leaseUnavailable
}

public func instanceDisposition(current: RunningInstance, running: [RunningInstance],
                                lease: InstanceLeaseStatus, alreadyOwner: Bool) -> InstanceDisposition {
    let peers = running.filter { $0.pid != current.pid && DockStopEdition(rawValue: $0.bundleID) != nil }
    let earlierPeers = peers.filter {
        ($0.launchedAt, $0.pid) < (current.launchedAt, current.pid)
    }
    if lease != .owned || !alreadyOwner,
       let duplicate = earlierPeers.first(where: { $0.bundleID == current.bundleID }) {
        return .revealExisting(duplicate.pid)
    }
    if let foreignFilter = peers.first(where: {
        $0.bundleID == DockStopEdition.legacy.rawValue || $0.bundleID == DockStopEdition.probe.rawValue
    }) {
        return .conflict(foreignFilter.bundleID)
    }
    let possibleOwners = lease == .owned ? earlierPeers : peers
    if let otherEdition = possibleOwners.first(where: { $0.bundleID != current.bundleID }) {
        return .conflict(otherEdition.bundleID)
    }
    switch lease {
    case .owned: return .proceed
    case .busy: return .leaseBusy
    case .unavailable: return .leaseUnavailable
    }
}
