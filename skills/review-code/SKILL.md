---
name: review-code
description: >-
  Reviews existing Python code for quality and correctness: checks canonical idiom
  usage, DRY violations, module organization, naming, and design pattern opportunities.
  Makes improvements and updates affected tests. Use when the user asks to review,
  improve, clean up, simplify, or restructure code without adding new behavior.
---

# Review code

## 1. Align

- Read **project** `.cursor/rules/project-context.mdc`, `AGENTS.md`, and/or `CLAUDE.md` if present.
- Global design and tooling expectations are in the engineering standards (`AGENTS.md` / `CLAUDE.md`).

## 2. Read and understand

- Read the full target code (file, class, or function as specified).
- Map callers and callees, shared state, and side effects (I/O, globals, mutation).
- Note tests that lock the current behavior before touching anything.

## 3. Evaluate

Run **six review lenses**, each backed by a skill that carries the full checklist. Select
which lenses apply (see the SQL rule below), then run them **however your harness allows**:

- **If your harness supports subagents** (OpenCode `task(subagent_type=…)`, Claude Code's
  Task/Agent tool, Codex subagents), spawn one per applicable lens **in parallel** so they
  run concurrently. Give each the full diff (or changed-file list) and a one-line project
  context. Subagent names match the skill names below (`review-types`, `review-architecture`,
  …) — the `review-*` subagents are installed on OpenCode, Claude, and Codex. On Codex,
  spawn them explicitly (it does not auto-delegate by description like Claude does).
- **Otherwise**, work through each applicable skill's checklist yourself, **one lens at a
  time**, reading `~/.agents/skills/<name>/SKILL.md` (or `~/.claude/skills/<name>/SKILL.md`)
  and applying it to the diff. Collect findings before moving to the next lens.

Either way, the checklist lives in the skill — this orchestrator only selects lenses,
routes the diff, and merges results.

**Only include `review-bigquery-sql` when the diff touches `.sql` files or Python files with BigQuery patterns** (`client.query`, `QueryJobConfig`, `query_parameters`, large f-string SQL blocks). Skip it for pure application-code reviews.

### Review lenses

| Skill | Scope | Example checks |
|---|---|---|
| `review-types` | Type annotations, `Optional`, `TYPE_CHECKING`, `Any` | `Callable[...] \| None` when runtime rejects `None` |
| `review-architecture` | Module placement, DRY, thin entrypoints, patterns, YAGNI, dead/duplicate code | Business logic in `cli/`, `forward()` vs `training_step()` separation |
| `review-python` | Idiomatic Python, naming, docstrings | f-strings, `pathlib`, entry-point guards, `@dataclass`/`Enum` |
| `review-ml-safety` | Training pipeline: forward contract, optimizer, Lightning hooks, reproducibility, config, logging, SQL | `squeeze()` axis safety, `model.eval()`, `save_hyperparameters()`, `bf16-mixed` |
| `review-data-safety` | Data pipeline: DataLoader, multiprocessing, file validation, transforms, normalization, timm config | `pin_memory`, worker seeds, transform order, augmentation leakage, gRPC lazy-init |
| `review-bigquery-sql` | BigQuery SQL in `.sql` files and Python: safety, performance, cost, correctness | String interpolation, `SELECT *`, partition filters, `LIMIT`/`ORDER BY`, `UNION ALL`, parameterization |

### After all lenses return

- **Deduplicate** — the same issue may be caught by multiple lenses (e.g., `if not x` flagged by both `review-types` and `review-data-safety`; SQL injection flagged by both `review-ml-safety` and `review-bigquery-sql`). Merge into one finding under the most relevant category.
- **Prioritize** — order by severity: data safety > training safety > bigquery SQL > architecture > types > style.
- **Present** — grouped by category, each finding with file:line, issue description, and suggested fix.
- **Pre-existing issues** — note them as "pre-existing, not in scope" and skip them unless the user asks to fix them.

The original evaluation lenses (canonical idioms, DRY, module organization, design patterns, naming) are covered by these skills — do not re-evaluate manually what they already checked.

## 4. Plan and confirm

- Present findings as a prioritized list: what you will change and what you will leave alone and why.
- For changes that affect public API, module structure, or call signatures, **wait for user confirmation** before proceeding.

## 5. Implement

- Apply changes in small, reviewable steps.
- Update imports and re-exports after any moves.
- Run the **formatter** on all touched files.

## 6. Update tests

- For any behavior or call signature that changed, update existing tests to match.
- If tests are absent for the reviewed code, note this as a follow-up rather than adding tests silently — use **test-write** if the user asks.

## 7. Validate

- Run **linter/type checker**; fix new issues introduced by your changes. Fall back to user-level configs (`~/.config/ruff/ruff.toml`, `~/.config/ty/ty.toml`) if no project config exists. Also run `uv run pylint <package>`; the global baseline is `~/.config/pylintrc` and project-level `[tool.pylint.*]` in `pyproject.toml` overrides it.
- Run **tests**; all pre-existing tests must still pass.

## 8. Close

- Summarize what changed, what was left alone and why, and any recommended follow-ups.
