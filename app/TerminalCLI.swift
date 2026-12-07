import Foundation
import Darwin
import MachO

// The client and its sandbox-inheriting daemon share the same executable code.
enum TerminalCLI {
    private enum Command: String { case protect, restore, new, status, stop }
    private struct Reply: Codable {
        let code: Int32
        let message: String
        var text = ""
    }
    private enum Failure: Error { case usage, tooLong, invalidText, io }
    // Resolve the installed app even when invoked through a terminal symlink.
    static func contentsDirectory() throws -> URL {
        var length: UInt32 = 0
        _ = _NSGetExecutablePath(nil, &length)
        var path = [CChar](repeating: 0, count: Int(length))
        guard _NSGetExecutablePath(&path, &length) == 0 else { throw Failure.io }
        return URL(fileURLWithPath: String(cString: path)).resolvingSymlinksInPath()
            .deletingLastPathComponent().deletingLastPathComponent()
    }

    private static let socketName = "session.sock"
    private static let scalarLimit = 100_000

    static func handles(_ args: [String]) -> Bool {
        guard let first = args.first else {
            return URL(fileURLWithPath: CommandLine.arguments[0]).lastPathComponent == "juanonymizer"
        }
        if first.hasPrefix("-psn_") || first.hasPrefix("-NS") || first.hasPrefix("-Apple") || ["--check-installation", "--check-privacy", "--check-scans"].contains(first) { return false }
        return true
    }

    private static func inactiveReply(for command: Command) -> Reply {
        Reply(code: command == .restore ? 4 : 0, message: "Ingen aktiv samtale. Koblinger: 0. Model indlæst: nej.")
    }

    private static func report(_ reply: Reply) -> Int32 {
        do {
            try sendData(Data((reply.message + "\n").utf8), to: STDERR_FILENO)
            try sendData(Data(reply.text.utf8), to: STDOUT_FILENO)
        } catch { return 5 }
        return reply.code
    }

    static func run(_ arguments: [String]) -> Int32 {
        var coreLimit = rlimit(rlim_cur: 0, rlim_max: 0)
        guard setrlimit(RLIMIT_CORE, &coreLimit) == 0 else {
            return report(Reply(code: 5, message: "Kunne ikke deaktivere kernedump."))
        }
        var args = arguments
        var testID: UUID?
        let testSupportIsCWD = args.first == "--cli-check-space-here"
        if testSupportIsCWD || args.first == "--cli-check-space" {
            guard args.count >= 3, let id = UUID(uuidString: args[1]) else { return 2 }
            testID = id
            args.removeFirst(2)
        }
        signal(SIGPIPE, SIG_IGN)
        do {
            if args == ["--cli-daemon"] {
                // The client has already entered its private directory.
                try enterPrivateDirectory(".")
                try serve(modelIdleMS: testID == nil ? 120_000 : 3_000,
                          conversationIdleMS: testID == nil ? 3_600_000 : 10_000)
                return 0
            }
            guard let argument = args.first, let command = Command(rawValue: argument) else { throw Failure.usage }
            var input = ""
            if command == .protect || command == .restore {
                guard args.count == 1 || args == [argument, "-"] else { throw Failure.usage }
                input = try readInput()
            } else if args.count != 1 { throw Failure.usage }
            let executable = try contentsDirectory().appendingPathComponent("Helpers/JuanonymizerCLIHelper")
            try enterDirectory(testID, testSupportIsCWD: testSupportIsCWD)
            var connection = try connectIfRunning()
            if connection == nil && (command == .protect || command == .new) {
                let child = Process()
                child.executableURL = executable
                child.arguments = (testID.map { ["--cli-check-space", $0.uuidString] } ?? []) + ["--cli-daemon"]
                child.environment = ["PATH": "/usr/bin:/bin", "LC_CTYPE": "UTF-8"]
                child.standardInput = FileHandle.nullDevice
                child.standardOutput = FileHandle.nullDevice
                child.standardError = FileHandle.nullDevice
                try child.run()
                for _ in 0..<200 {
                    connection = try connectIfRunning()
                    if connection != nil { break }
                    if !child.isRunning && child.terminationStatus != 0 {
                        let reason = child.terminationReason == .uncaughtSignal
                            ? "signal \(child.terminationStatus)" : "exitkode \(child.terminationStatus)"
                        return report(Reply(code: 5, message: "Baggrundsprocessen afsluttede under opstart (\(reason))."))
                    }
                    usleep(25_000)
                }
                guard connection != nil else { throw Failure.io }
            }
            guard let fd = connection else {
                return report(inactiveReply(for: command))
            }
            defer { close(fd) }
            try sendData(Data((command.rawValue + "\n" + input).utf8), to: fd)
            guard shutdown(fd, SHUT_WR) == 0 else { throw Failure.io }
            let reply = try JSONDecoder().decode(Reply.self, from: readData(fd))
            return report(reply)
        } catch Failure.usage {
            return report(Reply(code: 2, message: "Brug: juanonymizer protect|restore [-] eller juanonymizer new|status|stop"))
        } catch Failure.tooLong {
            return report(Reply(code: 3, message: "Teksten overstiger 100.000 tegn."))
        } catch Failure.invalidText {
            return report(Reply(code: 2, message: "Indsæt gyldig UTF-8-tekst."))
        } catch {
            return report(Reply(code: 5, message: "Læsning eller kontakt til den lokale proces mislykkedes."))
        }
    }

    private static func readInput() throws -> String {
        let bytes = try readData(STDIN_FILENO, limit: 4 * scalarLimit)
        guard let text = String(data: bytes, encoding: .utf8), !text.isEmpty else { throw Failure.invalidText }
        guard text.unicodeScalars.count <= scalarLimit else { throw Failure.tooLong }
        return text
    }

    private static func enterDirectory(_ testID: UUID?, testSupportIsCWD: Bool) throws {
        // The bundled check runs a client with inherited entitlements. Its parent
        // supplies the app's Application Support directory as its working directory.
        let support = testSupportIsCWD ? URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            : try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                          appropriateFor: nil, create: true)
        let dir = support.appendingPathComponent(testID.map { "CLI-test-" + $0.uuidString } ?? "CLI")
        if mkdir(dir.path, 0o700) != 0 && errno != EEXIST { throw Failure.io }
        try enterPrivateDirectory(dir.path)
    }

    private static func enterPrivateDirectory(_ path: String) throws {
        let fd = open(path, O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC)
        guard fd >= 0 else { throw Failure.io }
        defer { close(fd) }
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_uid == geteuid(), info.st_mode & 0o077 == 0,
              fchdir(fd) == 0 else { throw Failure.io }
    }

    private static func address(_ operation: (UnsafePointer<sockaddr>, socklen_t) -> Int32) -> Int32 {
        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        // Relative to our private directory so long user home paths fit in sun_path.
        let bytes = socketName.utf8CString
        withUnsafeMutableBytes(of: &addr.sun_path) { $0.copyBytes(from: bytes.map { UInt8(bitPattern: $0) }) }
        addr.sun_len = UInt8(MemoryLayout<sockaddr_un>.size)
        let size = socklen_t(addr.sun_len)
        return withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { operation($0, size) }
        }
    }

    private static func ownPeer(_ fd: Int32) -> Bool {
        var uid: uid_t = 0, gid: gid_t = 0
        return getpeereid(fd, &uid, &gid) == 0 && uid == geteuid()
    }

    private static func connectIfRunning() throws -> Int32? {
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { throw Failure.io }
        if address({ connect(fd, $0, $1) }) < 0 {
            let reason = errno
            close(fd)
            if reason == ENOENT || reason == ECONNREFUSED { return nil }
            throw Failure.io
        }
        guard ownPeer(fd) else { close(fd); throw Failure.io }
        return fd
    }

    private static func readData(_ fd: Int32, limit: Int = .max,
                                 beforeRead: (() throws -> Void)? = nil) throws -> Data {
        var result = Data()
        var buffer = [UInt8](repeating: 0, count: 16_384)
        while true {
            try beforeRead?()
            let n = buffer.withUnsafeMutableBytes { Darwin.read(fd, $0.baseAddress, $0.count) }
            if n == 0 { return result }
            if n < 0 && errno == EINTR { continue }
            guard n > 0 else { throw Failure.io }
            guard result.count <= limit - n else { throw Failure.tooLong }
            result.append(contentsOf: buffer.prefix(n))
        }
    }

    private static func sendData(_ data: Data, to fd: Int32) throws {
        try data.withUnsafeBytes { bytes in
            var offset = 0
            while offset < bytes.count {
                let n = Darwin.write(fd, bytes.baseAddress!.advanced(by: offset), bytes.count - offset)
                if n < 0 && errno == EINTR { continue }
                guard n > 0 else { throw Failure.io }
                offset += n
            }
        }
    }

    private struct Session {
        var conversation = Conversation()
        var worker: LocalScan.Worker?

        mutating func process(_ command: Command, text: String) -> Reply {
            if worker?.isRunning == false { worker = nil }
            switch command {
            case .new:
                conversation = Conversation()
                return Reply(code: 0, message: "Ny samtale. Koblinger: 0.")
            case .status:
                let loaded = worker == nil ? "nej" : "ja"
                return Reply(code: 0, message: "Aktiv samtale. Koblinger: \(conversation.mappingCount). Model indlæst: \(loaded).")
            case .stop:
                return Reply(code: 0, message: "Baggrundsprocessen er stoppet.")
            case .restore:
                let reply = conversation.restore(text)
                return Reply(code: 0, message: "Gendannet: \(reply.count). Ukendte pladsholdere: \(reply.unknown).", text: reply.text)
            case .protect:
                guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    return Reply(code: 2, message: "Indsæt tekst til scanning.")
                }
                do {
                    if worker == nil { worker = try LocalScan.Worker() }
                    let pieces = try worker!.scan(text).pieces
                    let preview = conversation.protect(pieces, in: text)
                    return Reply(code: 0, message: "Skjulte forekomster: \(preview.count).", text: preview.text)
                } catch {
                    worker = nil
                    return Reply(code: 5, message: "Den lokale scanning mislykkedes.")
                }
            }
        }
    }

    private static var nowMS: Int64 { Int64(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW) / 1_000_000) }

    private static func serve(modelIdleMS: Int64, conversationIdleMS: Int64) throws {
        // A stop caller gets EOF only after socket, worker and lock have been released.
        var stopClient: Int32 = -1
        var stopReply = Data()
        defer {
            if stopClient >= 0 {
                try? sendData(stopReply, to: stopClient)
                close(stopClient)
            }
        }
        // Keep this empty lock file across runs. Only its owner may replace a stale socket.
        let lock = open("daemon.lock", O_RDWR | O_CREAT | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard lock >= 0 else { throw Failure.io }
        defer { close(lock) }
        if flock(lock, LOCK_EX | LOCK_NB) != 0 {
            if errno == EWOULDBLOCK { return }
            throw Failure.io
        }
        let server = socket(AF_UNIX, SOCK_STREAM, 0)
        guard server >= 0 else { throw Failure.io }
        defer { close(server) }
        _ = fcntl(server, F_SETFD, FD_CLOEXEC)
        _ = umask(0o077)
        if unlink(socketName) != 0 && errno != ENOENT { throw Failure.io }
        guard address({ bind(server, $0, $1) }) == 0 else { throw Failure.io }
        defer { unlink(socketName) }
        guard listen(server, 16) == 0 else { throw Failure.io }
        var session = Session()
        var conversationDeadline = nowMS + conversationIdleMS
        var modelDeadline: Int64?
        func unloadIdleModel() {
            if let deadline = modelDeadline, nowMS >= deadline {
                session.worker = nil
                modelDeadline = nil
            }
        }
        var pollfd = Darwin.pollfd(fd: server, events: Int16(POLLIN), revents: 0)
        while true {
            unloadIdleModel()
            let remaining = min(conversationDeadline, modelDeadline ?? conversationDeadline) - nowMS
            if nowMS >= conversationDeadline { return }
            let ready = poll(&pollfd, 1, Int32(max(0, remaining)))
            if ready == 0 { continue }
            if ready < 0 && errno == EINTR { continue }
            guard ready > 0 else { throw Failure.io }
            let fd = accept(server, nil, nil)
            guard fd >= 0 else { if errno == EINTR { continue }; throw Failure.io }
            defer { close(fd) }
            guard ownPeer(fd) else { continue }
            _ = fcntl(fd, F_SETFD, FD_CLOEXEC)
            var timeout = timeval(tv_sec: 10, tv_usec: 0)
            guard setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, socklen_t(MemoryLayout.size(ofValue: timeout))) == 0
            else { continue }
            do {
                // An incomplete request cannot keep the session or the model alive.
                let readDeadline = nowMS + 10_000
                let bytes = try readData(fd, limit: scalarLimit * 4 + 8) {
                    var input = Darwin.pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
                    while true {
                        unloadIdleModel()
                        let limit = min(readDeadline, conversationDeadline)
                        let remaining = min(limit, modelDeadline ?? limit) - nowMS
                        let ready = poll(&input, 1, Int32(max(0, remaining)))
                        if ready > 0 && nowMS < readDeadline { return }
                        if nowMS >= limit || (ready < 0 && errno != EINTR) { throw Failure.io }
                    }
                }
                guard let newline = bytes.firstIndex(of: 10),
                      let name = String(bytes: bytes[..<newline], encoding: .utf8), let command = Command(rawValue: name),
                      let text = String(bytes: bytes[(newline + 1)...], encoding: .utf8),
                      text.unicodeScalars.count <= scalarLimit else { continue }
                unloadIdleModel()
                if nowMS >= conversationDeadline {
                    // A client can wake the Mac after the conversation has expired.
                    session = Session()
                    modelDeadline = nil
                    if command == .restore || command == .status {
                        let inactive = inactiveReply(for: command)
                        try sendData(JSONEncoder().encode(inactive), to: fd)
                        return
                    }
                }
                let result = session.process(command, text: text)
                if result.code == 0 { conversationDeadline = nowMS + conversationIdleMS }
                if command == .protect && result.code == 0 { modelDeadline = nowMS + modelIdleMS }
                if session.worker == nil { modelDeadline = nil }
                let reply = try JSONEncoder().encode(result)
                if command == .stop {
                    stopReply = reply
                    session = Session()
                    stopClient = dup(fd)
                    return
                }
                try sendData(reply, to: fd)
            } catch { continue } // A disconnected client must not end other clients' conversation.
        }
    }
}
