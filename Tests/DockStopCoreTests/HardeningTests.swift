import Foundation
import XCTest
import DockStopCore

final class HardeningTests: XCTestCase {
    private let dev = RunningInstance(pid: 20, bundleID: "app.dockstop.dev", launchedAt: 2)

    func testSameEditionRevealsExistingEvenIfDuplicateAcquiredLockFirst() {
        let older = RunningInstance(pid: 90, bundleID: dev.bundleID, launchedAt: 1)
        for lease in [InstanceLeaseStatus.owned, .busy, .unavailable] {
            XCTAssertEqual(instanceDisposition(current: dev, running: [dev, older], lease: lease, alreadyOwner: false),
                           .revealExisting(90))
        }
    }

    func testCrossEditionAndLegacyConflicts() {
        for id in ["app.dockstop.community", "app.dockstop.mas", "local.stevem.dockstay"] {
            let other = RunningInstance(pid: 1, bundleID: id, launchedAt: 1)
            XCTAssertEqual(instanceDisposition(current: dev, running: [other], lease: .owned, alreadyOwner: false),
                           .conflict(id))
        }
        let contender = RunningInstance(pid: 30, bundleID: "app.dockstop.mas", launchedAt: 3)
        XCTAssertEqual(instanceDisposition(current: dev, running: [contender], lease: .owned, alreadyOwner: false), .proceed)
        XCTAssertEqual(instanceDisposition(current: contender, running: [dev], lease: .busy, alreadyOwner: false),
                       .conflict(dev.bundleID))
        XCTAssertEqual(instanceDisposition(current: dev, running: [contender], lease: .owned, alreadyOwner: true), .proceed)
        let legacy = RunningInstance(pid: 30, bundleID: "local.stevem.dockstay", launchedAt: 3)
        XCTAssertEqual(instanceDisposition(current: dev, running: [legacy], lease: .owned, alreadyOwner: true),
                       .conflict(legacy.bundleID))
    }

    func testUnknownProcessesDoNotBlockButMissingLeaseFailsClosed() {
        let running = [dev, RunningInstance(pid: 1, bundleID: "com.apple.dock")]
        XCTAssertEqual(instanceDisposition(current: dev, running: running, lease: .owned, alreadyOwner: false), .proceed)
        XCTAssertEqual(instanceDisposition(current: dev, running: running, lease: .busy, alreadyOwner: false), .leaseBusy)
        XCTAssertEqual(instanceDisposition(current: dev, running: running, lease: .unavailable, alreadyOwner: false), .leaseUnavailable)
    }

    func testInstanceLockUsesCommonAppGroupOrPerEditionApplicationSupport() {
        let support = URL(fileURLWithPath: "/sandbox/Data/Library/Application Support", isDirectory: true)
        let group = URL(fileURLWithPath: "/Group Containers/shared", isDirectory: true)
        XCTAssertEqual(instanceLockURL(edition: .appStore, applicationSupport: support, groupContainer: nil)?.path,
                       "/sandbox/Data/Library/Application Support/app.dockstop.mas/filter.lock")
        XCTAssertEqual(instanceLockURL(edition: .development, applicationSupport: support, groupContainer: nil)?.path,
                       "/sandbox/Data/Library/Application Support/app.dockstop.dev/filter.lock")
        for edition in [DockStopEdition.appStore, .community, .development] {
            XCTAssertEqual(instanceLockURL(edition: edition, applicationSupport: nil, groupContainer: group)?.path,
                           "/Group Containers/shared/filter.lock")
        }
        XCTAssertNil(instanceLockURL(edition: .appStore, applicationSupport: nil, groupContainer: nil))
    }

    func testPerEditionOwnersResolveAConflictAfterPeerDiscovery() {
        let store = RunningInstance(pid: 21, bundleID: DockStopEdition.appStore.rawValue, launchedAt: dev.launchedAt)
        XCTAssertEqual(instanceDisposition(current: dev, running: [], lease: .owned, alreadyOwner: false), .proceed)
        XCTAssertEqual(instanceDisposition(current: store, running: [], lease: .owned, alreadyOwner: false), .proceed)
        XCTAssertEqual(instanceDisposition(current: store, running: [dev], lease: .owned, alreadyOwner: true),
                       .conflict(dev.bundleID))
        XCTAssertEqual(instanceDisposition(current: dev, running: [store], lease: .owned, alreadyOwner: true), .proceed)
        XCTAssertEqual(instanceDisposition(current: store, running: [], lease: .owned, alreadyOwner: false), .proceed)
    }

    func testDockOrientationAndPermissionWording() {
        XCTAssertEqual(DockOrientation(preference: nil), .bottom)
        XCTAssertEqual(DockOrientation(preference: "bottom"), .bottom)
        XCTAssertEqual(DockOrientation(preference: "left"), .left)
        XCTAssertEqual(DockOrientation(preference: "right"), .right)
        XCTAssertEqual(DockOrientation(preference: "unexpected"), .unknown)
        XCTAssertEqual(PermissionWording(macOSMajorVersion: 15).settingsName, "Accessibility")
        XCTAssertTrue(PermissionWording(macOSMajorVersion: 26).settingsName.contains("Device Control and Data Access"))
    }

    func testHealthSeparatesGatesAndTapOutcomes() {
        func health(paused: Bool = false, sleeping: Bool = false, instance: InstanceDisposition = .proceed,
                    orientation: DockOrientation = .bottom, trusted: Bool = true, post: Bool = true,
                    previouslyAttached: Bool = false, dock: Bool = true, tap: TapObservation = .enabled) -> TapHealth {
            tapHealth(paused: paused, sleeping: sleeping, instance: instance, orientation: orientation,
                      accessibilityTrusted: trusted, postEventAllowed: post, previouslyAttached: previouslyAttached,
                      dockAvailable: dock, tap: tap)
        }
        XCTAssertEqual(health(), .attached)
        XCTAssertEqual(health(tap: .absent), .checking)
        XCTAssertEqual(health(tap: .disabled), .disabled)
        XCTAssertEqual(health(tap: .creationFailed), .creationFailed)
        XCTAssertEqual(health(post: false, tap: .creationFailed), .authorizationMismatch)
        XCTAssertEqual(health(post: false), .attached, "Post-event preflight is not an attachment gate")
        XCTAssertEqual(health(trusted: false, post: false), .missingPermission)
        XCTAssertEqual(health(trusted: false), .authorizationMismatch)
        XCTAssertEqual(health(trusted: false, post: false, previouslyAttached: true), .authorizationMismatch)
        XCTAssertEqual(health(dock: false), .missingDock)
        XCTAssertEqual(health(orientation: .right), .unsupportedOrientation(.right))
        XCTAssertEqual(health(orientation: .left), .unsupportedOrientation(.left))
        XCTAssertEqual(health(orientation: .unknown), .unsupportedOrientation(.unknown))
        XCTAssertEqual(health(paused: true), .paused)
        XCTAssertEqual(health(sleeping: true), .sleeping)
        XCTAssertEqual(health(instance: .conflict("legacy")), .instanceConflict("legacy"))
        XCTAssertEqual(health(instance: .leaseBusy), .instanceLockBusy)
        XCTAssertEqual(health(instance: .leaseUnavailable), .instanceLockUnavailable)
    }

    func testRetryIsBoundedAndResetRestoresImmediateAttempt() {
        var retry = TapRetry()
        XCTAssertTrue(retry.isReady(at: 100))
        for delay in [1.0, 2, 4, 8, 16, 30, 30] {
            retry.recordFailure(at: 100)
            XCTAssertEqual(retry.deadline, 100 + delay)
            XCTAssertFalse(retry.isReady(at: 100 + delay - 0.01))
            XCTAssertTrue(retry.isReady(at: 100 + delay))
        }
        retry.reset()
        XCTAssertTrue(retry.isReady(at: 100))
        retry.recordFailure(at: 100)
        XCTAssertEqual(retry.deadline, 101)
    }

    func testDisplayChoicesUseQuartzBoundsDifferentiateNamesAndCollapseMirrors() {
        let main = DisplayEdge(id: 1, bounds: CGRect(x: 0, y: 0, width: 200, height: 100))
        let external = DisplayEdge(id: 2, bounds: CGRect(x: -200, y: -100, width: 200, height: 100))
        let mirror = DisplayEdge(id: 3, bounds: external.bounds)
        let descriptors = [
            DisplayDescriptor(edge: mirror, uuid: "mirror", name: "Panel", mirrorSource: 2),
            DisplayDescriptor(edge: main, uuid: "main", name: "Panel"),
            DisplayDescriptor(edge: external, uuid: "external", name: "Panel")
        ]
        let mirrored = displaySelection(savedUUID: "mirror", displays: descriptors, mainDisplay: 1)
        XCTAssertEqual(mirrored.choices.map(\.title), ["Panel (1) — Main", "Panel (2) — Mirrored"])
        XCTAssertEqual(mirrored.edges.map(\.id), [1, 2])
        XCTAssertEqual(mirrored.edges.last?.bounds, external.bounds)
        XCTAssertEqual(mirrored.allowed.id, 2)
        XCTAssertEqual(mirrored.allowed.savedUUID, "mirror")
        XCTAssertFalse(shouldBlockDockHover(CGPoint(x: -50, y: -1), displays: mirrored.edges,
                                            allowed: mirrored.allowed.id, temporarilyUnlocked: false))
        let unplugged = displaySelection(savedUUID: mirrored.allowed.savedUUID, displays: [descriptors[1]], mainDisplay: 1)
        XCTAssertTrue(unplugged.allowed.usesFallback)
        XCTAssertEqual(unplugged.allowed.id, 1)
        let reconnected = displaySelection(savedUUID: unplugged.allowed.savedUUID,
            displays: [descriptors[1], DisplayDescriptor(edge: mirror, uuid: "mirror", name: "Panel")], mainDisplay: 1)
        XCTAssertEqual(reconnected.allowed.id, 3)
        XCTAssertFalse(reconnected.allowed.usesFallback)
        XCTAssertEqual(displaySelection(savedUUID: nil, displays: descriptors, mainDisplay: 3).allowed.id, 2)
    }
}
