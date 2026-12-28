import SwiftUI

@main struct PocketCrateApp: App {
    @AppStorage("user") private var user = ""
    var body: some Scene { WindowGroup { Group { if user.isEmpty { Welcome(user: $user) } else { Shelf(user: $user).id(user) } }.preferredColorScheme(.dark).tint(.clay) } }
}

extension Color {
    static let night = Color(red: 0.106, green: 0.102, blue: 0.094), ivory = Color(red: 0.96, green: 0.945, blue: 0.91)
    static let quiet = Color(red: 0.667, green: 0.639, blue: 0.588), clay = Color(red: 0.88, green: 0.54, blue: 0.42)
}

/// Asks whose projects to show.
struct Welcome: View {
    @Binding var user: String
    @State private var name = ""
    @FocusState private var typing: Bool
    private var clean: String { name.replacing(/[^A-Za-z0-9-]/, with: "") }
    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Crate").font(.system(size: 58, weight: .medium, design: .serif)).tracking(-1.5)
            Text("Every public project you've put on GitHub, each with its own print.").font(.system(.title3, design: .serif)).foregroundStyle(Color.quiet)
            TextField("GitHub username", text: $name).textInputAutocapitalization(.never).autocorrectionDisabled().focused($typing).submitLabel(.go)
                .padding(14).background(.white.opacity(0.08), in: .rect(cornerRadius: 10)).onSubmit { user = clean }
            Button { user = clean } label: { Text("Show projects").fontWeight(.semibold).foregroundStyle(Color.night).frame(maxWidth: .infinity).padding(.vertical, 6) }
                .buttonStyle(.borderedProminent).disabled(clean.isEmpty)
        }
        .padding(26).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.night).foregroundStyle(Color.ivory)
        .onAppear { typing = true }
    }
}

/// Reads someone's public projects from GitHub. No sign-in, so private ones stay on the Mac.
@MainActor @Observable final class Projects {
    var all: [Repo] = []
    var problem: String?
    var loading = false
    let user: String
    private var saved: URL { URL.cachesDirectory.appending(path: "\(user.lowercased()).json") }
    init(user: String) { self.user = user }

    private struct Remote: Decodable {
        let name, full_name, html_url: String
        let description, language, pushed_at: String?
        let fork: Bool, size: Int
        var repo: Repo {
            Repo(name: name, nameWithOwner: full_name, description: description, url: html_url, isFork: fork, visibility: "PUBLIC",
                 pushedAt: pushed_at ?? "", diskUsage: size, primaryLanguage: language.map { .init(name: $0) })
        }
    }

    func load() async {
        loading = true; defer { loading = false }
        let hadList: Bool
        if all.isEmpty, let data = try? Data(contentsOf: saved) { all = (try? JSONDecoder().decode([Repo].self, from: data)) ?? [] }
        hadList = !all.isEmpty
        do {
            var found: [Repo] = [], page = 1
            while true {
                let url = URL(string: "https://api.github.com/users/\(user)/repos?per_page=100&page=\(page)")!
                let (data, reply) = try await URLSession.shared.data(from: url)
                let status = (reply as? HTTPURLResponse)?.statusCode
                if status == 404 { problem = "GitHub has no one called \(user). Change the name from the person button."; return }
                if status == 403 || status == 429 { problem = "GitHub is limiting requests from this network. Try again in an hour."; return }
                guard status == 200 else { throw URLError(.badServerResponse) }
                let some = try JSONDecoder().decode([Remote].self, from: data)
                found += some.map(\.repo); page += 1
                if !hadList { all = found.sorted { $0.pushedAt > $1.pushedAt } }     // show each page as it arrives
                if some.count < 100 { break }
            }
            all = found.sorted { $0.pushedAt > $1.pushedAt }; problem = nil
            try? JSONEncoder().encode(all).write(to: saved)
        } catch is CancellationError {
        } catch { problem = all.isEmpty ? "Couldn't reach GitHub. Pull down to try again." : "Couldn't refresh. Showing your last saved list." }
    }
}

struct Print: View {
    let repo: Repo
    var width = 480
    @State private var image: CGImage?
    var body: some View {
        Color.white.opacity(0.06).aspectRatio(0.8, contentMode: .fit)
            .overlay { if let image = image ?? Artwork.cached(repo, width: width) { Image(decorative: image, scale: 1).resizable().scaledToFill() } }
            .clipShape(.rect(cornerRadius: 5))
            .task(id: repo.id) {
                guard Artwork.cached(repo, width: width) == nil else { return }
                let repo = repo, width = width
                image = await Task.detached { Artwork.image(for: repo, width: width) }.value
            }
    }
}

struct Shelf: View {
    @Binding var user: String
    @State private var projects: Projects
    @State private var search = ""
    @State private var path: [Repo] = []
    @Namespace private var zoom
    init(user: Binding<String>) { _user = user; _projects = State(initialValue: Projects(user: user.wrappedValue)) }

    private var shown: [Repo] {
        search.isEmpty ? projects.all : projects.all.filter { r in [r.name, r.description ?? "", r.language ?? ""].contains { $0.localizedCaseInsensitiveContains(search) } }
    }
    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if search.isEmpty {
                        Text("Crate").font(.system(size: 58, weight: .medium, design: .serif)).tracking(-1.5)
                    }
                    if let problem = projects.problem { Text(problem).font(.callout).foregroundStyle(Color.clay) }
                    if projects.all.isEmpty && projects.loading { ProgressView().frame(maxWidth: .infinity).padding(.top, 80) }
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 16, alignment: .top), GridItem(.flexible(), alignment: .top)], spacing: 26) {
                        ForEach(shown) { repo in
                            NavigationLink(value: repo) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Print(repo: repo).matchedTransitionSource(id: repo.id, in: zoom).padding(.bottom, 5)
                                    Text(repo.name).font(.system(.callout, design: .serif, weight: .medium)).lineLimit(2).multilineTextAlignment(.leading)
                                    Text([repo.language, repo.year].compactMap { $0 }.joined(separator: ", ")).font(.caption).foregroundStyle(Color.quiet)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 18).padding(.bottom, 30)
            }
            .background(Color.night).foregroundStyle(Color.ivory)
            .refreshable { await projects.load() }
            .searchable(text: $search, prompt: "Search projects")
            .toolbar {
                Button("Surprise me", systemImage: "shuffle") { if let r = projects.all.filter({ !$0.isFork }).randomElement() { path = [r] } }
                Menu("Account", systemImage: "person") { Section("Showing \(user)") { Button("Change GitHub user") { user = "" } } }
            }
            .navigationDestination(for: Repo.self) { Page(repo: $0).navigationTransition(.zoom(sourceID: $0.id, in: zoom)) }
        }
        .task { await projects.load() }
    }
}

struct Page: View {
    let repo: Repo
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Print(repo: repo, width: 960)
                Text(repo.name).font(.system(.largeTitle, design: .serif, weight: .medium)).padding(.top, 8)
                if let d = repo.description, !d.isEmpty { Text(d).font(.system(.title3, design: .serif)).lineSpacing(4) }
                Text("\(repo.language.map { $0 + ". " } ?? "")Last pushed \(repo.lastPushed). \(repo.size).").font(.subheadline).foregroundStyle(Color.quiet)
                if let url = URL(string: repo.url) { Link("View on GitHub", destination: url).buttonStyle(.borderedProminent).foregroundStyle(Color.night).padding(.top, 4) }
            }
            .padding(18)
        }
        .background(Color.night).foregroundStyle(Color.ivory)
        .navigationBarTitleDisplayMode(.inline)
    }
}
