---
name: review-architecture
description: >-
  Checklist for reviewing module organization, DRY, thin entrypoints, single
  responsibility, YAGNI, extraction discipline, design-pattern appropriateness, and
  training/serving parity — plus a catalog of Python/ML patterns (Strategy, registry,
  factory, callbacks, adapters) and when to apply them proactively vs after smells. Use when
  reviewing structure/patterns, when designing or refactoring a non-trivial feature, or when
  review-code or its review-design subagent delegates.
---

# Review architecture and design patterns

Read the project's `AGENTS.md` / `CLAUDE.md` for layout conventions, then examine the diff
or file list for structural issues. Return a structured list of findings. The
**Patterns reference** section below doubles as proactive design guidance when building or
refactoring a feature — consult it when complexity warrants, not for every change.

## Read first

Read `AGENTS.md` / `CLAUDE.md` from the project root for:
- Repository layout (where each concern lives)
- Key modules and files table
- Design and code organization conventions
- Common pitfalls from PR reviews

## Checks

1. **Module placement** — is each function/class in the module that matches its concern? Example: transform-building logic belongs in `transforms/`, not in `models/` or `cli/`. Flag misplaced symbols.

2. **Thin entrypoints** — do CLI entry points (e.g. `cli/*.py`, `__main__.py`) contain business logic, or do they only parse config and delegate? Flag business logic in entrypoints.

3. **DRY** — is the same logic implemented in more than one place? Scan across the diff and existing code for duplicated patterns. Pay special attention to entry points and library modules that build the same objects, such as a training CLI and the training library both building transforms.

4. **Single responsibility** — are functions/classes doing more than one thing? Flag a function that both builds transforms AND configures a dataloader, or a class that mixes model logic and data loading.

5. **Pattern appropriateness** — plain functions over classes unless complexity warrants it. Composition over inheritance. Flag premature abstractions, unnecessary base classes, or patterns applied before the complexity justifies them. See the **Patterns reference** below for the smell → pattern mapping.

6. **YAGNI** — are there parameters, base classes, or abstraction layers for hypothetical future needs? Flag unused parameters, dead code paths, or abstractions with only one implementation.

7. **Lightning callbacks for cross-cutting concerns** — checkpointing, early stopping, LR monitoring, and progress reporting belong in callbacks (via `Trainer(callbacks=[...])`), not intertwined in the LightningModule. Flag training logic embedded in the model that could be a callback.

8. **`forward()` vs `training_step()` separation** — `forward()` is for inference/prediction and should only contain the model's forward pass. Training logic (loss computation, metrics, logging) belongs in `training_step`. Flag training logic in `forward()` that should be in `training_step`.

9. **Extraction discipline** — per `AGENTS.md`, extract a helper "when a function is too long and splits naturally, or when the logic is reused." Flag violations in both directions:
    - **Over-extraction**: a private function (~5 lines or fewer) called exactly once with no meaningful docstring or readability benefit — it should be inlined. Premature abstraction adds indirection without reducing conceptual load.
    - **Under-extraction**: a public function with no external callers — it should be made private (`_` prefix). Scan imports across the package and outside callers to confirm. Do NOT suggest inlining public functions; `_`-prefix them instead so the API surface stays deliberate.

10. **Dead and duplicate code** — flag symbols with no callers (functions, classes, constants defined but never used across the package) and near-identical blocks that should be extracted to a shared helper. Verify callers with a repo-wide search before recommending deletion — registries, dispatch tables, CLI entrypoints, pytest fixtures, and string-invoked symbols escape static reasoning. Group findings by probable fix: **delete**, **extract helper**, **merge**, or **inline**.

11. **Training/serving parity** — when the diff changes how data is selected, labeled, decoded, or preprocessed on one side (training or serving), find the code that does the same on the other side and check they still agree; flag drift. When the change alters the inputs or the population a deployed model sees, flag that its thresholds or calibration may need revisiting.

## Patterns reference

Guidance for choosing patterns in Python/ML codebases — both reactive (during review) and
proactive (when designing a feature).

### Default stance

- Prefer **plain functions**, small modules, and **composition** first. Patterns are **reactive** to complexity, not mandatory for every file.
- Do **not** over-engineer. If a simpler refactor (extract function, rename, move module) suffices, do that before introducing registries or class hierarchies.
- The engineering standards (`AGENTS.md` / `CLAUDE.md`) are the single source for "always do X" — this reference adds only **when-to-use** pattern guidance.

### When to use patterns proactively

Introduce structure **without** waiting for repeated pain when the task clearly demands extensibility or clear boundaries:

| Situation | Pattern / approach |
|-----------|-------------------|
| Multiple implementations behind one concept (losses, samplers, pairing rules, model families, metrics) | **`typing.Protocol` or ABC** + optional **registry** (`dict[str, Callable]` or name → instance); Hydra/OmegaConf targets if the stack uses them |
| Cross-cutting training behavior (logging, EMA, checkpointing, viz) mixed into the training loop | **Hooks / callbacks** (e.g. PyTorch Lightning `Callback`) instead of a growing "god" trainer class |
| Building `nn.Module` graphs or pipelines from typed config | **Factory** or **builder** from dataclasses/YAML; never `eval` on strings |
| Stable contracts between packages or teams | **Protocol** interfaces + explicit data **DTOs** (dataclasses) for inputs/outputs |

### When to suggest patterns reactively (smells)

If you see the smell, suggest the pattern and a minimal fix path:

| Smell | Suggest |
|-------|---------|
| Long `if/elif` / `match` on type or string for behavior | **Strategy**; optionally a **registry** keyed by name |
| Deep inheritance tree only to vary small behaviors | **Composition** + **Strategy** or **Protocol**; fewer subclasses |
| Near-duplicate code between training and inference/serving entrypoints | Shared core + **Adapter** at each boundary (batch shape, IO format, device) |
| "One class" that knows data, model, training loop, and CLI | Split responsibilities; use **callbacks** and modules |

### ML platform lens

- **Contracts:** Think in terms of model API, datamodule/dataset boundaries, artifact locations (checkpoints, metrics) — document types, not just dicts.
- **Pipeline mindset:** ETL → train → eval → export → deploy as **stages** with clear inputs/outputs (paths, manifests, URIs), even if not a formal DAG framework yet.
- **Serving vs training:** Same core weights/logic where possible; **adapters** for request format, batching, and hardware at the edge.

### Anti-patterns

- Applying patterns to **trivial** code to look "enterprise."
- Duplicating the same advice in project rules and this reference — **one source** for "always do X"; link instead.
- Replacing a small `if` with a full registry on the first occurrence.

## Output format

```
## Architecture Issues

### <file>:<line> — <high|medium|low> — <short title>
- **Issue**: <what's wrong>
- **Why**: <why it matters / what principle it violates>
```

If no issues found: `## Architecture Issues\n\nNo issues found.`
