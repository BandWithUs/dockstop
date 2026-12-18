import Darwin
import DockStopCore

final class InstanceLease {
    private var descriptor: Int32?

    func acquire() -> InstanceLeaseStatus {
        if descriptor != nil { return .owned }
        let userID = getuid()
        // Use the real user's Library, not a per-edition sandbox container.
        guard let home = getpwuid(userID)?.pointee.pw_dir else { return .unavailable }
        let path = String(cString: home) + "/Library/.app.dockstop.filter.lock"
        let fd = open(path, O_CREAT | O_NOFOLLOW | O_CLOEXEC | O_RDWR, S_IRUSR | S_IWUSR)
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
