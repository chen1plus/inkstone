---
name: github-release
description: >-
  Bump Inkstone's version and publish a GitHub Release. Drafts concise
  zh-Hant-TW release notes and waits for approval before bumping, tagging,
  pushing, or publishing. Use on "release", "發布新版本", "bump 版本號",
  "發版", or "GitHub Release".
disable-model-invocation: true
---

# Release Inkstone

Flow: version + notes draft → user approves → bump, tag, push,
`gh release create`. Approval is the only confirmation gate.

## 1. Preflight

`git fetch origin`, `git status --porcelain`, `git branch --show-current`.
Stop and report if: not on `main`, dirty tree (`git add -A` would pull it into
`[VersionUp]`), `origin/main` ahead, or `gh auth status`/GitHub unreachable.
Version SSOT: `Release-Version.plist`. No `make release`/`pkg-signed`/
`assemblePublish` or uploads unless asked.

## 2. Version

Patch bump by default (5.1.5 → 5.1.6), else the user-named version (`-suffix`
dropped). Build = `major*1000 + minor*100 + patch*10` (5.1.6 → 5160, 5.2.0 →
5200), computed by the script. Tag = `v` + version (e.g. `v6.0.0`); release
title = `Inkstone ` + version without `v` (e.g. `Inkstone 6.0.0`).

## 3. Draft release notes (before any repo change)

Commits since the last `[VersionUp]` commit:

```sh
git log --oneline --no-merges "$(git log --grep='\[VersionUp\]' -n1 --format=%H)..HEAD"
```

**zh-Hant-TW** (`AGENTS.md` section 5), concise: user-facing changes only,
one short bullet each; drop docs, skills, CI, formatting, the bump itself;
group by module (`ModuleName // ...`) when many; no filler, links or install
notes; base every line on the commit list, never invent changes.

Show version/tag and the exact draft in a fenced block; revise until the user
approves (可以 / 沒問題 / 發佈). Nothing is bumped, tagged, pushed or published
before approval; publish the approved text verbatim.

## 4. Bump and tag (after approval)

```sh
Scripts/inkstone-update.swift --path . --target-version <version>
```

`make gitrelease` = default patch bump. The script runs
`BuildVersionSpecifier.swift` (`Inkstone.xcodeproj/project.pbxproj`,
`Update-Info.plist`, `Release-Version.plist`,
`ValueAdd/WebConfigAssistant/version.txt`), commits `[VersionUp] <version> GM
Build <build>.`, tags it `v<version>`, then commits `[SUPPRESSOR]` reverting
`Update-Info.plist`. It never pushes; keep any `DictionaryData - <date>`
commit it makes.

Verify before pushing: new version in `Release-Version.plist` and
`project.pbxproj`, `git tag --list v<version>` lists the tag and it points to
the `[VersionUp]` commit; on failure stop, don't push. Sandbox `sandbox_apply`
failure in `swift package resolve`: rerun with
`SWIFT_EXTRA_FLAGS=--disable-sandbox`.

## 5. Publish

```sh
git push origin main
git push origin v<version>
gh release create v<version> --title "Inkstone <version>" --notes-file <notes-file>
```

Notes file outside the repo, approved text unchanged. No `--draft` or
`--prerelease` unless asked. Direct push to `main`, no PR (as `merge`).

## 6. Verify and report

`gh release view v<version> --json url,isDraft,tagName,name`; report URL, tag,
release title (`Inkstone <version>`), commit SHA. If a step failed, say plainly
what published and what did not. Never rewrite `main` or force-push a published
tag. Also stop for any preflight failure, missing `gh`/network auth, failed
version-stamp check, or an existing `v<version>` tag/release for the version.
