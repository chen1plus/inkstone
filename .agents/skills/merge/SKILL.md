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
only (`CONTRIBUTING.md:5-9`: no PRs from others; human-proposed/human-accepted).

## 1. Preflight

Non-interactive throughout: no editor-opening commands, no interactive
rebase; prefix editor-risk `git` commands with `GIT_EDITOR=true`.

1. `git fetch origin`; `git status --porcelain`; `git branch --show-current`.
   Intended changes = committed diff vs `origin/main` plus intended
   uncommitted work. Unrelated dirty work that cannot be clearly separated:
   stop and report — never silently discard, stash, or commit it. Never
   commit generated assets (`LexiconZone/Build/`, `Build/`, `.build/`);
   tracked generated lexicon assets in the diff: stop and report
   (`AGENTS.md` section 5).
2. `swift --version` must be 6.4+ (`Package.swift:1`; 6.2/6.3 deliberately
   blocked). Otherwise stop and report.
3. Verify destination settings now (do not assume):
   `gh repo view chen1plus/inkstone --json defaultBranchRef,rebaseMergeAllowed,squashMergeAllowed,mergeCommitAllowed,deleteBranchOnMerge`.
   Expected: `main`, rebase allowed, squash/merge commits disabled. Rebase
   no longer allowed: stop and report; do not invent another strategy. Do
   not assume branch protection/required checks (none configured when
   written); section 5 stays mandatory.
4. Scan the diff vs `AGENTS.md:104-110` (language, `.strings` for new
   user-visible strings, `swift test` coverage). Plain violation you cannot
   clearly fix: stop and report.

## 2. Commits

Commit intended work only, format `ModuleName // SubModuleName: Change.`
(`AGENTS.md:90-91`; e.g. `LibVanguard // FSM: Fix cursor guard.`). Language
(`AGENTS.md:67`): English or zh-Hant-TW only; zh-Hans only in `-CHS` stems,
zh-Hans-TW style (simplified characters, Taiwan vocabulary kept). No
per-file license banners in Swift sources (`AGENTS.md:76`).

## 3. Local verification

Run `make test` (`Makefile:395-397`: `lexiconModern` dependency, then root
and LibVanguard `swift test`). The lexicon dependency is required — bare
`swift build`/`swift test` without assets fails by design. Failure: stop,
report, do not merge. A pass is proportional verification only; it never
substitutes for section 5.

## 4. Publish and open a pull request

1. Push the branch, never directly to `main`: first
   `git push -u origin <branch>`; after rebasing the PR branch only,
   `git push --force-with-lease origin <branch>`. Never force-push `main`.
2. Reuse an existing PR for the branch, else create non-interactively:
   `gh pr create --base main --head <branch> --title "<title>" --body "<body>"`.
   Title = primary commit subject (section 2 format). Body = factual diff
   summary + local verification actually run; unavoidable external patch:
   state rationale (`AGENTS.md:99`).
3. Record the pushed PR head SHA.

## 5. Required remote checks (exact head SHA)

All three workflows trigger on `pull_request` to `main`
(`build_darwin_SPMTestsAndPackage.yml:4-7`, `test_ubuntu_LibVanguard.yml:4-7`,
`test_winnt_LibVanguard.yml:4-7` in `.github/workflows/`). Wait via
`gh pr checks <pr>` until none pending; every required check must pass on
the section 4 SHA:

- macOS `test-macOS-SPMTestsAndPackage`: `make archive` (`Makefile:253-255`;
  workflow `:47-50`), then `swift test` per package with tests (`:58-81`).
- Linux `test-linux-LibVanguard`: LibVanguard `swift test`, Swift 6.4.3
  (`:18-26`).
- Windows `test-winnt-LibVanguard`: release build-tests then test on
  LibVanguard, `--jobs 1` (`:39,47`).

Pending/failing/missing/unverifiable = blocker, not success; started ≠
passed. Any SHA change (even a clean rebase) restarts this section.

## 6. Rebase and conflicts

1. `git fetch origin`; `git rebase origin/main` (non-interactive).
2. Clear intent: resolve directly, preserve both sides if possible, minimal
   and faithful to surrounding code; `git add <files>`;
   `GIT_EDITOR=true git rebase --continue`.
3. Ambiguous intent, dropped unrelated work, unclear combined semantics, or
   guessed product behavior: pause, report, do not merge.
4. After conflict resolution or any SHA-changing rebase: re-run `make test`
   (failure: stop; pre-conflict pass does not count), `--force-with-lease`
   push (PR branch only), repeat section 5 in full on the new SHA.

## 7. Merge (rebase only)

Only when sections 3, 5, 6 pass for the current head SHA:
`gh pr merge <pr> --rebase` (section 1 settings; linear history). No
squash/merge-commit; no bypassing checks by pushing to `main`.

## 8. Verify and report

1. `gh pr view <pr> --json state,mergedAt` shows merged.
2. `git fetch origin`; confirm `origin/main` contains the rebased commits
   (`git log --oneline origin/main -5`, `git branch --contains <head-sha> -r`
   or equivalent).
3. Only then delete the remote PR branch (`git push origin --delete
   <branch>`); merges do not auto-delete it.
4. Report plainly. Incomplete step: state not merged, name the blocker —
   commits/push/PR/checks-started ≠ merged.

Stop conditions: any blocker above, plus unavailable `gh`/`git` auth or
tooling. Never bypass a failing check, force-push `main`, or silently
discard work.
