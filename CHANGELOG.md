# Changelog

All notable changes to EchoPrism are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project
aims for [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

The release workflow publishes the section for the pushed tag, verbatim —
this file is the release notes' single source.

## [0.1.31] - 2026-12-12 — base-floor launcher reasons: missing npm/cargo name their root-free route; shell_floor 3.2 declared with door tests

### Fixed — the launcher's missing-dependency deaths named no install route (floor rollout Task 7/2)

- `bin/echoprism` died with bare `npm not found on PATH` / `cargo not found on PATH` — on an
  untouched Mac that is a dead end. Both reasons now name the root-free route in ONE line:
  node+npm via `curl -fsSL https://fnm.vercel.app/install | sh` (or mise), cargo via
  `curl --proto '=https' -sSf https://sh.rustup.rs | sh` — no admin rights.
- `tests/test_doors.sh` (new) probes the launcher at the base floor (`floor-sandbox.sh macos`):
  `--help` WORKS; `web` REASON with the route on the verdict line — RED before the fix
  (bare "npm not found"), green after. Runs under `sh` and `/bin/bash` 3.2.
- `rtc-ship.json` declares `shell_floor` 3.2 with the door tests as the floor test command
  (the launcher is pure bash; the app itself needs node/cargo, which the launcher names).
- README gains "Requirements and floor".

## [0.1.30] - 2026-11-19

### Fixed — audio-only no longer swaps in the Arabic AI dub on a mid-play URL refresh

- Root cause of the owner's 2026-11-19 retest of 0.1.29 (audio-only still
  Arabic on home wifi AND LTE hotspot) — two defects compounding:
  1. `hls_master::attr` split HLS attribute lists on every comma, but real
     googlevideo `#EXT-X-MEDIA` lines carry commas **inside the quoted URI**
     (`…/cps/538/met/1795097757,/mh/…` — all 52 rungs in the live capture),
     so the chosen original-audio rung's URL was truncated at the first
     internal comma and googlevideo 403'd it (live log 14:16:02).
  2. The proxy's 403/410 refresh (`refresh_ytdlp_url`) then re-ran yt-dlp and
     returned the **first** `m3u8_native` format of the fresh dump — and
     YouTube lists the 233/234 AI-dub renditions first, alphabetical by
     language code, so 233-0 is the Arabic dub. The `/stream/` audio route
     serves that URL raw, so WebKit played Arabic; video mode escaped only
     because `/hls/` masters are rewritten at serve time by
     `force_original_audio`.
- **Fixes:** HLS attribute parsing is now quote-aware (`split_attrs` at every
  parse/rebuild site), so rung URIs survive intact end to end; the refresh
  keeps the entry's resource kind and applies the same
  `is_audio_hls_format && !is_dubbed` predicates as the resolve path
  (honouring a known `format_id`, falling back to the dub-filtered ranked
  head for audio); and `handle_hls` parses the `olang=` query **before**
  `force_original_audio` runs (it used to run with `original_lang=None`, so
  bare-name masters passed the geolocation `DEFAULT=YES` dub through).
- Pinned by a real sanitized `-J` dump fixture
  (`src-tauri/src/fixtures/yt_dlp_dump_with_dubs_2026-11-19.json`: 233-0
  ar-dub first … 233-11 en-original) and the live master capture
  (`master_app_capture.m3u8`): refresh-never-lands-on-a-dub,
  video-refresh-returns-a-master, format_id preservation, olang-default on
  bare names, and comma-carrying-URI preservation tests were all watched RED
  on v0.1.29 and are GREEN on this branch.

## [0.1.29] - 2026-11-19

### Fixed — video mode errors auto-retry instead of stranding on a toast

- Owner live report: switching to video errored once with no automatic retry.
  The media-error handler only retried when the resolve was a **cache hit**;
  a cold resolve whose fallback URL died went straight to the "Stream error"
  toast. Now ANY media element error retries the resolve once per episode
  (loop-guarded); the toast surfaces only if the retry also fails.

### Changed — the first click on a card plays it

- Owner ruling 2026-11-19: "it should always work on the first click".
  `card_click_action` default is now **`play_now`** (schema default + migration
  rewrites stored `queue`/`auto` rows); "Add to queue" remains a choice in
  Settings.

### Instrumented — audio-rung choice is now diagnosable from the log

- The audio resolve path logs the derived original language, the chosen
  233/234 rung (id/note/lang), and every master audio rung (`lang:name`) plus
  the chosen variant URI. The decision functions are pinned by a
  live-capture fixture (`master_app_capture.m3u8`, captured via the app's own
  helper dump): the English original rung wins with AND without `olang`, and
  the served master marks exactly that rung `DEFAULT=YES`.

## [0.1.28] - 2026-11-19

### Fixed — audio-only never lands on the Arabic dub anymore (the real root cause)

- Owner retest of 0.1.27 still got Arabic in audio-only. True root cause,
  confirmed in the live log: when the dump's `233-11` (English original)
  rung's edge 403s on a mobile link, the resolver fell through to the
  **master-variant** path, and the master served on such requests has
  **bare language-named rungs** (no `LANGUAGE` attribute, no "original" in
  the name). With no positive signal, the code effectively took the first
  rung — and YouTube orders rungs alphabetically by language code, so the
  first is **always Arabic** (`ar`).
- **Fix:** a master rung is now chosen only with a positive signal —
  `LANGUAGE ==` the video's original language (from the `-J` dump, robustly
  derived incl. the "original"-noted rung's language) or NAME containing
  "original". With bare names there is **no guess**: `best_audio_variant`
  returns None and the master is served with DEFAULT flags untouched. And
  the dump's own dub-filtered audio-HLS rung (`233-11`) is now returned
  even when its probe fails — the proxy's refresh-on-403 covers play-time
  403s — so the master path is a last resort only.
- Hardened fixtures: `master_bare_names.m3u8` (ar/de/en bare names, de
  DEFAULT=YES — the geolocation shape) is the **red mutation**: with
  olang=en and no LANGUAGE attrs, selection must return None and DEFAULT
  must pass through unchanged; with LANGUAGE attrs, the original wins.

## [0.1.27] - 2026-11-19

### Added — subtitle controls (off by default)

- Settings → Preferences gains **"Show subtitles"** (default **OFF** — WebKit
  auto-shows the AUTOSELECT subtitle rung otherwise, which is why subtitles
  appeared by default) and a **"Subtitle language"** select (en, de, es, fr,
  it, pt, ru, zh, ja, ko, hi, ar; default `en`; disabled while subtitles are
  off). The proxy rewrites every served HLS master per the policy: off drops
  all `TYPE=SUBTITLES` rungs; on keeps only the chosen language as
  DEFAULT=YES.

### Fixed — audio-only landing on the wrong (Arabic) dub

- Root cause (verified with a live dump + master of the owner's video, and
  pinned by a red-mutation test): YouTube orders audio rungs alphabetically by
  language code (ar, de, …), so a "first rung wins" pick always lands on
  Arabic. When rung names lack "original", selection now keys on
  `LANGUAGE ==` the video's original language (from the `-J` dump, passed to
  the proxy as `&olang=`); dub rungs are still dropped from served masters.
  The red-mutation fixture (bare ar/de/en rungs, olang=en) proves en wins.

## [0.1.26] - 2026-11-18

### Fixed — AI auto-dubbed audio really off by default this time

- v0.1.25's note-only dub filter missed the progressive dub rungs, whose
  `format_note` is just the language ("Arabic, low") — the owner got an Arabic
  audio-only play when the HLS probe failed. Root-caused live on the owner's
  video: the dump lists `233-N/234-N` HLS rungs as "<lang> - dubbed" and the
  originals as "English - original (original)", and the HLS master's audio
  rungs as `NAME="<lang> - dubbed"` vs `NAME="English - original"`.
- **Fix:** `is_dubbed` now also rejects audio-only rungs whose `language`
  differs from the video's original language (the dump's top-level
  `language`), or whose note is a bare language name without "original".
- **And the served master is rewritten** (`hls_master::force_original_audio`,
  applied by the proxy to every master): all "- dubbed" audio rungs are
  dropped and DEFAULT=YES/AUTOSELECT=YES is forced onto the original rung — so
  video mode can no longer pick the geolocation-chosen dub either.
- Fixture: a sanitized REAL master captured from the owner's video
  (`master_with_dubs.m3u8`) — the red-mutation fixture for both fixes.

## [0.1.25] - 2026-11-18

### Fixed — audio-only stalls for minutes when yt-dlp omits the 233/234 audio-only HLS rungs

- Owner live report 2026-11-18 (v0.1.24): audio-only played a 28–64 MB
  **progressive** audio file through the proxy — the §10 A fragment walk, i.e.
  minutes-long start AND seek stalls. Video was fine (HLS master). Not a
  network issue (IPv6 and IPv4 probes both 200; reproducible on any network):
  YouTube serves the 233/234 rungs only in *some* `-J` dumps, and when absent
  the app fell through to progressive.
- **Fix:** when 233/234 are absent (or their probe fails), audio mode now
  takes the audio-only `#EXT-X-MEDIA` rung of the **video HLS master** (present
  whenever video HLS works), served through the local proxy and probed like
  any other rung. Progressive audio stays only as the last-resort fallback.

### Fixed — YouTube AI auto-dubbed (geolocation-translated) audio is OFF by default

- Owner report 2026-11-18: an English interview auto-played with a German AI
  redub; the app passed no setting to prevent it.
- **Fix:** formats whose `audio_track.kind == "dub"` or `format_note` mentions
  dub/translation are rejected in every selection path (candidate ranking,
  233/234, HLS master, progressive fallback, master audio rungs). Original
  audio is always the default. A settings allowlist of never-translated
  languages (e.g. en+de) with other languages dubbed by default is a possible
  later option — deliberately not in this release.

## [0.1.24] - 2026-11-18

### Added — optional "YouTube player" embed mode (OFF by default)

- **Settings toggle** "Use YouTube's player for video (faster start, may show ads it fails to block)" (`use_youtube_player` preference, default false, persisted like every other setting).
- **Faster video start via YouTube's own player:** the local proxy serves `/embed/player.html` from its own origin (valid `127.0.0.1` referrer — without it YouTube answers error 153), and the player stage hosts ONE persistent iframe driven over postMessage. Spike numbers: warm `loadVideoById` ≈ 0.46 s vs 5.4 s cold.
- **Honest fallback:** player errors 150/101/153/5/100 log one line and switch the episode to the normal extractor pipeline automatically. Audio-only never uses the embed; with the toggle off there is zero embed traffic (e2e-pinned).
- **Ad pruning:** the host page wraps fetch/XHR and json-prunes `adPlacements`/`playerAds`/`adSlots` from player responses (unit-tested). A versioned Safari content-blocker rule list ships in `src-tauri/resources/adblock/` ready to attach when wry exposes `addContentRuleList` (it currently does not).
- **Tests:** unit (protocol, queue-until-ready, prune fixtures, integration selection rules + error-150 fallback), webkit e2e with the host page stubbed at the proxy origin (play/seek flow, fallback plays the real HLS master, toggle-off zero traffic). Commands posted before the host page is ready are queued (measured: postMessage to a not-yet-loaded iframe is lost).

## [0.1.23] - 2026-11-18

### Fixed — the Feed header search box actually searches

- The header input bound its text but had no submit handler (inert control). It now submits to `/search?q=<query>` on Enter — the surface SearchScreen already prefills and runs from — and carries an `aria-label` for the axe scans. Covered by the new e2e `F02-H2` (RED before the fix, GREEN after, both projects).

### Hardened — gate timing tests no longer flake under full-suite load

- The extractor gate tests failed only in full-suite runs right after the playwright suite (passing solo). Lock windows widened 1–2 s → 3 s so the 300 ms polls are guaranteed to land while locked under load, `available_at` moved far-future so success can only come from the lock, the counting-stub counter path is now unique per test (the pid-only path collided across parallel tests in one binary), upper timing bounds widened to 3 s while staying far below the 10 s gate ceiling / 5 s client timeout, and the dual-stack resolve retries under load with its assertion unchanged. Extractor tests 42/42 twice in a row plus the full lib suite 251/251 after the change.

## [0.1.22] - 2026-11-17

### Fixed — playhead jumped on video<->audio-only switches (owner report 2026-11-17)

- **Root cause:** a cache-hit re-resolve returns the SAME stream url, and the always-mounted `<audio>` element still carries it as `src` on the second video→audio leg, so the format-switch position restore (which only ran on a src *change*) was skipped and playback resumed at the element's own stale position.
- **Fix:** the player's element-sync effect now restores the stored position whenever the active media element *identity* changes, not only when the src string changes (`PlayerProvider.tsx`).
- **Evidence:** unit discriminant RED→GREEN; WebKit e2e `e2e/position-switch.spec.ts` with a 3-leg cache-hit test that pins the same-url shape (audio `src` unchanged across the re-resolve) — deleting the fix turns leg 3 RED in the real engine, restoring it GREEN. Cross-family validator (Nemotron 3 Ultra) finding addressed. Gates: tsc/eslint EXIT:0, vitest 407/407, e2e 74/74 both projects.

## [0.1.21] - 2026-11-17

### Fixed — v0.1.20 release crash (dyld exit 134) on every Mac

- **Net-monitor helper is now loaded at runtime, never linked.** The released v0.1.20 .app linked `libepnetmonitor.dylib` by an absolute CI build path and `dyld` aborted (exit 134) on launch for every user. The binary no longer carries any link-time dependency (`otool -L` shows 0 entries); the helper is `dlopen`ed via `libloading` (pinned) from the bundle Resources dir, then the dev `gen/` dir. When the helper is missing the app launches normally, one warning is logged, and the Settings "audio only on metered networks" toggle is disabled with a reason. Verified live: the produced .app, copied to a fresh temp dir, launches and plays.

### Added — native HLS end-to-end in WebKit (the shipped engine)

- **WebKit Playwright project + HLS e2e specs** next to chromium: the HLS master reaches `playing` with real pixels (`videoWidth > 0`) and playback progress (`currentTime > 0`) through the app's real player path (feed card → Play now → PlayerProvider → media element), a broken master (404) lands on the progressive `fallback_url` and plays, and the served master is filtered by the quality cap — asserted on the committed fixture through the pure filter AND the served `/hls/` route.
- **Committed HLS fixtures** (180p + 360p VOD + progressive + audio-only renditions, < 300 KB, regeneration commands in `e2e/fixtures/hls/README.md`), served in tests by a dev-only `/test-media` middleware (`apply: 'serve'`) — no fixture bytes can reach the production bundle (verified after `npm run build`).
- **Fixture-integrity tests** pin the committed fixture bytes on disk: the master lists exactly the expected rungs, every referenced variant playlist and segment exists, and the fallbacks are real containers (ftyp box).

### Fixed — playback start (proven root causes, measured live)

- **Audio-only ~113 s → ~2 s**: audio mode now plays the audio-only HLS rendition (`m3u8_native`, no video codec) instead of the fragmented progressive m4a — WebKit walked ~158 moof/mdat fragments one HTTP hop each (measured 101 requests / 105 s); the audio-only HLS rendition reaches `playing` in 1.1 s locally and **4 media requests in 2.9 s** in the WebKit e2e delivery probe. The progressive audio-only format rides along as `fallback_url`. A video-bearing m3u8 entry is never chosen in audio mode (pinned by tests, discrminant-verified).
- **Video 15–27 s → ~2 s: persistent pre-warmed yt-dlp extractor.** Each click no longer spawns a new yt-dlp process (10–30 s of start-up on a typical Mac). One long-lived Python helper (`resources/ytdlp_helper.py`) is spawned at app launch, imports `yt_dlp` once (that import is the pre-warm), answers one line-delimited JSON request per stdin line, is restarted on crash, killed with the app, bounds every request at 30 s, and falls back to the one-shot binary on any failure. Measured live (IPv4): three warm cold-resolves at 1.8 / 2.9 / 4.7 s (`ytdlp_ms`, single helper pid) versus 13–32 s for the one-shot spawn.
- **One extraction serves both modes**: the parsed yt-dlp dump is cached per video (10 min TTL), so a mode switch is a cache hit instead of a second extraction (pinned: audio + video resolves on one video run yt-dlp exactly once).
- **Dead config removed**: `player_client=mediaconnect` was silently ignored by yt-dlp 2026.10.26 ("Skipping unsupported client") — the v0.1.20 "fewer clients" measurement actually measured the defaults. No `--extractor-args` is passed on any `-J` run anymore, and `--no-warnings` is gone from `-J` runs: yt-dlp warnings now go to the app log at WARN (helper stderr is forwarded).
- **Truthful start-up timings**: `instances_ms` covers only instance attempts (it previously swallowed the whole yt-dlp fallback), a play that joins an in-flight pre-resolve reports `path="joined"` with the wait in `joined_ms`, and the record's `source` labels the mode actually played instead of the toggle at click time.

### Fixed — accessibility and cleanup

- **Feed cards** are no longer focusable containers with no role (a screen reader announced nothing on tab); their actions are the two real buttons ("Play now", "Next/End"). The feed's scroll region is a focusable `role="region"` like every other screen. The focus-ring spec now waits for the painted ring (box-shadow transitions) instead of reading it mid-transition.
- **v0.1.20 dead code removed** (grep-proven, 0 non-test call sites): `InstancePool::mark_degraded` / `note_resolve_outcome`, `PollOutcome.status` / `.waited`, and the never-read `CachedStream.fallback` — `StreamInfo.fallback_url` remains the one fallback channel. Cargo build warnings from the library: 3 → 0.

## [0.1.20] - 2026-11-16

### Added — browser-fast playback start (YouTube ≈ ad-blocked browser, audio-only never slower, podcasts instant)

- **Start-up timer**: every play logs click → URL → first frame with per-stage timings (instances / yt-dlp / gate / probe) and `path` (pre-resolved vs cold); last 50 kept, one greppable `startup total_ms=` line per play, plus `recent_startups` for the owner dogfood.
- **Pre-resolve cache**: hover dwell (400 ms) and the next 2 queue items pre-resolve into a gate-passed cache keyed by (episode, mode); a click during a pending pre-resolve awaits the single in-flight resolve; concurrent prefetches capped at 2; entries expire at the googlevideo `expire` param minus 10 min; errors never cached; media error invalidates before re-resolve. Measured live: warm click ≈ 13 µs (cache hit).
- **Polled `available_at` gate**: the googlevideo lock is now polled directly (1-byte Range GET every 300 ms, 10 s ceiling) instead of sleeping until `available_at` — measured ~2 s saved per cold resolve (the lock opens ~2 s early). Polling never goes through the stream proxy (whose 403 handler would re-run yt-dlp per poll).
- **Per-capability instance health**: stream eligibility is judged by `/streams/<id>` (probe id `jNQXAC9IVRw`), not `/search` — bot-blocked instances no longer cost ~0.8 s per click or get re-admitted every 5 min.
- **Capped adaptive HLS video**: video resolves to the HLS master served by the local proxy, filtered to the cap (Apple's player starts on the first listed variant; measured with a real WKWebView that it limits variants to the element's pixel size, so one master at the fullscreen cap suffices). HLS URLs are not `available_at`-gated (measured) — cold video skips the gate entirely. Progressive format rides along as a one-shot fallback.
- **Faster cold extraction**: yt-dlp runs with `player_client=mediaconnect` on every extraction (measured fastest client set keeping both audio-only and HLS formats).
- **Audio-only purity**: audio-only never falls back to a muxed video format (Piped or yt-dlp) — it errors and falls through to yt-dlp instead of fetching video bytes.
- **Podcast tracker stripping**: known tracker prefixes (podtrac, pdst.fm, pscrb.fm, mgln.ai, chartable, op3, vpixl) are stripped from enclosure URLs (measured 5-hop megaphone chain → 1 redirect, 206 in ~0.3–2 s), with the original URL as a one-shot fallback; queue-origin prefetch pre-follows remaining redirects; hover never triggers podcast requests. Toggle in Settings.
- **Settings → Playback quality**: windowed/fullscreen caps (480–2160/no cap), start quality, data saver (forces 480p), audio-only-on-metered with restore/ask, podcast tracker toggle.
- **Audio only on metered networks (Mac, opt-in)**: NWPathMonitor `isExpensive`/`isConstrained` drives an origin-tracked audio-only switch that restores your own choice on a normal network (or asks), with an "auto" badge.

### Fixed
- Live-test follow-ups from the startup measurements folded in (gate timing stamps, fallback ordering).

## [0.1.19] - 2026-11-14

### Fixed — dead instances are now skipped after repeated resolve failures; dev mode stops reloading on every commit

- **Stream latency (stream-ahead option 0, refined):** `resolve_stream` reports which instances were attempted and failed *and* which one served; each failure increments a per-instance streak, and at 3 consecutive failures the instance is marked `Failed` and excluded from candidates entirely — previously it was only reordered last, so its timeout still burned on every resolve (dev log 2026-11-14). The 5-minute background probe is the only way back to Healthy (it clears the streak on a passing probe). Pure streak logic unit-tested; suite 194/194.
- **Dev mode:** vite no longer watches `docs/`, `e2e/`, `src-tauri/` — every ship's commit there forced a full page reload and raced tauri's rebuilds into HMR failures.
- Also verified this round: clippy is at 0 (the old warning waypoint is stale), and the duplicate `reqwest` major is the macOS system-proxy path (`system-configuration`) — deliberately kept, it is load-bearing on the corporate network.

## [0.1.18] - 2026-11-14

### Fixed — the last axe violation: the mini player's title button now has a matching accessible name

- WCAG 2.5.3 `label-content-name-mismatch`: the title button's two `<p>` elements concatenated in `textContent` with **no separator**, so no accessible name could ever contain the visible text. Title and channel now render in one `<p>` (separator inside the span), and the accessible name reads `Open player: <title> — <channel>` — the DOM text and the name match exactly. This was the last failing e2e spec (suite: 34 passed / 1 failed → 35/35 with this).

## [0.1.17] - 2026-11-14

### Fixed — the e2e suite is fully green on the shipped tree

- The last 4 e2e failures were stale-spec plumbing, not app bugs: the queue specs' `goto('/feed')` after seeding the queue-behavior preference was a full page load that reset the in-memory mock DB — they now navigate via the sidebar link (client-side) after clicking the Preferences tab (the Settings screen defaults to Instances). 3/3 green.
- The mini player's title button accessible name now uses a plain space between title and channel (`Open player: <title> <channel>`) — the em-dash broke the contiguous visible-text substring WCAG 2.5.3 requires, so axe flagged it even with the channel included. The axe failure message now prints 600 chars of the offending element's HTML.

## [0.1.16] - 2026-11-14

### Fixed — the e2e suite is green again, one real accessibility defect caught, and dead instances stop burning every resolve

- **e2e suite repaired (9 → 0 failures):** the failures were stale specs predating batch 4's UI — the card gained a second legitimate "Play now" button (Playwright strict-mode) and the queue button's label became Settings-driven. Specs now disambiguate (`.first()`) and seed add-to-end through the real Settings flow; the axe helper names the offending element's HTML in its failure message. Playwright's browser binary also needed installing in fresh checkouts (`npx playwright install`) — without it every test fails at launch.
- **Accessibility:** axe caught a real one — the mini player's title button announced only the episode title while visibly showing the channel too (WCAG 2.5.3 label-in-name). Its accessible name now reads `Open player: <title> — <channel>`.
- **Start latency (stream-ahead option 0):** `resolve_stream` now reports which instances were attempted and failed, and the command layer degrades them in the pool — previously selection filtered `Failed` instances but nothing ever *set* that state from a resolve attempt, so dead instances burned their timeout on every single play. Degraded instances are still tried (last in the health order), so the feedback loop is self-healing. Live-tested: two dead instances are reported by id and the yt-dlp fallback resolves.

## [0.1.15] - 2026-11-13

### Fixed — a failed seek recovers instead of stranding playback; the database stops starving under load

- **Seek recovery (the audio-only large-seek stall, owner-confirmed 2026-11-12):** an out-of-buffer seek whose request fails fired a media `error` that the guard swallowed with a toast claiming "playback continues" while the errored element was permanently dead — small jumps stayed inside the element's buffer and never hit the failed request, which is why only large seeks stalled. The swallowed path now logs full element diagnostics (which layer failed, on which streamUrl) and RECOVERS: re-resolves the stream and re-applies the sought position. Live instrument: the upstream serves 90%-offset Ranges in ~0.5s, exonerating googlevideo.
- **Database pool capacity 5 → 10 + WAL:** `Failed to load episode: pool timed out while waiting for an open connection` (owner dev log, ×5) — the 5-connection pool starved under per-keystroke search stores + concurrent feed refresh + smart-link matching, and sqlx's 30s default acquire turned that into outright failures. WAL keeps searches reading while feed refreshes write; the pool config is extracted and test-pinned (8 simultaneous checkouts, writer serialization).
- **Corporate-WiFi TLS:** reqwest now uses `rustls-tls-native-roots` — the macOS keychain's roots load, so a corporate TLS-interception CA validates instead of failing every request (the corporate-network retest itself stays with the owner).
- **Search ordering:** the podcast directory renders ABOVE the episode results (owner preference: directories first).
- **Play-bar padding:** the fixed mini player no longer covers the page's last row — the scroll container gains the bar's height while an episode is loaded (the owner's unreachable Subscribe button).
- **Clippy 20 → 0**, including a real hazard: the SponsorBlock cache's write guard was held across an await point, blocking every other cache reader/writer for the whole suspension.

### Known issues carried forward

- Initial playback still pays the full resolve chain (instance fallback on every resolve + yt-dlp + `available_at`); the stream-ahead design (instance short-circuit, hover prefetch, queue pre-roll) is in `docs/plans/2026-11-13-stream-ahead.md` awaiting an owner look at options 1–2.
- The corporate-WiFi retest and a repro of the Play-now queue-append report are with the owner.

## [0.1.14] - 2026-11-12

### Fixed — release bundles no longer trip Gatekeeper's "damaged" verdict

- Measured cause: the bundler left a `linker-signed` binary with an inconsistent bundle resource seal — `codesign --verify` failed "code has no resources but signature indicates they must be present" — and with Homebrew's `com.apple.quarantine` applied, macOS arm64 rejected the app as "damaged" and recommended the Trash. The same binary had run fine when launched from the terminal, which is how it shipped four releases unnoticed (quarantined Finder launches were the only path that refused).
- Fix: the release workflow ad-hoc signs the bundle (`codesign --force --deep --sign -`) before packaging, so the seal is consistent; quarantined installs now get the ordinary "unidentified developer" first-launch flow instead of "damaged".
- The landing page's remedy command was also broken: `xattr -cr` fails on current macOS (`xattr` dropped `-r`); the documented form is now `xattr -d com.apple.quarantine /Applications/EchoPrism.app`.
- Also in this release: React Router v7 future flags opted in (silences two advisory warns per launch), and `node_modules` is untracked (17,437 files were committed despite `.gitignore`; npm rewrites kept re-dirtying every checkout and tripping the ship gate's dirty check — fresh clones now install a proper ignored tree).

## [0.1.13] - 2026-11-11

### Fixed — preferences could not persist on real installs (live-confirmed)

- Measured cause: `get_preferences` errored `Preferences not found` when the `user_preferences` row was absent, and the settings command saves via read-modify-write (`db.get_preferences()` then `update_preferences`) — so on any install whose database came from migrations alone (every real install: the row existed only in `scripts/seed.sql` and the test fixtures), reading AND saving preferences failed. Live-confirmed 2026-11-11: the audio-only toggle's save failed and the preference did not persist (log: two read failures, one save failure).
- Fix: `migrate_data` now `INSERT OR IGNORE`s the `user_preferences` row for `current-user`, mirroring the existing `users` seed — same trap, one table over, as that seed's own comment records. Every column has a schema `DEFAULT`, so the seed names only the key; existing profiles pick the row up on their next launch (migrations re-run idempotently at every startup).
- Tests: three new tests derive their state from `migrations::run` alone — fresh install, save round-trip, and a pre-seed database (schema only) gaining the row on re-migration. All three were red before the fix and green after (191 passed / 0 failed total). The db fixtures had been satisfying the requirement implicitly (`fresh_pool` inserts the users row by hand), which is why the 188-test suite never caught it.

## [0.1.12] - 2026-11-05

### Fixed — the audio-only toggle restarted at 0:00 (owner 2026-11-05)

- Measured cause: switching video→audio-only re-resolves the stream and assigns a new `src`, but **WebKit resets a `currentTime` written before `loadedmetadata`**, so the position restore was lost; the fresh element's first `timeupdate` then wrote 0 into the store, and the playbar showed 0:00. The restore is now held in a ref, re-applied on `loadedmetadata`, and `timeupdate` is ignored while it is pending (cleared on `seeked`, and on error so it can never freeze position updates). Reproduced in jsdom with an element that drops pre-metadata writes (3 tests red before, green after); toggling while paused and a rapid audio→video→audio toggle are covered.
- Dragging the playbar in the moment before the new element has loaded its metadata now WINS over the pending restore (it used to be yanked back to the old position). Found in the branch's own final review, with a red-first test.

### Changed — the play controls now sit in the centre of the bottom bar (owner 2026-11-05)

- The bottom bar is a 3-column grid at ≥1000 px, so the transport sits exactly at the bar's centre (measured ≤0.5 px off; it was 28.8 px right of centre at 1200 px before). Below 1000 px the bar keeps the old flex layout, because a centred 360 px transport and the actions group cannot both fit in the 800 px minimum width — measured overlap at 800–900 px, clean at 1000/1200/1280. The bar's time readout and speed control now hide below `xl`, where they did not fit beside a centred transport.
- The play triangle is optically centred everywhere: the old points left its centroid at x≈9.67 in the 24×24 box (reads left-shifted), the new shared `PlayIcon` puts it at x≈11.67. All five copies (mini player, card overlay, card action bar, podcast directory, queue row) now use it.
- Clicking the mini player's bottom-left **thumbnail or title** opens the player — previously the only way to bring a backgrounded video back was the "Open full player" button. Every card / directory / queue / playlist "Play now" already navigated through the one shared path; tests now pin that.

### Added — a splash you actually see (owner 2026-11-05)

- Measured in the dev build: the HTML arrives at ~260 ms but `main.tsx` only evaluates at ~882 ms (blank window until then), and the React splash that already existed was on screen for ~12 ms. `index.html` now ships a **static pre-splash** inside `#root` (inline prism mark, pulsing, on `#0A0E1A`) so the first frame is branded, and the React splash is held until init is done **and** at least 900 ms (`SPLASH_MIN_MS`) have passed since mount.

### Docs

- Refreshed all eight `docs/screenshots/*.png` (Pages + README) against the fixed UI; the player capture had been broken since card clicks started queueing — it clicks the card's Play now button now.

### Gates

- `tsc` clean, `eslint --max-warnings 0` clean, vitest **366 passed** (was 347; +19 for the round 6 behaviours), cargo **188 passed / 0 failed / 10 ignored** (the new live mid-stream Range test is `#[ignore]`), `cargo build` clean. Playwright: the new `transport-centre.spec.ts` 2/2 green; the 8 pre-existing e2e failures reproduce identically on v0.1.11 (`6ec0682c`, verified in a scratch worktree).
- Live checks run on 2026-11-05: `live_round6_youtube_resolves_to_streamable_media` and the new `live_round6_audio_only_mid_stream_range_seek` both pass against real YouTube (audio-only Range at 50 % → `206`, `Content-Range: bytes 32011074-64022147/64022148`, 68 KB streamed), and googlevideo advertises `accept-ranges: bytes`, which the proxy forwards.

## [0.1.11] - 2026-11-05

### Fixed — YouTube playback "Stream error" (owner 2026-11-05 ~12:40, verified working in the dev build)

- Root cause measured live: yt-dlp's `-J` formats carry an `available_at` timestamp (~4 s after extraction), and googlevideo answers **403 to every request before it** (same URL: t+0 403, t+2…8 s 206). The resolver probed at once; the proxy's refresh re-extracted a *new* not-yet-available URL and retried at once (403 again). The 0.1.10 note "URLs expire within seconds" was this effect, read inverted. The resolver and the refresh path now wait for `available_at` (capped at 10 s) — the same wait yt-dlp's own downloader does ("Sleeping N seconds as required by the site"). Expect a ~4–6 s pause before YouTube playback starts.
- The visible error was a masking bug: with every real format 403ing, the candidate loop fell through to a **storyboard** "format" (scrubber sprites, `i.ytimg.com` `image/webp`); a 1-byte probe accepted it and WebKit was handed an image (MediaError 4). Storyboards are now excluded and a probe answered with `image/*` or `text/*` is rejected.
- Audio-only playback of YouTube stopped at exactly 5:00 (MediaError 2): the stream proxy had a 300 s *total* request timeout, and googlevideo throttles audio-only to ~2× playback rate (~32 KB/s), so one request streams for many minutes. The proxy now uses a 15 s connect + 60 s idle-read timeout.
- A proxy refresh keeps the format the stream started on instead of the top-ranked one.
- The media-error log line now carries `MediaError.code`, `networkState` and `readyState`.

Known, next: switching to audio-only restarts at 0:00 instead of the playhead; seeking in audio-only does not work.

Gates: cargo 188/188 (+5 new, each mutation-checked red; +1 live test, real yt-dlp → proxy → 206 video/mp4 2 MB and audio/mp4 256 KB), vitest 347/347, tsc clean, eslint clean.

## [0.1.10] - 2026-11-05

### Fixed — YouTube playback stuck / failing entirely (owner 2026-11-05 ~10:50)

- Root cause measured live: googlevideo stream URLs expire within seconds — a fresh URL answers 206 at 3.7 MB/s, the next one generated seconds later 403s instantly. A resolve-time probe cannot cover the webview's later load. The local stream proxy now takes a refresh callback (re-runs yt-dlp `-J` for a fresh URL+headers) and retries the in-flight request when the upstream answers 403/410. Delivery test: 403 → refresh → 206 with the fresh body. Live e2e (real yt-dlp → proxy → 200/206, 512 KiB streamed) green.

Gates: cargo 183/183, vitest 347/347, tsc clean, eslint clean, 0 build warnings.

## [0.1.9] - 2026-11-05

### Fixed — audio-only playback of YouTube videos (owner 2026-11-05)

- yt-dlp stream candidates are now PROBED (1-byte Range GET, through the local proxy when headers are present) and the first that answers 200/206 wins — live-measured: the same googlevideo format answered 403 on one edge and 206 on another within minutes, which is why audio-only still failed intermittently. Chosen host+status is logged.
- PlayerProvider discards a mid-flight resolve whose format was toggled (re-resolves for the new format) and logs the streamUrl on media-element errors.

Gates: cargo 182/182, vitest 347/347, tsc clean, eslint clean. Live e2e (real yt-dlp → proxy → 206) green.

## [0.1.8] - 2026-11-04

### Fixed

- Audio-only yt-dlp picks are progressive direct URLs only — an HLS manifest cannot play in an `<audio>` element (the "Seeking…" error loop). (Missed by the 0.1.7 tag; shipped here.)

## [0.1.7] - 2026-11-04

### Fixed — live-run round 4 (branch fix/2026-11-04-round-4)

- Matcher: stale links are re-scored on every Run Matching and DELETED when they no longer pass the gates (the 95% "iPhone X Review ↔ iPhone Duo review (emotional)" false positive from the char-fuzzy era disappears); certain pairs upgrade to 100%. Channel-name similarity is only a soft signal — channel LINKING still requires shared confirmed episodes. Branding segments strip only on the exact (podcast) channel name or livestream/live tags. Fixed a words_match arg-order bug in the word-level fuzzy.
- Audio-only yt-dlp picks are progressive direct URLs only (an <audio> element cannot play HLS manifests — the "Seeking…" loop).
- Smart-link matching fires on playback start (debounced 30 s) so the twin-switch button appears whenever a match exists.

Gates: cargo 181/181, vitest 347/347, tsc clean, eslint clean.

## [0.1.6] - 2026-11-04

### Fixed — live-run round 3 (branch fix/2026-11-04-round-3, 6 commits; owner run 2026-11-04 ~17:55 CET)

- Stream error root cause fixed properly: Piped `/streams` is 500-gated (verified live), so resolution fell to yt-dlp, whose googlevideo URLs need headers a media element cannot send. yt-dlp `-J` formats are now parsed and headered URLs are served through a new local 127.0.0.1 proxy that forwards Range and streams the body (seeking works). Audio-only of YouTube videos works again.
- Audio-only is a no-op for video-less episodes: the player stage no longer flips podcast episodes between the video branch and the art stage when the toggle changes; square podcast covers keep their shape.
- Podcast video enclosures: refresh moves a misfiled video/mp4 enclosure from audio_url to video_url ("Was jetzt? – Die Woche" verified live to publish video-only enclosures), so such episodes play as video.
- Matcher: word-level fuzzy matching ("iPhone X Review" vs "iPhone Duo review (emotional)" no longer pairs), branding segments must relate to a known channel or be livestream/live tags ("(emotional)" is content), a +/-2-day date hard gate when both dates are known, and unconfirmed links are re-scored on Run Matching (a stale 68% branded pair becomes 100% and auto-confirmed).
- Smart Links UI: 100% matches render in a collapsed group, expanded on demand.

Gates: cargo 180/180, vitest 346/346, tsc clean, eslint clean.

## [0.1.5] - 2026-11-03

### Fixed — live-run round 2 (branch fix/2026-11-03-round-2, 5 commits; owner report 2026-11-03 ~19:56 CET)

- Audio-only no longer errors: Piped's `audioStreams` are empty under PO-token gating (verified live), so format=audio fell through to a headerless googlevideo URL the webview cannot load. Audio now falls back to the best combined mp4 video stream, which plays in an `<audio>` element.
- Smart-link version switch respects the audio-only toggle (an explicit 'video' mode no longer overrides it).
- Podcast VIDEO enclosures are read: the enclosure mime type routes video/mp4 to `video_url` (verified live on "Was jetzt? – Die Woche", which publishes only video enclosures); such episodes play in the video element, and audio-only plays the mp4's audio track.
- Audio-only pales only the orange video beams in the logo — the white combined beam stays lit.
- Matcher: parentheses/brackets count as branding dividers ("X (Livestream)" vs "X" = 100%), and livestream/live tag words are branding; mutation-checked.

Gates: cargo 175/175, vitest 344/344, tsc clean, eslint clean.

## [0.1.4] - 2026-11-03

### Fixed — live-run fixes (branch fix/2026-11-03-live-run, 6 commits; owner run of bin/echoprism 2026-11-03 ~18:10 CET)

- Default instances are BACKFILLED on existing installs, not only seeded into an empty table — the 2026-11-03 run had only pipedapi.ducks.party (down from this network), so failover had nowhere to go. Existing rows are matched by url and never touched.
- The health loop no longer logs "Failover failed … No healthy instance available" as ERROR every 5 min: one warn per failure episode (recovery resets), repeats at debug; the failover decision now uses the health measured in the same tick.
- Stream resolution logs its yt-dlp fallbacks (no candidates / all instances failed) instead of going silent.
- Matcher recognizes the branding-suffix PATTERN, not only exact channel names: "X" vs "X | The Vergecast" is 100% certain even when channel names differ ("The Verge") or are missing; multi-word segments with no channel affinity stay content (guard tests pin both sides).
- The app icon keeps the prism mark in audio-only mode — the headphones overlay there was a mistake (reverses 0.1.3); the audio-only indicator lives on the player stage, where the cover art is.
- Audio-only stage shows the FULL-SIZED thumbnail (w-full, aspect-video), not a small square.
- Mini-player volume bar is a vertical slider popping above the mute button, clear of the play bar.

Gates: cargo 168/168, vitest 343/343, tsc clean.

## [0.1.3] - 2026-11-02

### Changed — live-test batch 4 (branch fix/live-test-batch-4-2026-11-02)

- Queue never holds the same episode twice — re-queuing moves it (play-next/end); Play now inserts AT the cursor.
- Two equal-size card buttons: Play now + a queue button following the Settings queue-behavior choice.
- Audio-only app icon is the headphones mark; the player stage shows cover art (podcast image or YouTube thumbnail) in audio-only mode.
- Smart-link switch relabelled: "Podcast version" / "YouTube version" — never "audio version" (podcasts carry baked-in ads).
- Matcher: same title + any divider + show branding (suffix or prefix) = 100% confidence; linked channels floor near-titles at 0.95.
- Seek errors during a timeline skip no longer kill playback; media preload="metadata" (podcast CDNs verified Range-capable: HTTP 206 + accept-ranges on a live 161 MB enclosure).
- Loading splash screen with pulsing logo + version.
- Gates: vitest 337/337, cargo 162, e2e 33/33, lint 0, tsc clean.

## [0.1.2] - 2026-11-02

### Changed — parity-audit batch 3 (branch fix/parity-audit-2026-11-02, 7 commits)

Owner decisions 2026-11-02 implemented: ONE global play bar (MiniPlayer is the
whole transport; PlayerScreen keeps stage + title; real Picture-in-Picture via
requestPictureInPicture), ONE audio-only state with exactly two controls (bar +
Header) persisted across launches via audio_only_default, and a predictable
card-click model (default: queue as play-next; real Play now inserts after the
cursor; legacy 'auto' rows migrate to 'queue'; style choosable in Settings).
Plus: update_settings accepts partial patches (the real app can now save a
preference), smart-link badge with one-tap switch to the linked version at the
same position, dead ui/EpisodeCard.tsx removed, two pre-existing e2e failures
fixed, playlists (0.1.1 work), hidden-channel retention cap (2000, oldest
pruned), real eslint gate. Gates: vitest 321/321, cargo 160, e2e 33/33, lint 0,
tsc clean. Parity re-audit: 100% scored rows, 5/5 must-haves (replica/parity.md).

## [0.1.1] - 2026-10-31

### Changed — credit-moment mark 📐 (emoji branding rollout, Task 18)

- `bin/echoprism` usage banner now leads with `📐 echoprism`; README h1 is
  `# 📐 EchoPrism`. App UI out of scope. Usage-error lines (`echoprism: unknown
  command`) stay unbranded. Pinned by src/__tests__/branding.test.ts (RED→GREEN,
  mutation-checked). Version 0.1.0 → 0.1.1 (package.json,
  src-tauri/tauri.conf.json, src-tauri/Cargo.toml + this file — synced
  2026-10-31; the release workflow derives the dmg name from tauri.conf.json).

## [0.1.0] - first public release

### Added

- **One library, two streams.** YouTube videos and podcast episodes live
  side by side; a queue and a player serve both, with the stream type
  visible on every card.
- **Smart links.** Episodes of the same story on both streams are paired
  automatically and can be reviewed, so switching streams keeps your place.
- **Podcast directory and subscriptions.** Search Apple's iTunes directory,
  subscribe, and the background refresh (30 minutes) brings new episodes —
  with a manual "Refresh now".
- **OPML import/export** for podcast subscriptions: import registers feeds
  without fetching (the refresh brings their episodes); export produces
  OPML 2.0 or JSON.
- **Episode notifications.** A real bell: the count is episodes published
  since you last looked, across subscribed channels.
- **OPML import during first-run setup.** The onboarding "Import
  Subscriptions" step's import control is wired to the same command the
  Settings → Podcasts tab uses: paste your OPML, and the feeds are registered
  (episodes arrive on the background refresh).
- **Hover previews.** Storyboard previews on video cards (Piped
  `previewFrames`, with the local yt-dlp storyboard as the fallback).
- **Play history** recording every playback, with titles, artwork and a
  jump back to the player.
- **Per-title-family play modes** (channel + title pattern → video or
  audio), chapter and SponsorBlock display, downloads, per-channel
  notification and format preferences.
- **Light and dark themes**, both contrast-measured to the same
  accessibility bar; the theme follows the system by default.
- **Native macOS integration**: a Playback menu, Now Playing and media keys
  through the W3C Media Session API, and window geometry restore.
- **Crash reports, opt-in and local-first**: panics and page errors are
  captured locally with personal paths stripped; filing one opens a
  prefilled GitHub issue in your browser — no automatic uploads, no tokens.

### Fixed

- Podcast episodes could not play: the stream resolver ignored the feed
  enclosure and sent the RSS guid to yt-dlp.
- On a real install, search results never persisted (the local user row was
  created only by test fixtures), so search always read back empty.
- Playback resolved with invalid yt-dlp selectors (`-f video`);
  now m4a for audio and the H.264 HLS master manifest for video.
- yt-dlp results stored no thumbnails, and stored ones used the heavy
  720-wide variant — a 50-card search pulled several MB; cards now use the
  360-wide crop (about 24 KB each).
- Search failures while storing results surfaced as a silent "no results";
  the error now surfaces.
- The instance health probe used an Invidious path for every instance type,
  marking the seeded Piped instance failed — every search silently fell
  back to yt-dlp. The probe now speaks each instance's own API, both silent
  fallback branches log, and a second live-verified default instance ships
  on fresh installs.

### Notes

- Builds are unsigned: Gatekeeper may block the first launch (right-click →
  Open, or `xattr -cr`). There is no auto-updater until a signing identity
  exists; `scripts/check-updates.sh` compares your build against releases.
- EchoPrism is an independent client, not affiliated with YouTube, Apple or
  any podcast publisher. See `docs/PRIVACY.md` and
  `THIRD-PARTY-NOTICES.md`.
