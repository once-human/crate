import Foundation

/// One GitHub repository, decoded straight from `gh repo list --json …`.
struct Repo: Codable, Identifiable, Hashable {
    struct Language: Codable, Hashable { let name: String }

    let name: String
    let nameWithOwner: String
    let description: String?
    let url: String
    let isFork: Bool
    let visibility: String
    let pushedAt: String
    let diskUsage: Int?          // KB on GitHub
    let primaryLanguage: Language?

    static let fields = "name,nameWithOwner,description,url,isFork,visibility,pushedAt,diskUsage,primaryLanguage"

    var id: String { nameWithOwner.lowercased() }
    var isPrivate: Bool { visibility != "PUBLIC" }
    var language: String? { primaryLanguage?.name }
    var year: String { String(pushedAt.prefix(4)) }
    var sizeKB: Int { diskUsage ?? 0 }
    var size: String { sizeKB == 0 ? "Empty" : ByteCountFormatter.string(fromByteCount: Int64(sizeKB) * 1024, countStyle: .file) }
    /// Big repos are cloned without old file contents; Git fetches those when needed.
    var isHeavy: Bool { sizeKB > 200_000 }

    var lastPushed: String {
        guard let date = try? Date(pushedAt, strategy: .iso8601) else { return pushedAt }
        return date.formatted(.relative(presentation: .named))
    }
}

/// How to start a project, worked out from the files inside it.
enum Recipe {
    static func command(for dir: URL) -> String? {
        let fm = FileManager.default
        func has(_ path: String) -> Bool { fm.fileExists(atPath: dir.appending(path: path).path) }

        if has("package.json"),
           let data = try? Data(contentsOf: dir.appending(path: "package.json")),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let scripts = json["scripts"] as? [String: Any],
           let script = ["dev", "start"].first(where: { scripts[$0] != nil }) {
            let tool = has("pnpm-lock.yaml") ? "pnpm"
                : has("bun.lock") || has("bun.lockb") ? "bun" : "npm"
            return "\(has("node_modules") ? "" : "\(tool) install && ")\(tool) run \(script)"
        }
        if has("build.sh") && has("Package.swift") { return "./build.sh" }
        if has("Package.swift") { return "swift run" }
        if has("go.mod") && has("main.go") { return "go run ." }
        if has("Makefile") { return "make" }
        if has("sim/Makefile") { return "make -C sim && cd sim && ./sim && open out" }
        return nil
    }
}
