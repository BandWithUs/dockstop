#if canImport(CoreGraphics)
import CoreGraphics
#else
import Foundation
#endif

// Quartz event coordinates and CGDisplayBounds both use a top-left origin.
public struct DisplayEdge {
    public let id: UInt32
    public let bounds: CGRect

    public init(id: UInt32, bounds: CGRect) {
        self.id = id
        self.bounds = bounds
    }
}

public func shouldBlockDockHover(_ point: CGPoint, displays: [DisplayEdge], allowed: UInt32,
                                 temporarilyUnlocked: Bool) -> Bool {
    guard !temporarilyUnlocked,
          let screen = displays.first(where: { $0.bounds.contains(point) }),
          screen.id != allowed else { return false }
    let edge = screen.bounds.maxY
    guard point.y >= edge - 3 else { return false }
    let below = CGPoint(x: point.x, y: edge + 1)
    return !displays.contains(where: { $0.id != screen.id && $0.bounds.contains(below) })
}

public struct AllowedDisplay: Equatable {
    public let id: UInt32
    public let savedUUID: String?
    public let usesFallback: Bool
}

public func resolveAllowedDisplay(savedUUID: String?, displays: [(id: UInt32, uuid: String)],
                                  mainDisplay: UInt32) -> AllowedDisplay {
    if let savedUUID, let match = displays.first(where: { $0.uuid == savedUUID }) {
        return AllowedDisplay(id: match.id, savedUUID: savedUUID, usesFallback: false)
    }
    return AllowedDisplay(id: mainDisplay, savedUUID: savedUUID, usesFallback: savedUUID != nil)
}
