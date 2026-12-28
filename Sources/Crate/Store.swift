import AppKit
import Observation

/// A project that is currently running.
@MainActor @Observable final class Session {
    let command: String
    var log = ""
    var address: URL?
    var running = true
    @ObservationIgnored var process = Process()
    init(command: String) { self.command = command }
}

@MainActor @Observable final class Store {
    enum Filter: String, CaseIterable { case all = "All", here = "On this Mac", mine = "Made by me", forks = "Forks" }

    var repos: [Repo] = []
    var local: [String: URL] = [:]
    var sessions: [String: Session] = [:]
    var cloning: Set<String> = []
    var selection: String?
    var search = ""
    var filter = Filter.all
    var loading = false
    var problem: String?
    var loose: [Loose] = []                 // projects with no copy on GitHub
    var uploading: Set<String> = []
    var held: [String: String] = [:]        // why a project wasn't uploaded
    var autoBackup = UserDefaults.standard.object(forKey: "autoBackup") as? Bool ?? true {
        didSet { UserDefaults.standard.set(autoBackup, forKey: "autoBackup"); if autoBackup { Task { await backUpSettled() } } }
    }
    var jump = 0            // goes up to scroll the window to the selection
    var focusSearch = 0     // goes up to put the cursor in the search field

    static let root = FileManager.default.homeDirectoryForCurrentUser.appending(path: "Developer")
    static let shelves = [(folder: "now-playing", label: "Working on"), (folder: "b-sides", label: "Experiments"), (folder: "shelf", label: "Finished")]
    private static let cache = URL.cachesDirectory.appending(path: "Crate/repos.json")

    var visible: [Repo] {
        repos.filter { r in
            switch filter {
            case .all: true
            case .here: local[r.id] != nil
            case .mine: !r.isFork
            case .forks: r.isFork
            }
        }.filter { r in
            search.isEmpty || [r.name, r.description ?? "", r.language ?? ""].contains { $0.localizedCaseInsensitiveContains(search) }
        }
    }
    var years: [(year: String, repos: [Repo])] {
        Dictionary(grouping: visible, by: \.year).map { (year: $0.key, repos: $0.value) }.sorted { $0.year > $1.year }
    }
    var onThisMac: [Repo] { repos.filter { local[$0.id] != nil } }
    var summary: String {
        guard let first = repos.last?.year else { return "Everything you've made, in one place." }
        let mine = repos.count { !$0.isFork }
        return "Everything you've put on GitHub since \(first): \(mine) projects of your own and \(repos.count - mine) forks. \(onThisMac.count) \(onThisMac.count == 1 ? "is" : "are") on this Mac."
    }
    func isRunning(_ repo: Repo) -> Bool { sessions[repo.id]?.running == true }
    func toggleSelected() { if let r = selected { isRunning(r) ? stop(r) : play(r) } }
    var selected: Repo? { repos.first { $0.id == selection } }

    func start() async {
        scan()
        if let data = try? Data(contentsOf: Self.cache) { load(data) }   // instant first paint
        await refresh()
        while !Task.isCancelled {               // a light look around every five minutes
            await backUpSettled()
            try? await Task.sleep(for: .seconds(300))
            scan()
        }
    }

    // MARK: Keeping new projects on GitHub

    func backUpSettled() async {
        guard autoBackup, problem == nil else { return }
        for project in loose where held[project.id] == nil {
            let url = project.url
            if await Task.detached(operation: { Backup.isSettled(url) }).value { await upload(project) }
        }
    }

    func upload(_ project: Loose) async {
        guard uploading.insert(project.id).inserted else { return }
        defer { uploading.remove(project.id) }
        held[project.id] = nil
        do { try await Backup.upload(project.url); scan(); await refresh() }
        catch { held[project.id] = error.localizedDescription }
    }

    private func load(_ data: Data) {
        guard let list = try? JSONDecoder().decode([Repo].self, from: data) else { return }
        repos = list.sorted { $0.pushedAt > $1.pushedAt }
        if selection == nil { selection = repos.first { local[$0.id] != nil }?.id ?? repos.first?.id }
    }

    func refresh() async {
        loading = true; defer { loading = false }
        let out = await Shell.run("/opt/homebrew/bin/gh", ["repo", "list", "--limit", "1000", "--json", Repo.fields])
        guard out.ok else {
            problem = "Couldn't reach GitHub. Showing the last saved list.\n\(out.error.prefix(200))"; return
        }
        problem = nil
        load(out.data)
        try? FileManager.default.createDirectory(at: Self.cache.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? out.data.write(to: Self.cache)
    }

    /// Finds clones inside ~/Developer/<shelf>/<project> by reading each one's GitHub address.
    func scan() {
        let fm = FileManager.default
        func folders(_ url: URL) -> [URL] {
            (try? fm.contentsOfDirectory(at: url, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)) ?? []
        }
        var found: [String: URL] = [:]
        let projects = Self.shelves.flatMap { folders(Self.root.appending(path: $0.folder)) }
        loose = Backup.loose(in: projects)
        held = held.filter { h in loose.contains { $0.id == h.key } }
        for dir in projects {
            guard let config = try? String(contentsOf: dir.appending(path: ".git/config"), encoding: .utf8),
                  let m = config.firstMatch(of: /github\.com[:\/]([^\s\/]+\/[^\s]+)/) else { continue }
            var id = String(m.1).lowercased()
            if id.hasSuffix(".git") { id.removeLast(4) }
            found[id] = dir
        }
        local = found
    }

    func place(of repo: Repo) -> String? {
        guard let folder = local[repo.id]?.deletingLastPathComponent().lastPathComponent else { return nil }
        return Self.shelves.first { $0.folder == folder }?.label ?? folder
    }

    func clone(_ repo: Repo, to shelf: String) async {
        let dest = Self.root.appending(path: shelf).appending(path: repo.name)
        cloning.insert(repo.id); defer { cloning.remove(repo.id) }
        var args = ["repo", "clone", repo.nameWithOwner, dest.path]
        if repo.isHeavy { args += ["--", "--filter=blob:none"] }
        let out = await Shell.run("/opt/homebrew/bin/gh", args)
        problem = out.ok ? nil : "Couldn't download \(repo.name).\n\(out.error.suffix(240))"
        scan()
    }

    func surprise() {
        guard let pick = repos.filter({ !$0.isFork && $0.id != selection }).randomElement() else { return }
        search = ""; filter = .all; selection = pick.id; jump += 1
    }

    // MARK: Running a project

    func play(_ repo: Repo) {
        guard let dir = local[repo.id], let command = Recipe.command(for: dir),
              sessions[repo.id]?.running != true else { return }
        let s = Session(command: command), pipe = Pipe()
        s.process.executableURL = URL(filePath: "/bin/zsh")
        s.process.arguments = ["-c", command]
        s.process.currentDirectoryURL = dir
        s.process.environment = Shell.environment
        s.process.standardInput = FileHandle.nullDevice
        s.process.standardOutput = pipe
        s.process.standardError = pipe
        pipe.fileHandleForReading.readabilityHandler = { h in
            let data = h.availableData
            if data.isEmpty { h.readabilityHandler = nil; return }
            let text = String(decoding: data, as: UTF8.self).replacing(/\u{1B}\[[0-9;?]*[A-Za-z]/, with: "")
            Task { @MainActor in
                s.log = String((s.log + text).suffix(12_000))
                if s.address == nil, let m = s.log.firstMatch(of: /http:\/\/(?:localhost|127\.0\.0\.1):\d+/) {
                    s.address = URL(string: String(m.0))
                }
            }
        }
        s.process.terminationHandler = { p in
            Task { @MainActor in
                s.running = false; s.address = nil
                s.log += p.terminationReason == .exit && p.terminationStatus == 0 ? "\nFinished." : "\nStopped."
            }
        }
        sessions[repo.id] = s
        do { try s.process.run() } catch { s.running = false; s.log = error.localizedDescription }
    }

    func stop(_ repo: Repo) {
        if let s = sessions[repo.id], s.running { Shell.stopTree(s.process.processIdentifier) }
    }
    func stopAll() {
        for s in sessions.values where s.running { Shell.stopTree(s.process.processIdentifier) }
    }

    func open(_ dir: URL, with app: String) {
        NSWorkspace.shared.open([dir], withApplicationAt: URL(filePath: app), configuration: NSWorkspace.OpenConfiguration())
    }
}
