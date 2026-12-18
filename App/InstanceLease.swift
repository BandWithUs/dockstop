import Darwin
import DockStopCore
import Foundation
import Security

final class InstanceLease {
    private var descriptor: Int32?

    private lazy var groupContainer: URL? = {
        guard let task = SecTaskCreateFromSelf(nil),
              let groups = SecTaskCopyValueForEntitlement(task, "com.apple.security.application-groups" as CFString, nil)
                as? [String],
              let group = groups.first(where: { $0.hasSuffix(".app.dockstop.shared") }) else { return nil }
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
    }()

    func acquire(edition: DockStopEdition) -> InstanceLeaseStatus {
        if descriptor != nil { return .owned }
        let files = FileManager.default
        guard let url = instanceLockURL(edition: edition,
                applicationSupport: files.urls(for: .applicationSupportDirectory, in: .userDomainMask).first,
                groupContainer: groupContainer) else { return .unavailable }
        do {
            try files.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        } catch {
            return .unavailable
        }
        let userID = getuid()
        let fd = open(url.path, O_CREAT | O_NOFOLLOW | O_CLOEXEC | O_RDWR | O_NONBLOCK, S_IRUSR | S_IWUSR)
        guard fd >= 0 else { return .unavailable }
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_uid == userID, info.st_mode & S_IFMT == S_IFREG else {
            close(fd)
            return .unavailable
        }
        guard flock(fd, LOCK_EX | LOCK_NB) == 0 else {
            let status: InstanceLeaseStatus = errno == EWOULDBLOCK ? .busy : .unavailable
            close(fd)
            return status
        }
        descriptor = fd
        return .owned
    }

    func release() {
        guard let descriptor else { return }
        close(descriptor)
        self.descriptor = nil
    }

    deinit { release() }
}
