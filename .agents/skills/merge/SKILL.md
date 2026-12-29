---
name: merge
description: >-
  Merge Inkstone changes into main. Use only on an explicit user request to
  merge or land this project's changes (for example, Merge Change or
  /merge); not for review, preparation, checking, or installation alone.
disable-model-invocation: true
metadata:
  delta-action: land
---

# Merge Inkstone into `main`

Explicit request = a visible `/merge`, a Merge Change action, or a yes to
an offer to run this skill. Proceed: no "waiting for an explicit request"
reply, no routine "may I merge?" step. Stop only for a genuine blocker or
unresolved scope.

Scope: this repository only (`chen1plus/inkstone`), owner-accepted changes
only (`Documents/CONTRIBUTING.md:5-9`: no PRs from others; human-proposed/human-accepted).
No pull request: land by pushing directly to `origin/main`.

## 1. Preflight

Non-interactive throughout: no editor-opening commands, no interactive
rebase; prefix editor-risk `git` commands with `GIT_EDITOR=true`.

1. `git fetch origin`; `git status --porcelain`; `git branch --show-current`.
   Intended changes = committed diff vs `origin/main` plus intended
   uncommitted work. Unrelated dirty work that cannot be clearly separated:
   stop and report — never silently discard, stash, or commit it. Never
   commit generated assets (`Lexicon/Build/`, `Build/`, `.build/`);
   tracked generated lexicon assets in the diff: stop and report
   (`AGENTS.md` section 5).
2. `swift --version` must be 6.4+ (`Package.swift:1`). Otherwise stop
   and report.
3. Confirm the default branch is `main`:
   `gh repo view chen1plus/inkstone --json defaultBranchRef`. Do not assume
   branch protection either way — if it blocks a direct push, the push in
   section 5 fails; stop and report, never bypass it.
4. Scan the diff vs `AGENTS.md:104-110` (language, `.strings` for new
   user-visible strings, `swift test` coverage). Plain violation you cannot
   clearly fix: stop and report.

## 2. Commits

Commit intended work only, format `ModuleName // SubModuleName: Change.`
(`AGENTS.md:90-91`; e.g. `LibVanguard // FSM: Fix cursor guard.`). Language
(`AGENTS.md:67`): English or zh-Hant-TW only; zh-Hans only in `-CHS` stems,
zh-Hans-TW style (simplified characters, Taiwan vocabulary kept). No
per-file license banners in Swift sources (`AGENTS.md:76`).

If GitHub has a related issue, add a closing keyword to the commit message
body so GitHub closes it automatically on push to `main`, e.g. `Closes #19.`
(the existing `Closes #N.` convention). Look for the related issue in the
branch name, existing commit messages, and `gh issue list --state open`.
Include it only when an issue is actually related; do not invent issue
numbers. Preserve the keyword when rebasing or amending commits.

## 3. Rebase onto `main` and conflicts

1. `git fetch origin`; `git rebase origin/main` (non-interactive).
2. Clear intent: resolve directly, preserve both sides if possible, minimal
   and faithful to surrounding code; `git add <files>`;
   `GIT_EDITOR=true git rebase --continue`.
3. Ambiguous intent, dropped unrelated work, unclear combined semantics, or
   guessed product behavior: pause, report, do not push.
4. After any conflict resolution or SHA-changing rebase, section 4 must run
   on the rebased HEAD; a pre-rebase test pass does not count.

## 4. Local verification

Run `make test` on the rebased HEAD (`Makefile` `test` target:
`lexiconModern` dependency, then root `swift build` and LibVanguard
`swift test`). The root package has no test targets, so the root step is a
compile gate, not `swift test` (which fails `no tests found` everywhere).
The lexicon dependency
is required — bare `swift build`/`swift test` without assets fails by
design. Failure: stop, report, do not push. This is the only pre-push gate:
remote checks (section 6) run after the push and cannot gate it.

## 5. Push directly to `origin/main`

1. Record the HEAD SHA to land.
2. `git push origin HEAD:main` — fast-forward only, which keeps the linear
   history a rebase-merged PR would have produced. Never force-push `main`.
3. Push rejected as non-fast-forward (`main` moved): fetch, rebase
   (section 3), re-run section 4, push again.

## 6. Remote checks (pushed SHA, post-push)

All active workflows trigger on push to `main`
(`build_darwin_SPMTestsAndPackage.yml:4-7`, `test_ubuntu_LibVanguard.yml:4-7`
in `.github/workflows/`). Wait for the runs on the pushed SHA
(`gh run list --branch main`) until complete:

- macOS `test-macOS-SPMTestsAndPackage`: `make pkg` (`Makefile:198-200`;
  workflow `:47-50`), then `swift test` per package with tests (`:58-81`).
- Linux `test-linux-LibVanguard`: LibVanguard `swift test`, Swift 6.4.3
  (`:18-26`).

Checks failing/missing/unverifiable after the push: report plainly that the
commits landed but checks failed. Do not rewrite `main` (force-push) to undo
them; fix via a follow-up commit.

## 7. Verify and report

1. `git fetch origin`; confirm `origin/main` contains the pushed commits
   (`git log --oneline origin/main -5`, `git branch --contains <head-sha> -r`
   or equivalent).
2. Report plainly: landed = the pushed SHA is reachable from `origin/main`.
   Any incomplete step: state not landed and name the blocker — commits,
   a local pass, or checks-started ≠ landed.

Stop conditions: any blocker above, plus unavailable `gh`/`git` auth or
tooling. Never force-push `main` or silently discard work.
