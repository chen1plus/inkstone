---
name: sync-upstream
description: >-
  Sync new commits from origin/upstream (mirroring vChewing/vChewing-macOS)
  since the tracked commit into Inkstone: apply helpful, compatible changes
  (rename/fork-adapted), skip deliberate divergences, update the tracking file
  after verification. Use on "sync upstream"/"同步上游"/"跟上游更新", upstream
  update checks, or bringing upstream changes into the fork.
disable-model-invocation: true
---

# Sync upstream

Inkstone forks `vChewing/vChewing-macOS`. Track only this repo's `origin/upstream` branch (mirrors upstream `main`; user-maintained) — no extra remote, no direct fetch of upstream proper. Apply only helpful, fork-compatible changes; never resurrect deliberate fork changes. Read root `AGENTS.md` and `upstream-tracking.json` (beside this file) first.

## Tracking file `upstream-tracking.json`

- `upstream_repository` / `upstream_branch`: `origin` / `upstream` (ref `origin/upstream`).
- `synced_upstream_commit`: last fully triaged upstream commit. Advance only after all items are triaged and verification passes.
- `synced_upstream_subject` / `synced_upstream_date`: fallback ID if an upstream rewrite makes the SHA vanish.
- `fork_base_commit`: fork-side equivalent of the synced commit.
- `last_checked_upstream_commit` / `last_checked_date`: last fetched upstream tip and time.
- `pending_note`: known unapplied content; update when upstream moves.
- `sync_log`: one entry per completed sync; skipped commits require reasons (never re-triaged).

## Hard rules (fork divergence)

The 9 post-base fork commits define the divergence; never bypass them with a wholesale merge.

1. **Naming** (`782ff211`): `vChewing` → `Inkstone`, `唯音` → `墨硯`; `Packages/vChewing_X/` → `Inkstone_X/`, `Sources/vChewingIME_macOS/` → `InkstoneIME_macOS/`, `vChewingDebuggable` → `InkstoneDebuggable`, `vChewing.xcodeproj` → `Inkstone.xcodeproj`; `HangarRash_*`/`Jad_*` unchanged. Never rename: `vChewing-VanguardLexicon` dependency, `Licenses/` archive, DevLogs paths.
2. **Bundle IDs** (`fd53b7a2`): the IME is `com.ajarment.inputmethod.inkstone` (must keep the inner `.inputmethod.` component for macOS 26/27 TIS discovery); `com.ajarment.inkstone.installer` / `.debuggable` stay unchanged. Map upstream changes by hand.
3. **Licensing** (`35c75b66`, `43b2d5ea`): root `LICENSE.txt` governs; strip per-file MulanPSL banners from applied files. `LibVanguard`/`VanguardSwiftExtension` own licenses unchanged.
4. **Deleted stays deleted** (`0cdfc289`, `d6607067`, `abd08d8c`): `.gitee/`, `FUNDING.yml`, CHS README, README memorial header, `Package@swift-5.10.swift`, `BundleAppsLegacy`, `LegacyZone/`, `build510` makefiles. New upstream packages: only `Package.swift` (no versioned `Package@swift-*.swift` blocker manifests).
5. **Legacy guards** (`d6607067`): modern side only — `#if compiler(>=6.2)` unwrapped, no macOS 10.x/11 `#available`, no `isLegacyDistro`. Exception: `SwiftFoundationImpl` `FileHandle` guard stays.
6. **Agent docs** (`b33849eb`, `7ec5e2fa`): `AGENTS.md` only; fork deleted `CLAUDE.md` and `.github/copilot-instructions.md` — fold substantive upstream rule changes into `AGENTS.md`, skip originals.
7. **Commits**: keep the upstream subject (`Module // Sub: Change.`); body trailer `Upstream-Sync: cherry-picked|adapted from <full upstream SHA>.`

## Procedure

1. **Fetch**: `git fetch origin upstream`. Branch missing → stop and report; do not fetch `vChewing` proper.
2. **Range** (from the tracking file):
   - Synced commit still an ancestor: `git log --reverse <synced>..origin/upstream`, in order.
   - History rewritten (not an ancestor): never cherry-pick the whole range. `git cherry -v <fork_base> origin/upstream <merge-base>` (`-` = already equivalent, `+` = upstream-only) plus the rename-mapped tree diff (`git diff <fork_base> origin/upstream`) identifies genuinely new work. Report the rewrite, equivalence mapping, and new content to the user first; cherry-pick only `+` commits with no fork equivalent, apply the rest hunk-wise.
   Update `last_checked_*` / `pending_note` (checked ≠ synced).
3. **Triage** each commit (or hunk, if rewritten):

   | Class | Criteria | Action |
   |---|---|---|
   | Apply | Bugfix/behavior/tests/tooling; touches no divergence | Cherry-pick or apply hunk; keep subject; add trailer |
   | Adapt, then apply | Helpful but touches naming, bundle IDs, banners, guards, deleted files | Rewrite per hard rules, then apply; trailer says `adapted` |
   | Skip | Upstream branding, `.gitee`/`FUNDING`/CHS README, 5.10 legacy, banners, no fork counterpart | Don't apply; log commit + reason in `sync_log`; progress still advances |
   | Ask first | Architecture/API/protocol change, unclear conflict with fork commits, would revert a divergence commit | Stop on that item; present options + recommendation |

   Default: apply helpful changes. Unsure → ask first; never silently skip substantive behavior.
4. **Apply** on branch `sync/upstream-<YYYYMMDD>` (from `main`); no direct `main` edits, push, or merge — report for the user to land. Per-commit cherry-pick; resolve conflicts per hard rules; unresolvable → stop and report; never `-X theirs/ours` bulk. Rewritten: tree-diff hunks, one Inkstone commit per upstream commit (keep subjects; bundle only if inseparable, listing SHAs). New packages: `Inkstone_*` name/path first; fork-own deps → local paths, external deps (e.g. `vChewing-VanguardLexicon`) stay remote URLs.
5. **Verify**: audit `git diff main --stat`; `git grep -n "vChewing_" -- Packages Sources` shows no new hits (rule 1 exceptions); no new 5.10 manifests/`.gitee`/banners. Run tests per `AGENTS.md` §2/§6 (e.g. LibVanguard `swift test`; new package's own `swift test`) and state any not run. Failure → stop; don't update tracking.
6. **Close**: only when fully triaged and verified, update tracking in one go — advance `synced_*` (full SHA/subject/date); `fork_base_commit` = branch correspondence point + `sync_log` note "fix after landing" (or the landed equivalent once landed); `last_checked_*`/`pending_note`; append `sync_log` (applied/adapted/skipped + reasons). Report: branch, per-commit table, tests run, old → new `synced_upstream_commit`. No push/merge without explicit request.
