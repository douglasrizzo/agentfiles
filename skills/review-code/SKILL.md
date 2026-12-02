---
name: review-code
description: >-
  Reviews code and documentation changes at a chosen depth (quick, standard, deep): the local
  branch or working tree, or a GitHub pull request. Runs tiered review subagents in parallel,
  verifies and triages their findings, then fixes them in the user's own code or reports
  them (posting via pr-post) for someone else's PR. Use when the user asks to review code,
  a branch, a diff, or a PR, and as the self-review step before calling a code change done
  or opening a PR.
---

# Review code

One process for every review: uncommitted work, a feature branch before its PR, or an open
pull request.

## Depths

Each depth includes the ones above it.

| Depth | Subagents | Checklists | What they read | When |
|---|---|---|---|---|
| `quick` | `review-quick` | conventions, python, types | The diff and the project's instruction files | Every code change, before it is called done or committed |
| `standard` | + `review-correctness`, `review-domain`, `review-docs` | + correctness; ml-safety, data-safety, bigquery-sql; docs | + enclosing functions, callers, tests; for docs, the code, tests and sources they describe | Before opening a PR; default when reviewing a PR |
| `deep` | + `review-design` | + the **review-architecture** skill | + the rest of the repository | When asked, or for large or risky diffs (new modules, data or serving paths) |

- Use the depth the user names; otherwise pick it from the **When** column.
- **Skip a depth already run in this session** on the same commit with no edits since, and
  say so in the summary. When going deeper after an earlier pass, spawn only the new
  depth's subagents.
- **Skip the review** when the diff touches neither source code nor documentation (config
  only). A diff that touches documentation alone runs `review-quick` and, from `standard`,
  `review-docs`, and none of the code reviewers.

## 1. Get the diff

- **Local:** the base is the branch the work will merge into (the repo's default branch, e.g.
  `dev`; ask if unclear). The diff is `git diff <base>...HEAD` plus `git diff HEAD` for
  uncommitted changes.
- **Pull request:** read `gh pr view <n> --json title,body,author,baseRefName,headRefName`,
  `gh pr diff <n>`, and `gh pr checks <n>`; note failing checks up front. For `standard` and
  `deep`, check the PR head out in a separate worktree so the subagents read the PR's code
  without touching the user's tree:
  `git fetch origin pull/<n>/head && git worktree add <scratch>/pr-<n> FETCH_HEAD`. Remove the
  worktree when done.
- **Intent:** for a PR, its title and description; flag a missing or vague description and
  changes unrelated to it. For local work, what the user asked for in this session.

## 2. Run the subagents

- Spawn the depth's subagents **in one message** so they run in parallel. Give each the diff
  command, the directory holding the code, the changed files, and the intent in two or three
  sentences.
- Spawn `review-domain` only when the diff touches its areas, and name the checklists that
  apply: `ml-safety` (models, training loops, Lightning modules, training configs),
  `data-safety` (datasets, dataloaders, transforms, image I/O), `bigquery-sql` (`.sql` files,
  or code that builds or runs BigQuery queries).
- Spawn `review-docs` only when the diff touches documentation: pages, the README, decision
  records, notebook prose, or docstrings and comments whose prose describes behaviour. Tell it
  where the project keeps its documentation rules and its sources (a bibliography, local copies
  of cited papers), its docs build command if it has one, and, for text moved between files,
  the base to compare the old text against.
- **Without subagents** (a harness that lacks them, or the Cursor CLI in a project where
  they were not installed), apply the depth's checklists
  yourself, one subagent's set at a time, collecting findings before moving on. They live in
  `review-checklists/<name>.md` beside the skills directory (`~/.agents/`, `~/.claude/`, or
  `~/.codex/`). On Codex, spawn the subagents explicitly; it does not delegate by
  description.

## 3. Triage

The subagents' findings are candidates; you hold the context to judge them. Each carries a
label, high, medium or low, from the scale in `review-checklists/severity.md`.

1. **Deduplicate** findings that point at the same line or mechanism.
2. **Verify** each one by re-reading the cited lines. Drop a finding only when the code shows
   it is wrong or handled elsewhere, and keep the reason. Correct a label the evidence does not
   support.
3. **Also found:** verify each medium a subagent listed there the same way (highs are always
   reported in full). If you need the reviewer's evidence and the harness can message a
   finished subagent, ask it before you change the code; otherwise spawn that reviewer for the
   one finding. Lows there need verifying only if you fix them.
4. **Decide** each one: **fix**, **skip** (with a one-line reason), or **ask** (the user's
   call: behavior changes, public API, module structure, call signatures). A high is fixed or
   asked, never skipped on your own judgment; a medium is fixed or skipped with its reason; a
   low is fixed when the fix is cheap, and listed otherwise.
5. **Order** by label, high first, and within a label: correctness and data safety,
   documentation that contradicts the code, the tests or its sources, training safety, SQL,
   design, then conventions and style. Issues outside the diff are noted as pre-existing, not
   fixed.

## 4a. Own code: fix

Local work, and the user's own PRs (author matches `gh api user -q .login`) with their branch
checked out.

- Before fixing, record the reviewed state: `git stash create` prints a commit holding the
  working tree, or nothing when the tree is clean (then use `HEAD`'s sha).
- Fix the accepted findings in small steps; get confirmation on the **ask** items first.
- Update tests for changed behavior. If the reviewed code has no tests, note it as a
  follow-up (use **test-write** if the user asks).
- Rerun the tests, linter, and type checker.
- **Review the fixes once.** Spawn `review-quick` on `git diff <reviewed state>` plus any
  files the fixes added. Triage its findings and fix the accepted ones without another review
  round. If it reports a new high, stop and put it to the user.

## 4b. Someone else's PR: report

Never edit the PR's branch. Group the findings as **Must fix** (correctness, security,
missing tests for new behavior, documentation that contradicts the code), **Should fix**
(design, DRY, conventions), and **Consider** (minor); each finding keeps its label inside its
group. Present them to the user; post only on request, through **pr-post** (pending review by
default).

## 5. Close

Report the depth run and the findings fixed, skipped (with reasons), and awaiting the user,
each with its label, plus follow-ups. End with `Reviewed at <depth> on <short sha>` so a
later pass in this session knows what already ran.
