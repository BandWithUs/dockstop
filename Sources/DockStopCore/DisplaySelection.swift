import Foundation

public struct DisplayDescriptor {
    public let edge: DisplayEdge
    public let uuid: String?
    public let name: String
    public let mirrorSource: UInt32?

    public init(edge: DisplayEdge, uuid: String?, name: String, mirrorSource: UInt32? = nil) {
        self.edge = edge
        self.uuid = uuid
        self.name = name
        self.mirrorSource = mirrorSource
    }
}

public struct DisplayChoice {
    public let id: UInt32
    public let uuid: String?
    public let title: String
}

public struct DisplaySelection {
    public let edges: [DisplayEdge]
    public let choices: [DisplayChoice]
    public let allowed: AllowedDisplay
}

public func displaySelection(savedUUID: String?, displays: [DisplayDescriptor], mainDisplay: UInt32) -> DisplaySelection {
    // Mirror members share one Quartz desktop; only its source can own an edge.
    let sources = displays.filter { $0.mirrorSource == nil }
    let sourceIDs = Set(sources.map(\.edge.id))
    let mirrorSource = displays.first(where: { $0.edge.id == mainDisplay })?.mirrorSource
    let main = mirrorSource ?? mainDisplay
    let names = Dictionary(grouping: sources, by: \.name)
    let choices = sources.map { display in
        let id = display.edge.id
        let named = names[display.name] ?? []
        var title = display.name
        if named.count > 1, let index = named.firstIndex(where: { $0.edge.id == id }) {
            title += " (\(index + 1))"
        }
        if id == main { title += " — Main" }
        if displays.contains(where: { $0.mirrorSource == id }) { title += " — Mirrored" }
        return DisplayChoice(id: id, uuid: display.uuid, title: title)
    }
    let candidates: [(id: UInt32, uuid: String)] = displays.compactMap { display in
        let id = display.mirrorSource ?? display.edge.id
        guard let uuid = display.uuid, sourceIDs.contains(id) else { return nil }
        return (id, uuid)
    }
    return DisplaySelection(edges: sources.map(\.edge), choices: choices,
        allowed: resolveAllowedDisplay(savedUUID: savedUUID, displays: candidates, mainDisplay: main))
}
