# Crate

Every project you've put on GitHub, in one place on your Mac. Each one gets its own cut-paper print, based on what it is: a chip for a kernel, a dial for watch firmware, a lit stage for an events platform.

- **Browse** by year, or search names, languages and descriptions.
- **Download** a project, then press **Run**. Crate works out the command from its files.
- **Back up** new work. A project in `~/Developer` with no copy on GitHub becomes a private repo once it hasn't changed for 10 minutes, as long as Crate is open. Crate won't upload one that seems to contain passwords or keys. You can turn this off in the **Project** menu.

## Build it

You need macOS 15 or later, Xcode, and a GitHub account. Crate shows the projects of whoever is signed in to GitHub's command line tool.

```sh
brew install gh
gh auth login --web
git clone https://github.com/once-human/crate.git
cd crate
./build.sh
```

This installs Crate in `~/Applications` and opens it. To edit it in Xcode, open `Package.swift`.

Projects you download go straight into `~/Developer`. To use another folder, change `root` in `Store.swift`.

## On your iPhone

Open `iphone/Crate.xcodeproj`, choose your team under **Signing & Capabilities**, pick your phone and press **Run**. Then type any GitHub username to see its public projects. With a free Apple account the app stops opening after 7 days, and running it again from Xcode brings it back.

## How it's organised

| File | What it does |
|---|---|
| `Repo.swift` | What a project is, and how to run one |
| `Ink.swift` | Paper, scissors and ink: colours, uneven edges, dry print |
| `Artwork.swift` | The prints, and which project gets which |
| `Store.swift` | The list, search, downloads and running projects |
| `Backup.swift` | Uploads new projects, after checking for secrets |
| `Shell.swift`, `GitState.swift` | Talk to `gh` and `git` |
| `Style.swift`, `CrateApp.swift` | Colours, type and the window |

To add a print, write a function in `Artwork.swift` and add its keywords to `subjects`.

Crate reads your projects through `gh`, so it never sees your GitHub password or token.

## Licence

[MIT](LICENSE)
