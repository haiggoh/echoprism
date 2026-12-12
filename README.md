# 📐 EchoPrism

A unified video and podcast player: YouTube watching and podcast listening
converge in one app — one library, one queue, smart links pairing the two
streams of the same show. Built with Tauri 2, React and Rust. No account, no
telemetry; search goes through public YouTube front-ends with the local
`yt-dlp` binary as the guaranteed fallback, podcasts through Apple's iTunes
Search API.

EchoPrism is an independent client — not affiliated with YouTube, Apple, or
any podcast publisher. See [docs/PRIVACY.md](docs/PRIVACY.md) for what the
app stores locally and what third-party services see, and
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) for attribution.

## Screenshots

| | |
|---|---|
| ![Feed](docs/screenshots/feed.png) | ![Search with the podcast directory](docs/screenshots/search-directory.png) |
| ![Player](docs/screenshots/player.png) | ![Settings](docs/screenshots/settings.png) |

More views in [docs/screenshots](docs/screenshots/); a landing page lives at
[docs/landing/index.html](docs/landing/index.html) (enable GitHub Pages to
publish it — a repo-settings toggle).

## Build from source

Requirements: Node 20+, npm, Rust (stable), and optionally `yt-dlp`
(`brew install yt-dlp`) for search.

```sh
scripts/build-from-source.sh
```

The script checks prerequisites, installs the locked dependencies, and
produces:

- `src-tauri/target/release/bundle/macos/EchoPrism.app`
- `src-tauri/target/release/bundle/dmg/EchoPrism_<version>_aarch64.dmg`

Run the app from the bundle, or install the dmg's contents into
`/Applications`.

### First launch (unsigned build)

The build carries no Apple signing identity, so Gatekeeper may block the
first launch: **right-click EchoPrism.app → Open**, or run
`xattr -cr <path to EchoPrism.app>` once.

### Staying up to date

Unsigned builds cannot self-update. Compare your build against the latest
release and rebuild when behind:

```sh
ECHOPRISM_REPO=haiggoh/echoprism scripts/check-updates.sh
scripts/build-from-source.sh
```

## Features

- One library for YouTube videos and podcast episodes, one queue, one player
- Smart links pairing the same story across the two streams
- Playlists: save the queue under a name and replay it in order; drag episodes
  from the feed straight into the queue
- Podcast directory search, subscriptions, background refresh, and OPML
  import/export
- Episode notifications (new episodes since your last visit), play history
- Hover storyboard previews on video cards
- Per-title-family play modes, chapters, SponsorBlock, downloads
- Light and dark themes, both contrast-measured; native macOS menu, Now
  Playing and media keys
- Opt-in, local-first crash reports — nothing uploads without you

## Requirements and floor

Base floor = an untouched Mac: `/bin/sh`, `/bin/bash` 3.2, **no** Command Line Tools, no
Homebrew, no node/npm/cargo. The launcher `bin/echoprism` is pure bash and runs there; the
one door probes WORKS at the base floor:

| door | base-floor verdict | root-free route |
|---|---|---|
| `echoprism` launcher (`bin/echoprism`, bash) | WORKS for `--help`/`where`; REASON naming the route when node/cargo is missing | node+npm: `curl -fsSL https://fnm.vercel.app/install \| sh` (or mise); cargo: `curl --proto '=https' -sSf https://sh.rustup.rs \| sh` — no admin rights |

`tests/test_doors.sh` asserts WORKS/REASON at the base floor and that a missing-dependency
reason names a root-free route (`floor-sandbox.sh macos --probe`). Floor declared in
`rtc-ship.json`: `shell_floor` 3.2 (door tests as the floor test command). The app itself
needs node/npm/cargo — on the base floor the launcher says so in one line instead of dying
silently.

## Development

```sh
npm install
npm run tauri:dev     # app with hot reload
npm run test:run      # vitest, one shot (npm test is watch mode)
npm run test:e2e      # Playwright (mock world, no backend needed)
cargo test --lib      # Rust unit tests (in src-tauri)
```

Docs and milestone plans live in `docs/plans/`; the delivery routes are
described in `docs/plans/2026-10-23-4-prep-delivery-routes.md`. Release
notes come from [CHANGELOG.md](CHANGELOG.md).

## Status

Pre-release. Known gaps are tracked in the roadmap
(`docs/plans/2026-10-19-release-roadmap.md`).
