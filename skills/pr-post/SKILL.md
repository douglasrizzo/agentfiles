---
name: pr-post
description: >-
  Posts a pull request review to GitHub: plain summary reviews (approve,
  request-changes, comment) via gh pr review, or pending reviews with
  inline line-level comments via gh api against the GitHub REST API.
  Use when the user asks to post, stage, or submit a PR review, or to
  add inline comments on a pull request. Defaults to pending (unsubmitted)
  so the human can review on the website before submitting.
---

# Post PR Review

## 0. Confirm before posting

Before issuing any command that writes to GitHub, tell the user exactly what
will happen and ask for confirmation:

- The PR number.
- Whether this is a **submitted** review (public, irreversible, notifies
  the author) or a **pending** review (draft, only visible on the PR page,
  the human finishes and submits on the website).
- If submitted: approve, request changes, or comment-only.
- If inline comments are included, list each file path and line.

Never post without explicit user confirmation.

### Writing the text

GitHub renders every newline in a review body or comment as a line break. Write each
paragraph and each list item on one line, however long, with a blank line between
paragraphs; never wrap text at a fixed line length. This applies to every body: `-b`,
`-F <file>`, `-f body=`, `comments[][body]=`, JSON payloads, and `gh pr comment`.

## 1. Choose the right mode

### Submitted review — no inline comments

Use `gh pr review`. It posts immediately and notifies the author.

```bash
gh pr review <number> --approve        -b "body"
gh pr review <number> --request-changes -b "body"
gh pr review <number> --comment         -b "body"
```

`-F <file>` reads the body from a file; `-` reads from stdin.

### Pending review — with or without inline comments

**The `gh pr review` CLI has no *draft* flag.** To create a review the
human can finish on the GitHub website, use the REST API via `gh api`:

```
POST /repos/{owner}/{repo}/pulls/{pull_number}/reviews
```

The trick: **omit the `event` field entirely.** That sets `state: PENDING`.
The review will appear on the PR's "Reviewers" panel with a "Finish your
review" button. The human opens the PR, reviews the staged comments,
optionally edits, and clicks Approve / Comment / Request changes.

```bash
gh api repos/{owner}/{repo}/pulls/<number>/reviews \
    -f body='Summary text (markdown)' \
    -F 'comments[][path]=src/app.py' \
    -F 'comments[][line]=42' \
    -F 'comments[][side]=RIGHT' \
    -F 'comments[][body]=Nit: this can be a one-liner' \
    -F 'comments[][path]=src/app.py' \
    -F 'comments[][line]=58' \
    -F 'comments[][side]=RIGHT' \
    -F 'comments[][body]=Same file, second comment'
```

If there are no inline comments, use only `-f body`. The review will be a
pending top-level review (the human clicks Approve / Comment / Request
changes on the website).

For complex payloads, write JSON to a temp file and use `--input`:

```bash
gh api repos/{owner}/{repo}/pulls/<number>/reviews --input payload.json
```

## 2. Inline comment fields

Every entry in the `comments` array needs:

| Field | Type | Description |
|---|---|---|
| `path` | string, required | File path **as it appears in the diff** (relative to repo root). |
| `body` | string, required | Comment text, markdown. |
| `line` | int, **use this** | Absolute line number in the file at the chosen `commit_id`. |
| `side` | `"LEFT"` \| `"RIGHT"` | Side of the diff. `RIGHT` for additions, `LEFT` for deletions. |
| `start_line` | int | Start of a multi-line range. |
| `start_side` | `"LEFT"` \| `"RIGHT"` | Side for the start of a multi-line range. |

**Prefer `line`+`side` over `position`.**
`position` is a 1-based count of lines from the first `@@` hunk header in
the unified diff — **not** the file line number. It breaks across hunks,
confuses agents, and produces 422 errors. The `line`+`side` pair is an
absolute file line number and works reliably.

Multi-line comments (equivalent to dragging in the GitHub UI):

```
-F 'comments[][path]=src/app.py'
-F 'comments[][body]=This whole block needs rework'
-F 'comments[][side]=RIGHT'
-F 'comments[][line]=58'
-F 'comments[][start_line]=42'
-F 'comments[][start_side]=RIGHT'
```

## 3. Pending review lifecycle

### Create (stage)

```bash
gh api repos/{owner}/{repo}/pulls/<number>/reviews \
    -f body='...' \
    ...  # optional inline comments as above
```

The response includes `state: "PENDING"` (no `submitted_at`), and an
`html_url`. Print the `html_url` to the user so they know where to go.

### Human submits

The user opens the `html_url`, sees the staged review, optionally edits,
and chooses an action (approve / comment / request changes) on the website.

### Submit on behalf of the user (only if explicitly asked)

If the user wants the agent to submit the staged review instead of doing
it on the website:

```bash
gh api repos/{owner}/{repo}/pulls/<number>/reviews/<review_id>/events \
    -f event=COMMENT \
    -f body='Optional final body'
```

Replace `COMMENT` with `APPROVE` or `REQUEST_CHANGES` as needed.

### Cancel a pending review

```bash
gh api -X DELETE repos/{owner}/{repo}/pulls/<number>/reviews/<review_id>
```

This removes the staged review entirely. Submitted reviews cannot be
deleted. Only use if the user decides not to proceed.

### Replace an existing pending review

To find and delete the user's own pending review before staging a
replacement:

```bash
ME=$(gh api user -q .login)
gh api repos/{owner}/{repo}/pulls/<number>/reviews \
    --jq ".[] | select(.state==\"PENDING\" and .user.login==\"$ME\") | .id"
gh api -X DELETE repos/{owner}/{repo}/pulls/<number>/reviews/<id>
```

Only delete a *pending* review — submitted reviews can't be deleted, and
only delete the current user's own pending review, not another
reviewer's, unless explicitly asked.

## 4. Finding the right line number

1. Run `gh pr diff <number>` to get the full unified diff.
2. Look at the `@@ -a,b +c,d @@` hunk headers. The `+c,d` part tells you
   the line number of the *first line after the `@@` header* in the **new**
   version of the file.
3. Count down from that `c` to the line you want to comment on. That is
   the **file line number in the new version** — use it as `line` with
   `side=RIGHT` for additions.

For deletions (lines in red), use `side=LEFT` and the equivalent line
number from the old version (`-a,b` side of the hunk header).

### `commit_id`

The line numbers are relative to a specific commit. By default, GitHub
uses the head of the PR branch. If the branch has been force-pushed since
the diff was fetched, the line anchors may be wrong. To be safe:

```bash
COMMIT=$(gh pr view <number> --json commits -q '.commits[-1].oid')
```

Then pass `-F commit_id="$COMMIT"` (or omit `commit_id` to use the
latest commit automatically). Force the fetch by re-running `gh pr diff`
immediately before building the payload.

### Large diffs may be truncated

For big PRs, `gh pr diff <number>` can silently truncate: large hunks get
replaced with a `[N more lines]` placeholder instead of the full diff.
Check for this before trusting hunk headers — if the diff output looks
suspiciously short for the number of files/insertions involved (compare
against `gh pr diff <number> --name-only` and `git diff <base>...<head>
--stat`), don't trust the hunk math.

**Shortcut for brand-new files:** confirm which files are pure additions
with `git diff <base>...<head> --numstat | awk '$2!=0'` — any changed file
that does *not* appear in that output has zero deletions, meaning every
line in it is new. For those files, the file's current line number on disk
*is* the diff's `line` value with `side=RIGHT`. No need to parse hunk
headers or worry about truncation at all — just read the file directly.

## 5. Common pitfalls

### `gh pr comment` is the wrong API

`gh pr comment <number> -b "..."` posts to the **issue comments** API —
it lands on the PR's Conversation tab, not in the Files Changed tab as an
inline thread. It has no diff anchor and no file path. For inline review
comments, always use the reviews API (`POST .../pulls/{n}/reviews`).

### Reviews API vs review comments API

- `POST .../pulls/{n}/reviews` — creates a review (with optional inline
  `comments` array). A review groups comments together with a state.
- `POST .../pulls/{n}/comments` — creates a single standalone review
  comment (not grouped). Used for one-off inline comments outside a review
  workflow. **Requires `commit_id`** and does not use the `event` field.

For the staged-review workflow, use `.../reviews`, not `.../comments`.

### 422 errors

Common causes:
- `commit_id` refers to a commit that is not part of the pull request,
  or was force-pushed away.
- `position` is out of range for the diff.
- `path` does not appear in the PR's changed files (check against
  `gh pr diff <number> --name-only`).
- Duplicate `comments` entries for the same file/line pair.
- Using `line` without `side`.

### Validate the payload before posting

For anything beyond a couple of comments, build the payload as JSON via a
small script rather than stacking `-F` flags by hand — comment bodies with
backticks, quotes, or ` ```suggestion ``` ` blocks are fragile to escape on
the command line. Before POSTing, programmatically check the `comments`
array for duplicate `(path, line)` pairs. Two separate findings can
legitimately land on the same anchor (e.g. an atomicity issue and a
"these helpers are only called once, inline them" issue on the same
function) — when that happens, merge them into one comment body with
separate tagged paragraphs rather than posting two comments on the same
line, since GitHub only shows one thread per exact anchor.

### Inline comments not appearing

PENDING reviews with inline comments appear in the **Files Changed** tab
as yellow "Pending" annotations. If you see the review summary on the PR
page but not the inline threads, check:
- The review was created with the `comments` array, not just a `body`.
- The `path` matches a file in the diff exactly (case-sensitive).
- The `line` falls within a changed region (a comment on an unchanged
  line needs `side=RIGHT` with a line that is part of the diff context).

## 6. gh api field-flag reference

`gh api` converts `-F` (typed) values to JSON automatically:

- a value starting with `@` → the contents of that file (`@-` reads stdin)
- `true`, `false`, `null` → JSON literals
- integers → JSON numbers
- everything else → JSON strings, with `{owner}`, `{repo}` and `{branch}` filled in

`-f` (raw) always sends the value as a JSON string, unchanged.

Use `-f` for top-level strings such as the review `body`. Inside the `comments[]`
array, pass every field with `-F`: `gh` applies all `-f` fields before all `-F`
fields, so mixing the two in an array attaches a comment's `line` to the wrong
comment. `-F` turns `line` and `start_line` into the numbers the API needs and
leaves `path`, `side` and ordinary text as strings. When a comment body starts
with `@`, is only a number, or contains `{owner}`, `{repo}` or `{branch}`, build
the payload as JSON and send it with `--input` instead.

Nested arrays use bracket syntax:
```
-F 'comments[][path]=src/app.py'
-F 'comments[][line]=42'
-F 'comments[][side]=RIGHT'
-F 'comments[][body]=comment text'
```

`{owner}` and `{repo}` in the endpoint are automatically replaced with
the current repository's values.

## 7. Writing comments that read standalone

Reviewers read each inline comment on its own diff line, not in the order
you wrote them, and without any internal tracking doc used to plan the
review. Severity/finder codes from that process (e.g. "H1", "M5", "L3")
belong in scratch notes only — never in the posted comment text, since the
reader has no way to decode them.

- **Self-contained:** each comment should make sense to someone who opens
  only that one file at that one line. If it references another location
  (e.g. duplicated code), spell out the file:line rather than assuming
  the reader has already seen a different comment.
- **Tag intent in plain language, not severity codes:** `Blocking:` for
  must-fix-before-merge, `Suggestion:` for worth doing but not blocking,
  `Nit:` for style/optional/informational. From a **review-code** report:
  **Must fix** is `Blocking:`, **Should fix** is `Suggestion:`, and
  **Consider** is `Nit:`. This keeps the *summary* comment as the place
  for overall prioritization, while each inline comment stays focused on
  its specific issue.
- **Use suggestion blocks** (` ```suggestion `) for unambiguous one-line
  mechanical fixes so the author can apply them with one click, instead
  of describing the fix in prose.
- When several distinct findings anchor to the same line (see the
  duplicate-`(path, line)` note in Common pitfalls above), merge them into
  one comment with separate tagged paragraphs rather than dropping one.
