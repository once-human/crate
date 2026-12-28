import Foundation

enum Shell {
    /// Apps opened from Finder don't inherit your terminal's PATH, so build one.
    static var environment: [String: String] {
        // Keep only the basics, so projects behave the same however Crate was opened.
        let keep: Set = ["HOME", "USER", "LOGNAME", "SHELL", "TMPDIR", "LANG", "SSH_AUTH_SOCK"]
        var env = ProcessInfo.processInfo.environment.filter { keep.contains($0.key) }
        let home = NSHomeDirectory()
        env["PATH"] = ["\(home)/.local/share/mise/shims", "\(home)/.local/bin", "/opt/homebrew/bin", "/usr/local/bin",
                       "/usr/bin", "/bin", "/usr/sbin", "/sbin"].joined(separator: ":")
        env["NO_COLOR"] = "1"
        env["GH_PROMPT_DISABLED"] = "1"
        env["GIT_TERMINAL_PROMPT"] = "0"
        return env
    }

    /// GitHub's command line tool, wherever Homebrew or its installer put it.
    static var gh: String? {
        ["/opt/homebrew/bin/gh", "/usr/local/bin/gh", NSHomeDirectory() + "/.local/bin/gh", "/opt/local/bin/gh"].first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    struct Output { let ok: Bool; let data: Data; let error: String }

    /// Runs a program with an argument list (never a shell string) and waits for it.
    static func run(_ tool: String, _ args: [String]) async -> Output {
        await withCheckedContinuation { done in
            DispatchQueue.global(qos: .userInitiated).async {
                let p = Process(), out = Pipe()
                let errFile = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
                FileManager.default.createFile(atPath: errFile.path, contents: nil)
                defer { try? FileManager.default.removeItem(at: errFile) }
                p.executableURL = URL(filePath: tool)
                p.arguments = args
                p.environment = environment
                p.standardOutput = out
                p.standardError = try? FileHandle(forWritingTo: errFile)
                do { try p.run() } catch {
                    done.resume(returning: Output(ok: false, data: Data(), error: error.localizedDescription)); return
                }
                let data = out.fileHandleForReading.readDataToEndOfFile()
                p.waitUntilExit()
                let err = (try? String(contentsOf: errFile, encoding: .utf8)) ?? ""
                done.resume(returning: Output(ok: p.terminationStatus == 0, data: data, error: err))
            }
        }
    }

    /// Dev servers start helpers of their own, so stopping one means stopping its whole family.
    static func stopTree(_ root: Int32) {
        let p = Process(), out = Pipe()
        p.executableURL = URL(filePath: "/bin/ps")
        p.arguments = ["-axo", "pid=,ppid="]
        p.standardOutput = out
        guard (try? p.run()) != nil else { kill(root, SIGTERM); return }
        let text = String(decoding: out.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
        var children: [Int32: [Int32]] = [:]
        for line in text.split(separator: "\n") {
            let n = line.split(separator: " ").compactMap { Int32($0) }
            if n.count == 2 { children[n[1], default: []].append(n[0]) }
        }
        var family = [root], i = 0
        while i < family.count { family += children[family[i]] ?? []; i += 1 }
        family.reversed().forEach { kill($0, SIGTERM) }
    }
}
