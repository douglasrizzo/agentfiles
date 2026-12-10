# Engineering standards (global)

Use these when project-specific rules are silent. If the project's own instructions (`CLAUDE.md`, `AGENTS.md`, or `.cursor/rules/project-context.mdc`) conflict, **prefer the project** for commands and layout; keep the design principles below unless the project explicitly overrides them.

## Tooling and quality gate

- **Formatter/Linter:** Use the project's configured formatter and linter. Fix violations your changes introduce; leave pre-existing violations alone.
- **Type checkers:** If configured, fix only issues your changes introduced.
- **Tests:** When a change alters behavior, add or update tests, placed and named like the project's existing tests.
  - **Name the bug:** a test's docstring says what wrong behavior would make it fail. If you can't name one, don't write the test.
  - **Watch it fail:** run a regression test against the unfixed code; for new code, break the line the test covers. Confirm it fails.
  - **Independent expected values:** a hand-worked case, a closed form, a published value or a brute-force reference, never the code under test.
  - **Specific assertions:** `is not None`, `isinstance`, "is finite" and "in range" are never the only assertion.
  - **Not worth a test:** constructors that only store arguments, plain getters, enum members, Python's own machinery such as `abc`.
  - **Mock only at boundaries:** network, files, clocks, random draws. Don't replace private attributes or patch the code's own collaborators.
  - **One home per behavior:** look for an existing test, property tests included, before adding one.
  - **Copy structure, not weak spots:** when you touch a test file, fix or delete tests near your change that break these rules, and list them.
- **Self-review:** Once tests and linters pass on a code change, run the **review-code** skill at `quick` depth, spawning the review subagents it names, before calling the change done or committing it. Run it at `standard` depth before opening a PR. Skip it when neither source code nor documentation changed.

## Tool efficiency

- **File moves and copies without edits:** Use shell commands (`mv`, `cp`, `ln -sfn`) instead of reading content then writing it. Only use `read` + `write` when the file needs content changes.
- **Move then edit:** When a file needs to be moved AND edited, move it first with `mv`/`cp`, then apply targeted edits. Avoid reading the whole file just to rewrite it at a new location.

## Design and code organization

### Architecture

- **Modules over monoliths:** Group related functionality into modules.
- **Thin entrypoints:** CLIs and scripts parse args/config and delegate to library code; avoid business logic in entrypoints.
- **Code reuse:** If the same behavior appears in more than one place, consolidate to one implementation and call it from each site.
- **Single responsibility:** When a function, class, or module grows too large or mixes concerns, split it. When adding types or functions, place them in the module that matches their name and docs; create a new module if nothing fits.
- **YAGNI:** Do not add parameters, base classes, registries, or abstraction layers for hypothetical future needs. Write for what the code does today.

### Functions, classes, and patterns

- **Start with plain functions** as the default unit of organization. When logic branches on types/names repeatedly or one signature cannot express multiple behaviors, consider patterns (Strategy, Registry, etc.)—reactively, not preemptively.
- **Prefer composition over inheritance** unless a subclass clearly specializes behavior from a base.
- **Liskov substitution:** Subtypes must be substitutable for their base. Prefer `Generic[T]` over `object`/`Any` for payloads when it clarifies contracts.
- **Narrow interfaces:** Keep `Protocol` definitions focused on one capability. A type depending on a large Protocol is harder to substitute and test than one depending on a small, focused one. Split a Protocol if callers only ever use part of it.
- **Private helpers in moderation:** Extract a helper when a function is too long and splits naturally, or when logic is reused. Closures inside a function are fine when the helper needs local context and is not reused elsewhere. Avoid monolithic "do everything" functions.

### Naming

- **Concise over verbose:** Names work together with parameters and docstrings; avoid repeating the module or type in every identifier.

### Design patterns (on demand)

- For a **catalog of patterns** (Strategy, registry, Facade, callbacks, adapters, when to use proactively vs after smells) and **ML-platform** guidance, consult the **Patterns reference** in the architecture review checklist (`review-checklists/architecture.md`, beside the skills directory in `~/.claude/`, `~/.agents/` or `~/.codex/`) when complexity warrants it — do not treat it as required for every change.

## Commit hygiene

- **Never add `Co-Authored-By: Claude` (or any AI attribution) to commit messages.** Authorship belongs to the human committing the work.
