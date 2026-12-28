import SwiftUI

@main struct CrateApp: App {
    @State private var store = Store()
    var body: some Scene {
        Window("Crate", id: "crate") {
            ContentView().environment(store)
                .frame(minWidth: 900, minHeight: 600)
                .preferredColorScheme(.dark)
                .task { await store.start() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in store.scan() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in store.stopAll() }
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1240, height: 800)
        .commands {
            CommandMenu("Project") {
                Button("Run or Stop") { store.toggleSelected() }.keyboardShortcut(.return)
                Button("Surprise Me") { store.surprise() }.keyboardShortcut("d")
                Divider()
                Toggle("Upload New Projects Automatically", isOn: $store.autoBackup)
                Divider()
                Button("Find") { store.focusSearch += 1 }.keyboardShortcut("f")
                Button("Refresh from GitHub") { Task { await store.refresh(); store.scan() } }.keyboardShortcut("r")
            }
        }
    }
}

struct ContentView: View {
    @Environment(Store.self) private var store
    var body: some View {
        HStack(spacing: 0) {
            if let setup = store.setup { Welcome(setup: setup) } else { Library() }
            if store.setup == nil, let repo = store.selected {
                Rectangle().fill(Color.rule).frame(width: 1)
                Story(repo: repo).id(repo.id).frame(width: 384).background(Color.panel)
            }
        }
        .background(Color.night).foregroundStyle(Color.ivory).tint(.clay)
        .ignoresSafeArea()
    }
}

/// Shown until Crate can read your projects.
struct Welcome: View {
    @Environment(Store.self) private var store
    let setup: Store.Setup
    var body: some View {
        let command = setup == .noTool ? "brew install gh" : "gh auth login --web"
        VStack(alignment: .leading, spacing: 18) {
            Text("Crate").font(.serif(68, .medium)).tracking(-1.8)
            Text(setup == .noTool ? "Crate reads your projects through GitHub's own command line tool. Install it, then sign in." : "Sign in to GitHub to see your projects. Crate never sees your password.")
                .font(.serif(19)).foregroundStyle(Color.quiet).lineSpacing(4).frame(maxWidth: 480, alignment: .leading)
            Text(command).font(.code(14)).textSelection(.enabled).padding(.horizontal, 14).frame(height: 40).background(Color.panel, in: .rect(cornerRadius: 7))
            HStack(spacing: 8) {
                Button("Copy command") { NSPasteboard.general.clearContents(); NSPasteboard.general.setString(command, forType: .string) }.buttonStyle(Solid())
                Button("Open Terminal") { NSWorkspace.shared.open(URL(filePath: "/System/Applications/Utilities/Terminal.app")) }.buttonStyle(Outline())
                Button("Try again") { Task { await store.refresh(); store.scan() } }.buttonStyle(Outline())
            }
            if setup == .noTool { Link("Other ways to install it", destination: URL(string: "https://cli.github.com")!).font(.system(size: 13)) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: The library

struct Library: View {
    @Environment(Store.self) private var store
    @FocusState private var searching: Bool

    var body: some View {
        @Bindable var store = store
        VStack(spacing: 0) {
            HStack(spacing: 22) {
                ForEach(Store.Filter.allCases, id: \.self) { f in
                    let on = store.filter == f
                    Button { withAnimation(.snappy(duration: 0.2)) { store.filter = f } } label: {
                        Text(f.rawValue).font(.system(size: 13, weight: on ? .semibold : .regular))
                            .foregroundStyle(on ? Color.ivory : Color.quiet).padding(.vertical, 8)
                            .overlay(alignment: .bottom) { if on { Rectangle().fill(Color.clay).frame(height: 2) } }
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
                }
                Spacer()
                if store.loading { ProgressView().controlSize(.small) }
                HStack(spacing: 7) {
                    Image(systemName: "magnifyingglass").foregroundStyle(Color.quiet)
                    TextField("Search", text: $store.search).textFieldStyle(.plain).focused($searching)
                        .onExitCommand { store.search = ""; searching = false }
                }
                .font(.system(size: 13)).padding(.horizontal, 10).frame(width: 190, height: 30)
                .background(Color.panel, in: .rect(cornerRadius: 7))
                .overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(searching ? Color.clay : Color.rule) }
                Button("Surprise me") { store.surprise() }.buttonStyle(Outline()).help("Open something you made and may have forgotten (⌘D)")
            }
            .padding(.horizontal, 36).padding(.top, 38).padding(.bottom, 10)
            Rectangle().fill(Color.rule).frame(height: 1)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if store.filter == .all && store.search.isEmpty { masthead }
                        if let problem = store.problem {
                            Label(problem, systemImage: "exclamationmark.triangle").font(.callout).foregroundStyle(Color.clay).padding(.top, 20)
                        }
                        if store.visible.isEmpty && !store.loading {
                            Text(store.filter == .here ? "Nothing here yet. Choose a project and download it." : "No projects match that.")
                                .font(.serif(20)).foregroundStyle(Color.quiet).padding(.top, 60)
                        }
                        ForEach(store.years, id: \.year) { section in
                            HStack(alignment: .firstTextBaseline) {
                                Text(section.year).font(.serif(30))
                                Spacer()
                                Text("\(section.repos.count) \(section.repos.count == 1 ? "project" : "projects")").font(.system(size: 12)).foregroundStyle(Color.quiet)
                            }
                            .padding(.top, 38).padding(.bottom, 16)
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 158, maximum: 230), spacing: 24, alignment: .top)], alignment: .leading, spacing: 30) {
                                ForEach(section.repos) { Entry(repo: $0).id($0.id) }
                            }
                        }
                    }
                    .padding(.horizontal, 36).padding(.bottom, 50)
                }
                .onChange(of: store.jump) { withAnimation(.smooth) { if let id = store.selection { proxy.scrollTo(id, anchor: .center) } } }
            }
        }
        .onChange(of: store.focusSearch) { searching = true }
    }

    /// The opening spread: what is on this Mac, shown large.
    private var masthead: some View {
        VStack(alignment: .leading, spacing: 26) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Crate").font(.serif(68, .medium)).tracking(-1.8)
                Text(store.summary).font(.serif(19)).foregroundStyle(Color.quiet).lineSpacing(4).frame(maxWidth: 560, alignment: .leading)
            }
            if !store.loose.isEmpty { LooseList() }
            if !store.onThisMac.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: 24) { ForEach(store.onThisMac) { Feature(repo: $0) } }
                }
                .scrollIndicators(.never).scrollClipDisabled()
            }
        }
        .padding(.top, 34)
    }
}

/// Projects that exist only on this Mac, and what Crate is doing about it.
struct LooseList: View {
    @Environment(Store.self) private var store
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Only on this Mac").font(.serif(22, .medium))
                Text(store.autoBackup ? "Crate uploads each one as a private repo once you haven't changed it for 10 minutes." : "These have no copy on GitHub.")
                    .font(.system(size: 13)).foregroundStyle(Color.quiet)
            }
            ForEach(store.loose) { p in
                Rectangle().fill(Color.rule).frame(height: 1)
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(p.name).font(.serif(17, .medium))
                        if let why = store.held[p.id] { Text(why).font(.system(size: 12)).foregroundStyle(Color.clay).fixedSize(horizontal: false, vertical: true) }
                    }
                    Spacer()
                    if store.uploading.contains(p.id) { ProgressView().controlSize(.small); Text("Uploading").font(.system(size: 13)) }
                    else { Button("Upload now") { Task { await store.upload(p) } }.buttonStyle(Outline()) }
                }
            }
        }
        .padding(20).background(Color.panel, in: .rect(cornerRadius: 6))
    }
}

/// A project on this Mac, given more room than the rest.
struct Feature: View {
    @Environment(Store.self) private var store
    @State private var hover = false
    let repo: Repo
    var body: some View {
        let running = store.isRunning(repo)
        Button { store.selection = repo.id } label: {
            HStack(spacing: 0) {
                Plate(repo: repo).frame(width: 168, height: 210)
                VStack(alignment: .leading, spacing: 8) {
                    Text(repo.name).font(.serif(25, .medium)).lineLimit(2).multilineTextAlignment(.leading)
                    if let d = repo.description, !d.isEmpty { Text(d).font(.serif(14)).foregroundStyle(Color.quiet).lineSpacing(2).lineLimit(4).multilineTextAlignment(.leading) }
                    Spacer(minLength: 0)
                    Label(running ? "Running" : repo.language ?? "On this Mac", systemImage: running ? "circle.fill" : "folder")
                        .font(.system(size: 12)).foregroundStyle(running ? Color.clay : Color.quiet)
                }
                .padding(18).frame(width: 216, height: 210, alignment: .topLeading)
            }
            .background(hover ? Color.raised : Color.panel, in: .rect(cornerRadius: 6))
            .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(store.selection == repo.id ? Color.clay : .clear, lineWidth: 2) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain).onHover { h in withAnimation(.snappy(duration: 0.2)) { hover = h } }
        .accessibilityLabel("\(repo.name), on this Mac")
    }
}

struct Entry: View {
    @Environment(Store.self) private var store
    @State private var hover = false
    let repo: Repo
    var body: some View {
        let picked = store.selection == repo.id
        Button { store.selection = repo.id } label: {
            VStack(alignment: .leading, spacing: 5) {
                Plate(repo: repo)
                    .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(Color.clay, lineWidth: picked ? 3 : 0) }
                    .offset(y: hover ? -5 : 0).padding(.bottom, 6)
                Text(repo.name).font(.serif(16, .medium)).lineLimit(2).multilineTextAlignment(.leading)
                HStack(spacing: 5) {
                    if store.cloning.contains(repo.id) { ProgressView().controlSize(.mini) }
                    if repo.isPrivate { Image(systemName: "lock.fill").imageScale(.small).accessibilityLabel("Private") }
                    Text(caption).foregroundStyle(store.local[repo.id] != nil ? Color.clay : Color.quiet)
                }
                .font(.system(size: 12)).foregroundStyle(Color.quiet).lineLimit(1)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { h in withAnimation(.spring(duration: 0.3, bounce: 0.25)) { hover = h } }
        .accessibilityLabel("\(repo.name), \(repo.language ?? "")")
        .accessibilityAddTraits(picked ? .isSelected : [])
    }
    private var caption: String {
        if store.isRunning(repo) { return "Running" }
        if store.local[repo.id] != nil { return "On this Mac" }
        return [repo.language, repo.isFork ? "fork" : nil].compactMap { $0 }.joined(separator: ", ").nonEmpty ?? repo.size
    }
}
extension String { var nonEmpty: String? { isEmpty ? nil : self } }

// MARK: One project

struct Story: View {
    @Environment(Store.self) private var store
    @State private var git: GitState?
    let repo: Repo

    var body: some View {
        let dir = store.local[repo.id], session = store.sessions[repo.id]
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                Plate(repo: repo, width: 768).frame(height: 415)
                VStack(alignment: .leading, spacing: 10) {
                    Text(repo.name).font(.serif(33, .medium)).tracking(-0.6).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                    if let d = repo.description, !d.isEmpty { Text(d).font(.serif(17)).lineSpacing(4).fixedSize(horizontal: false, vertical: true) }
                    Text(facts).font(.system(size: 13)).foregroundStyle(Color.quiet).fixedSize(horizontal: false, vertical: true)
                }
                if let dir { onThisMac(dir, session) } else { download }
                if let url = URL(string: repo.url) { Link("View on GitHub", destination: url).font(.system(size: 13)) }
            }
            .padding(.horizontal, 26).padding(.top, 38).padding(.bottom, 30).frame(maxWidth: .infinity, alignment: .leading)
        }
        .task(id: dir) { git = nil; if let dir { git = await GitState.read(dir) } }
    }

    private var facts: String {
        let kind = [repo.isPrivate ? "Private" : nil, repo.language, repo.isFork ? "fork" : nil].compactMap { $0 }.joined(separator: " ")
        return "\(kind.isEmpty ? "" : kind + ". ")Last pushed \(repo.lastPushed). \(repo.sizeKB == 0 ? "Empty so far." : "\(repo.size) on GitHub.")"
    }

    @ViewBuilder private var download: some View {
        if store.cloning.contains(repo.id) {
            HStack { ProgressView().controlSize(.small); Text("Downloading") }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Button("Download", systemImage: "arrow.down") { Task { await store.clone(repo) } }.buttonStyle(Solid()).help("Saves it in ~/Developer/\(repo.name)")
                if repo.isHeavy { Text("This one is big, so only current files are downloaded. Git fetches older versions when you need them.").font(.system(size: 12)).foregroundStyle(Color.quiet) }
            }
        }
    }

    @ViewBuilder private func onThisMac(_ dir: URL, _ session: Session?) -> some View {
        let running = session?.running == true
        VStack(alignment: .leading, spacing: 14) {
            if let command = Recipe.command(for: dir) {
                HStack(spacing: 8) {
                    if running { Button("Stop", systemImage: "stop.fill") { store.stop(repo) }.buttonStyle(Outline()) }
                    else { Button("Run", systemImage: "play.fill") { store.play(repo) }.buttonStyle(Solid()) }
                    if let url = session?.address { Button("Open \(url.host() ?? ""):\(String(url.port ?? 80))") { NSWorkspace.shared.open(url) }.buttonStyle(Solid()) }
                }
                Text(command).font(.code(12)).foregroundStyle(Color.quiet).textSelection(.enabled)
            } else {
                Text("Crate can't tell how to run this one. Open it in an editor instead.").font(.system(size: 13)).foregroundStyle(Color.quiet)
            }
            HStack(spacing: 8) {
                if let code = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.microsoft.VSCode") { Button("VS Code") { store.open(dir, with: code.path) } }
                Button("Terminal") { store.open(dir, with: "/System/Applications/Utilities/Terminal.app") }
                Button("Finder") { NSWorkspace.shared.activateFileViewerSelecting([dir]) }
            }
            .buttonStyle(Outline())
            if let session, !session.log.isEmpty {
                ScrollView {
                    Text(session.log).font(.code(11)).lineSpacing(2).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(12)
                }
                .defaultScrollAnchor(.bottom).frame(height: 180).background(Color.night, in: .rect(cornerRadius: 6))
            }
            if let git {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Recent work").font(.serif(17, .medium))
                        Spacer()
                        Text(git.branch).font(.code(12)).foregroundStyle(Color.quiet)
                    }
                    if git.changes > 0 { Text("\(git.changes) \(git.changes == 1 ? "file" : "files") not committed yet").font(.system(size: 13)).foregroundStyle(Color.clay) }
                    ForEach(git.commits, id: \.self) { c in
                        Rectangle().fill(Color.rule).frame(height: 1)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(c.title).font(.serif(14)).lineLimit(2)
                            Text("\(c.hash)  \(c.when)").font(.code(11)).foregroundStyle(Color.quiet)
                        }
                    }
                }
                .padding(.top, 8)
            }
            Text(dir.path.replacing(NSHomeDirectory(), with: "~")).font(.code(11)).foregroundStyle(Color.quiet).textSelection(.enabled)
        }
    }
}
