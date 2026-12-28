import Foundation

/// A folder in ~/Developer that has no copy on GitHub yet.
struct Loose: Identifiable, Hashable {
    let url: URL
    var id: String { url.path }
    var name: String { url.lastPathComponent }
}

/// Puts a new project on GitHub as a private repository. Never touches one that already has a remote.
enum Backup {
    enum Failure: LocalizedError {
        case secrets([String]), big([String]), other(String)
        var errorDescription: String? {
            switch self {
            case .secrets(let f): "It may contain passwords or keys (\(f.prefix(3).joined(separator: ", "))). Add them to .gitignore, then try again."
            case .big(let f): "GitHub doesn't accept files over 100 MB (\(f.prefix(3).joined(separator: ", "))). Add them to .gitignore, then try again."
            case .other(let s): s
            }
        }
    }

    /// Folders that hold something but aren't connected to any remote.
    static func loose(in folders: [URL]) -> [Loose] {
        folders.filter { dir in
            var isDir: ObjCBool = false
            guard FileManager.default.fileExists(atPath: dir.path, isDirectory: &isDir), isDir.boolValue else { return false }
            guard (try? dir.resourceValues(forKeys: [.isSymbolicLinkKey]))?.isSymbolicLink != true else { return false }
            let config = (try? String(contentsOf: dir.appending(path: ".git/config"), encoding: .utf8)) ?? ""
            let files = (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []
            // A .git that is a file belongs to a worktree or submodule, which is already part of another repo.
            let linked = FileManager.default.fileExists(atPath: dir.path + "/.git", isDirectory: &isDir) && !isDir.boolValue
            return !config.contains("[remote ") && !linked && files.contains { !$0.hasPrefix(".") }
        }.map(Loose.init)
    }

    /// True once nothing has changed for a while, so a project isn't uploaded half made.
    static func isSettled(_ dir: URL, for quiet: TimeInterval = 600) -> Bool {
        let skip: Set = ["node_modules", ".git", ".build", ".next", "build", "dist", "target", ".venv"]
        guard let all = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: [.contentModificationDateKey, .isDirectoryKey]) else { return false }
        let limit = Date.now.addingTimeInterval(-quiet)
        var seen = 0
        for case let url as URL in all {
            if skip.contains(url.lastPathComponent) { all.skipDescendants(); continue }
            let v = try? url.resourceValues(forKeys: [.contentModificationDateKey, .isDirectoryKey])
            if v?.isDirectory == true { continue }
            if let d = v?.contentModificationDate, d > limit { return false }
            seen += 1; if seen > 20_000 { break }
        }
        return seen > 0
    }

    private static let ignore = """
        .DS_Store
        .env
        .env.*
        !.env.example
        *.pem
        *.p8
        *.p12
        *.key
        *.keystore
        *.jks
        node_modules/
        .next/
        .build/
        .gradle/
        .venv/
        __pycache__/
        build/
        dist/
        target/
        xcuserdata/
        DerivedData/

        """

    private static func looksSecret(_ path: String) -> Bool {
        let n = path.split(separator: "/").last.map { $0.lowercased() } ?? ""
        if n.hasSuffix(".example") || n.hasSuffix(".sample") || n.hasSuffix(".pub") { return false }
        return n == ".env" || n.hasPrefix(".env.") || n.hasPrefix("id_rsa") || n.hasPrefix("id_ed25519") || n == ".npmrc" || n == ".netrc"
            || n == "credentials.json" || n == "local.properties" || n.hasPrefix("service-account")
            || [".pem", ".p8", ".p12", ".key", ".keystore", ".jks", ".mobileprovision"].contains { n.hasSuffix($0) }
    }
    /// The shapes of common live keys: AWS, GitHub, Anthropic and OpenAI, Google, Slack, Stripe, private key files.
    private static let keyPattern = #"AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{60}|sk-[A-Za-z0-9_-]{32}|AIza[0-9A-Za-z_-]{35}|xox[abprs]-[0-9A-Za-z-]{20}|[sr]k_live_[0-9A-Za-z]{20}|-----BEGIN [A-Z ]*PRIVATE KEY-----"#

    static func upload(_ dir: URL) async throws {
        func git(_ args: String...) async throws -> String {
            let out = await Shell.run("/usr/bin/git", ["-C", dir.path] + args)
            guard out.ok else { throw Failure.other(String(out.error.suffix(240))) }
            return String(decoding: out.data, as: UTF8.self)
        }
        let fm = FileManager.default
        let fresh = !fm.fileExists(atPath: dir.appending(path: ".git").path)
        if fresh { _ = try await git("init", "-q", "-b", "main") }
        // A clean repository that already has commits is uploaded as it is: your history, your commits.
        let hasCommits = await Shell.run("/usr/bin/git", ["-C", dir.path, "rev-parse", "-q", "--verify", "HEAD"]).ok
        do {
            if !hasCommits {
                let file = dir.appending(path: ".gitignore")
                if !fm.fileExists(atPath: file.path) { try ignore.write(to: file, atomically: true, encoding: .utf8) }
                _ = try await git("add", "-A")
            }
            // Everything that would leave this Mac: the files, and for existing repositories every old version too.
            let names = hasCommits
                ? try await git("log", "--branches", "--name-only", "--format=", "-z")
                : try await git("ls-files", "-z")
            let files = Array(Set(names.split(whereSeparator: { $0 == "\0" || $0 == "\n" }).map(String.init)))
            guard !files.isEmpty else { throw Failure.other("There is nothing to upload yet.") }
            var risky = files.filter(looksSecret)
            if hasCommits {
                risky += try await git("log", "--branches", "-G", keyPattern, "--extended-regexp", "--name-only", "--format=").split(separator: "\n").map(String.init)
            } else {
                let hit = await Shell.run("/usr/bin/git", ["-C", dir.path, "grep", "--cached", "-lIE", "-e", keyPattern])
                risky += String(decoding: hit.data, as: UTF8.self).split(separator: "\n").map(String.init)
            }
            guard risky.isEmpty else { throw Failure.secrets(Array(Set(risky)).sorted()) }
            let big = files.filter { ((try? fm.attributesOfItem(atPath: dir.appending(path: $0).path)[.size] as? Int) ?? 0) ?? 0 > 100_000_000 }
            guard big.isEmpty else { throw Failure.big(big) }
            if !hasCommits { _ = try await git("commit", "-q", "-m", "First commit") }
        } catch {
            if !hasCommits { _ = await Shell.run("/usr/bin/git", ["-C", dir.path, "reset", "-q"]) }
            throw error
        }
        let name = dir.lastPathComponent.replacing(/[^A-Za-z0-9._-]+/, with: "-")
        guard let gh = Shell.gh else { throw Failure.other("Install GitHub's command line tool first.") }
        let out = await Shell.run(gh, ["repo", "create", name, "--private", "--source", dir.path, "--remote", "origin", "--push"])
        guard out.ok else {
            throw Failure.other(out.error.contains("already exists") ? "You already have a repo called \(name) on GitHub. Rename this folder, or connect it yourself." : String(out.error.suffix(240)))
        }
    }
}
