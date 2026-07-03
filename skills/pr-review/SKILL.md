---
name: pr-review
description: >-
  Reviews an open pull request: fetches the diff and description via the GitHub CLI,
  evaluates correctness, test coverage, style, DRY, and design patterns, and presents
  structured findings. Optionally posts comments or a review via gh. Use when the user
  asks to review a PR or wants feedback on a pull request.
---

# Review PR

## 1. Fetch PR

- Accept a PR number or URL from the user.
- Run `gh pr view <number> --json title,body,baseRefName,headRefName,author,state` to read the description and metadata.
- Run `gh pr diff <number>` to get the full diff.
- Run `gh pr checks <number>` to see CI status; note any failing checks upfront.

## 2. Understand intent

- Read the PR title and description to understand what the author intended.
- If the description is absent or vague, flag this — a PR without context is a review risk in itself.
- Check that the diff matches the stated intent: flag scope creep or unrelated changes.

## 3. Evaluate

Work through each lens and collect findings with file and line references:

### Correctness
- Logic errors, wrong assumptions about input ranges or types, off-by-one errors.
- Missing error handling at system boundaries (user input, external APIs, file I/O).
- Mutation of shared state, unintended side effects.

### Tests
- Are new behaviors covered by tests?
- Are changed behaviors (including call signatures) reflected in updated tests?
- Are tests fast and deterministic? Consult **test-write** for ML-specific notes (seeds, shape assertions, single-batch overfit, no full training loop tests).

### Design and patterns
- Consult **review-architecture** (including its Patterns reference): apply the module-placement, DRY, YAGNI, and reactive smell checks to code introduced by this PR.
- Flag DRY violations the PR introduces (not pre-existing ones, unless they directly interact with the new code).
- Flag non-canonical Python idioms and type/docstring issues (consult **review-python** and **review-types**).

### Engineering standards
- Apply **python-engineering-standards**: module organization, naming, single responsibility, thin entrypoints.
- Note but do not block on pre-existing violations outside the diff.

### Security
- Injection risks at new input boundaries.
- Credentials, tokens, or secrets in code or logs.
- Unsafe deserialization.

## 4. Summarize findings

Organize findings into three tiers:

- **Must fix** — correctness errors, security issues, missing tests for new behavior.
- **Should fix** — design problems, DRY violations, non-canonical idioms.
- **Consider** — minor style, naming suggestions, optional improvements.

Present the summary to the user before posting anything.

## 5. Post review (if requested)

Present the summary to the user before posting. Ask specifically:

- **Submitted** (public, notifies the author) or **pending** (draft — the
  human finishes and submits on the GitHub website)?  Default to pending
  unless the user explicitly asks for submitted.
- If submitted: approve, request changes, or comment-only?
- If inline line-level comments are needed?

Delegate the actual posting to the **pr-post** skill, which covers:

- The `gh pr review` commands for submitted summary-only reviews.
- The `gh api` payload for pending reviews with inline comments (including
  the `line`/`side` field shape, multi-line ranges, `commit_id`, and
  common 422 pitfalls).

Always confirm the intended action before posting.
