# Review conventions

Check the changed lines against the project's instruction files and the defaults below. Read
only the diff and those files; this checklist must stay cheap.

## Read first

Unless they are already in your context: `AGENTS.md`, `CLAUDE.md`, and `CLAUDE.local.md` at
the repository root and in the directories above each changed file, plus the user's global
standards (`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, or `~/.config/opencode/AGENTS.md`).

## Checks

1. **Written rules** — check each rule in those files that the changed lines can break. Flag a violation only when you can quote the rule and point at the line; no inferences from a document's spirit.

2. **Comments** — unless the project says otherwise, a comment states in one line what the code does. Flag multi-line explanations of why, history ("previously…", "now that…"), and references to the task, ticket, or conversation. Docstrings follow the same rule: describe the contract, not the implementation or its history.

3. **Speculative code** — handling for inputs or cases the codebase never produces (formats nobody sends, branches for impossible states), parameters and options nothing passes, and flags used with a single value.

4. **Scope** — changes unrelated to the stated intent, drive-by refactors, leftover debug output, commented-out code, and TODOs without an owner or ticket.

5. **Imports** — imports inside functions that could sit at module top. They are fine for optional dependencies, heavy imports off the hot path, and breaking import cycles; flag the rest.

6. **Misleading names** — names that misstate meaning or units (`retries` holding the number of attempts) or drift from the terms the neighboring code uses.

## Output format

```
## Convention Issues

### <file>:<line> — <high|medium|low> — <short title>
- **Rule**: <the quoted rule and its file, or the default above that the line breaks>
- **Fix**: <concrete change>
```

If no issues found: `## Convention Issues\n\nNo issues found.`
