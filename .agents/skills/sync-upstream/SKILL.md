---
name: sync-upstream
description: >-
  Sync a new release of vChewing/vChewing-macOS (fetched directly from the
  upstream repository) into Inkstone since the tracked commit: apply helpful,
  compatible changes (rename/fork-adapted), skip deliberate divergences, update
  the tracking file after verification. Use on "sync upstream"/"同步上游"/
  "跟上游更新", upstream update checks, or bringing upstream releases into the
  fork.
disable-model-invocation: true
---

# Sync upstream

Inkstone forks `vChewing/vChewing-macOS`. Upstream force-pushes `main` often, so sync only when a new upstream version is released: fetch release tags directly from `https://github.com/vChewing/vChewing-macOS.git`, never from this repo's `origin/upstream` mirror. Apply only helpful, fork-compatible changes; never resurrect deliberate fork changes. Read root `AGENTS.md` and `upstream-tracking.json` (beside this file) first.

## Tracking file `upstream-tracking.json`

Record only the upstream repository, the latest synced version, and the last triaged commit; git history keeps the rest.

- `upstream_repository`: upstream repository URL (`vChewing/vChewing-macOS`), the fetch source.
- `synced_upstream_version`: latest upstream release version synced (tag `X.Y.Z`).
- `synced_upstream_commit`: last upstream commit fully triaged; may be ahead of the version tag when post-release commits were already triaged. Advance only after all items are triaged and verification passes.

## Hard rules (fork divergence)

The 9 post-base fork commits define the divergence; never bypass them with a wholesale merge.

1. **Naming** (`782ff211`): `vChewing` → `Inkstone`, `唯音` → `墨硯`; `Packages/vChewing_X/` → `Inkstone_X/`, `Sources/vChewingIME_macOS/` → `InkstoneIME_macOS/`, `vChewingDebuggable` → `DebugTarget`; `HangarRash_*`/`Jad_*` unchanged (except `HangarRash_SwiftyCapsLockToggler`, merged into `Inkstone_ModifierKey`). Never rename: `vChewing-VanguardLexicon` dependency, `Licenses/` archive, DevLogs paths.
2. **Bundle IDs** (`fd53b7a2`): the IME is `com.ajarment.inputmethod.inkstone` (must keep the inner `.inputmethod.` component for macOS 26/27 TIS discovery); `com.ajarment.inkstone.installer` / `.debuggable` stay unchanged. Map upstream changes by hand.
3. **Licensing** (`35c75b66`, `43b2d5ea`): root `LICENSE.txt` governs; strip per-file MulanPSL banners from applied files. `LibVanguard`/`VanguardSwiftExtension` own licenses unchanged.
4. **Deleted stays deleted** (`0cdfc289`, `d6607067`, `abd08d8c`): `.gitee/`, `FUNDING.yml`, CHS README, README memorial header, `Package@swift-5.10.swift`, `BundleAppsLegacy`, `LegacyZone/`, `build510` makefiles, `HangarRash_SwiftyCapsLockToggler/` (merged into `Inkstone_ModifierKey`). The fork no longer ships an `.xcodeproj`; skip upstream Xcode-project changes and Xcode-only build phases/scripts (`DebugTarget` is the SwiftPM package `Packages/DebugTarget`). New upstream packages: only `Package.swift` (no versioned `Package@swift-*.swift` blocker manifests).
5. **Legacy guards** (`d6607067`): modern side only — `#if compiler(>=6.2)` unwrapped, no macOS 10.x/11 `#available`, no `isLegacyDistro`, no legacy `FileHandle` back-deployment shims.
6. **Agent docs** (`b33849eb`, `7ec5e2fa`): `AGENTS.md` only; fork deleted `CLAUDE.md` and `.github/copilot-instructions.md` — fold substantive upstream rule changes into `AGENTS.md`, skip originals.
7. **Commits**: keep the upstream subject (`Module // Sub: Change.`); body trailer `Upstream-Sync: cherry-picked|adapted from <full upstream SHA>.`

## Procedure

1. **Check for a new version**: list upstream release tags directly, without fetching or syncing `main`:

   ```
   UPSTREAM_URL=https://github.com/vChewing/vChewing-macOS.git
   git ls-remote --tags --refs "$UPSTREAM_URL" 'refs/tags/*' \
     | awk -F/ '{print $NF}' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1
   ```

   If the newest tag is not newer (version-sort) than `synced_upstream_version`, stop and report there is no new upstream release. Never sync unreleased `main` commits.
2. **Fetch the release**: `git fetch --tags "$UPSTREAM_URL"` (add a remote pointing at `$UPSTREAM_URL` if preferred; never use `origin/upstream`). Target the new version tag, not the tip of upstream `main`. Confirm `Release-Version.plist` at the tag has `CFBundleShortVersionString` = `<version>`; mismatch → stop and report. The target commit is `git rev-parse "<version>^{commit}"`.
3. **Range** (from the tracking file; `<version>` is the new tag):
   - Synced commit still an ancestor of `<version>`: `git log --reverse <synced_upstream_commit>..<version>`, in order.
   - History rewritten (not an ancestor): never cherry-pick the whole range. Compare since the previous release tag `<synced_upstream_version>`: `git cherry -v main <version> <synced_upstream_version>` (`-` = patch-equivalent already in the fork, `+` = not equivalent) plus the rename-mapped tree diff (`git diff <synced_upstream_version> <version>`) identifies genuinely new work; adapted commits already applied can be found with `git log main --grep="Upstream-Sync:.*from <upstream SHA>"`. Report the rewrite, equivalence mapping, and new content to the user first; cherry-pick only genuinely unapplied commits with no fork equivalent, apply the rest hunk-wise.
4. **Triage** each commit (or hunk, if rewritten):

   | Class | Criteria | Action |
   |---|---|---|
   | Apply | Bugfix/behavior/tests/tooling; touches no divergence | Cherry-pick or apply hunk; keep subject; add trailer |
   | Adapt, then apply | Helpful but touches naming, bundle IDs, banners, guards, deleted files | Rewrite per hard rules, then apply; trailer says `adapted` |
   | Skip | Upstream branding, `.gitee`/`FUNDING`/CHS README, 5.10 legacy, banners, no fork counterpart | Don't apply; note commit + reason in the final report; progress still advances |
   | Ask first | Architecture/API/protocol change, unclear conflict with fork commits, would revert a divergence commit | Stop on that item; present options + recommendation |

   Default: apply helpful changes. Unsure → ask first; never silently skip substantive behavior.
5. **Apply** on branch `sync/upstream-<YYYYMMDD>` (from `main`); no direct `main` edits, push, or merge — report for the user to land. Per-commit cherry-pick; resolve conflicts per hard rules; unresolvable → stop and report; never `-X theirs/ours` bulk. Rewritten: tree-diff hunks, one Inkstone commit per upstream commit (keep subjects; bundle only if inseparable, listing SHAs). New packages: `Inkstone_*` name/path first; fork-own deps → local paths, external deps (e.g. `vChewing-VanguardLexicon`) stay remote URLs.
6. **Verify**: audit `git diff main --stat`; `git grep -n "vChewing_" -- Packages Sources` shows no new hits (rule 1 exceptions); no new 5.10 manifests/`.gitee`/banners. Run tests per `AGENTS.md` §2/§6 (e.g. LibVanguard `swift test`; new package's own `swift test`) and state any not run. Failure → stop; don't update tracking.
7. **Close**: only when fully triaged and verified, update tracking in one go — set `synced_upstream_version` to the new version tag and `synced_upstream_commit` to the last fully triaged upstream commit (normally the tag's full SHA, `git rev-parse "<version>^{commit}"`). Report: branch, per-commit table, tests run, old → new `synced_upstream_version` and `synced_upstream_commit`. No push/merge without explicit request.
