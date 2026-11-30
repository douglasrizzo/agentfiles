---
name: git-commit
description: >-
  Commits the working tree's changes for the task at hand, with pre-commit run on them (if
  available) and a conventional commit message: one commit for the work, or a checkpoint commit at
  a state that passes the gates. Splits the changes into several commits only when the user asks.
  Use when the user asks to commit changes or to stage and commit.
---

# Git: commits that pass pre-commit

## Goal

Commit the work so that every commit passes the project's gates. One commit per unit of work (a
pull request, a task, or a checkpoint to resume from) is enough. Do not split a change into one
commit per logical part, and do not regroup, reorder, amend or rebase earlier commits to tidy the
history: pull requests are usually squash-merged, and reviewers read the pull request, not its
commits. Never skip pre-commit hooks.

Split the changes into several commits only when the user asks for it (see "When the user asks for
separate commits").

## Workflow

### 1. Survey the working tree

Run `git status` and `git diff` (staged and unstaged) to see what changed, and decide which
changes belong to the task being committed. Leave the rest unstaged, such as the user's own edits
or another task's files, and mention them.

### 2. Check for pre-commit

```bash
# pre-commit is available if any of these exist:
test -f .pre-commit-config.yaml && (command -v pre-commit || uv run pre-commit --version)
# the hook is installed, so `git commit` runs it, if this file exists:
test -f "$(git rev-parse --git-path hooks)/pre-commit"
```

If pre-commit is **not available**, skip step 3 and proceed to staging.

### 3. Run pre-commit on the files to commit

If the hook is **installed**, `git commit` runs it on the staged files: skip this step and read
the hook output of step 5 instead, so the hooks run once. Otherwise run them yourself, with
`uv run pre-commit` if `pre-commit` is not on PATH directly:

```bash
uv run pre-commit run --files <file1> <file2> ...
```

- If pre-commit modifies files (exit code 1 + "files were modified by this hook"), run it **a
  second time** on the same files to confirm they are now clean before proceeding. A second
  failure is a real error: stop and report it.
- If pre-commit fails for a reason other than auto-fixable formatting, diagnose and fix the issue
  before committing.

### 4. Stage

Prefer explicit paths, so that nothing unrelated is swept in. `git add -A` is fine when every
change in the working tree belongs to the task:

```bash
git add src/foo/bar.py src/foo/baz.py tests/test_bar.py
```

### 5. Commit

Write a conventional commit message (imperative subject, ≤ 72 chars, body if needed):

```
<type>(<scope>): <short description>

<optional body explaining the why, not the what>
```

Types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `ci`, `perf`, `style`. Scope is
optional; use it when the change is clearly scoped to one module or area. A commit that covers a
whole task takes the task's type and describes the task; a checkpoint commit says what state the
work reached.

Always pass the message via heredoc to preserve formatting:

```bash
git commit -m "$(cat <<'EOF'
feat(auth): add token refresh on 401

Automatically retries requests after refreshing the access token,
eliminating the need for callers to handle 401 responses manually.
EOF
)"
```

If the installed hook modifies files, the commit does not happen: stage the fixed files and commit
again. If a hook fails, fix the cause and commit again.

### 6. Verify

Confirm with `git status` that only the intended files were included, then show
`git log --oneline -3` to the user.

## When the user asks for separate commits

Group the changes by logical change, for example a feature with its tests, a documentation update,
a dependency or configuration change, an independent bug fix, and commit each group in turn with
steps 3 to 6. pre-commit checks the staged state alone, so each group must pass the gates without
the groups after it. If the user has described the groupings, follow them.

## Rules

- **No AI attribution**: never add `Co-Authored-By: Claude` or any other AI trailer to commit
  messages. Authorship belongs to the human committing the work.
- **Never use `--no-verify`**: if a hook blocks a commit, fix the root cause.
- **Never rewrite history** to tidy it: no amending, rebasing, reordering or squashing of earlier
  commits unless the user explicitly asks.
- **Never force-push**.
- **Do not push** unless the user explicitly asks.
- **Untracked files**: stage them only if they belong to the task being committed. Ask about
  untracked files that do not.
- **Empty commit**: if there is nothing to commit after filtering, tell the user rather than
  creating an empty commit.

## Pre-commit exit code reference

| Exit code | Meaning |
|-----------|---------|
| 0 | All hooks passed, no files modified |
| 1 | Hooks ran; some files were modified (auto-fix) or a hook failed |

A hook that auto-fixes files will exit 1 on the first run; re-run on the same files to confirm
clean. A hook that cannot auto-fix (e.g. mypy, failing tests) also exits 1 but will not modify
files — these require manual intervention.
