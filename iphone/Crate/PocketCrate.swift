import SwiftUI

@main struct PocketCrateApp: App {
    var body: some Scene { WindowGroup { Shelf().preferredColorScheme(.dark).tint(.clay) } }
}

extension Color {
    static let night = Color(red: 0.106, green: 0.102, blue: 0.094), ivory = Color(red: 0.96, green: 0.945, blue: 0.91)
    static let quiet = Color(red: 0.667, green: 0.639, blue: 0.588), clay = Color(red: 0.88, green: 0.54, blue: 0.42)
}

/// Reads your public projects from GitHub. No sign-in, so private ones stay on the Mac.
@MainActor @Observable final class Projects {
    var all: [Repo] = []
    var problem: String?
    private static let saved = URL.cachesDirectory.appending(path: "repos.json")

    private struct Remote: Decodable {
        let name, full_name, html_url, pushed_at: String
        let description, language: String?
        let fork: Bool, size: Int
        var repo: Repo {
            Repo(name: name, nameWithOwner: full_name, description: description, url: html_url, isFork: fork, visibility: "PUBLIC",
                 pushedAt: pushed_at, diskUsage: size, primaryLanguage: language.map { .init(name: $0) })
        }
    }

    func load() async {
        if all.isEmpty, let data = try? Data(contentsOf: Self.saved) { all = (try? JSONDecoder().decode([Repo].self, from: data)) ?? [] }
        do {
            var found: [Repo] = [], page = 1
            while true {
                let url = URL(string: "https://api.github.com/users/once-human/repos?per_page=100&page=\(page)")!
                let (data, reply) = try await URLSession.shared.data(from: url)
                guard (reply as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
                let some = try JSONDecoder().decode([Remote].self, from: data)
                found += some.map(\.repo); page += 1
                if some.count < 100 { break }
            }
            all = found.sorted { $0.pushedAt > $1.pushedAt }; problem = nil
            try? JSONEncoder().encode(all).write(to: Self.saved)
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
    @State private var projects = Projects()
    @State private var search = ""
    @State private var path: [Repo] = []
    @Namespace private var zoom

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
            .toolbar { Button("Surprise me", systemImage: "shuffle") { if let r = projects.all.filter({ !$0.isFork }).randomElement() { path = [r] } } }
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
