import Foundation

/// The branch, unsaved work and latest commits of a project on this Mac. Read only.
struct GitState {
    struct Commit: Hashable { let hash, when, title: String }
    let branch: String, changes: Int, commits: [Commit]

    static func read(_ dir: URL) async -> GitState? {
        async let status = Shell.run("/usr/bin/git", ["--no-optional-locks", "-C", dir.path, "status", "--porcelain", "--branch"])
        async let log = Shell.run("/usr/bin/git", ["-C", dir.path, "log", "-4", "--format=%h%x09%cr%x09%s"])
        let lines = String(decoding: await status.data, as: UTF8.self).split(separator: "\n")
        guard let head = lines.first else { return nil }
        let commits = String(decoding: await log.data, as: UTF8.self).split(separator: "\n").compactMap { l -> Commit? in
            let f = l.split(separator: "\t", maxSplits: 2).map(String.init)
            return f.count == 3 ? Commit(hash: f[0], when: f[1], title: f[2]) : nil
        }
        let name = head.dropFirst(3).replacing("No commits yet on ", with: "")
        return GitState(branch: name.components(separatedBy: "...")[0], changes: lines.count - 1, commits: commits)
    }
}
