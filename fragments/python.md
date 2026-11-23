## Python projects

_Apply when `.py` files, `pyproject.toml`, or `setup.cfg` are present._

### Tooling

- **Ruff:** In Claude Code, a `PostToolUse` hook runs `ruff format` on every edited `.py` file, so don't run `ruff format` by hand. The hook does not lint: after a change set, run `uv run ruff check --fix` on the changed files and fix what remains. A project without Ruff config gets `~/.config/ruff/ruff.toml` automatically.
- **Pylint:** Covers LSP violations, design metrics, and duplicate-code detection that Ruff does not. Pylint is rarely a project dependency, so run `uv run --with pylint pylint <package>` (the project's environment, so imports resolve). It reads `~/.config/pylintrc` unless the project has `[tool.pylint.*]` in `pyproject.toml`. Fix only issues your changes introduced.
- **Type checker:** Use the project's checker (e.g. mypy) and fix only issues your changes introduced. If none is configured, run `uvx ty check` with ty's defaults.
- **Package manager:** Use `uv` for installs and environment management (`uv sync`, `uv add`, `uv run`).
- **Tests:** Use `pytest`; run via `uv run pytest` unless the project documented otherwise.

### Idiomatic Python

Prefer the idiomatic form when it reads clearly; don't force it when a plain approach is more readable (e.g. multiline loop body that wouldn't fit a comprehension).

- **Comprehensions over loops:** `[x * 2 for x in items]` not `result = []; for x in items: result.append(x * 2)` — single-line only.
- **Builtins first:** reach for `enumerate`, `zip`, `any`, `all`, `sum`, `min`, `max`, `sorted` before writing a loop.
- **Standard library before custom:** check `itertools`, `functools`, `collections`, `contextlib`, `pathlib` before writing a utility.
- **f-strings:** always use f-strings for interpolation, not `.format()` or `%`.
- **`pathlib` over `os.path`:** use `pathlib.Path` for all filesystem operations.
- **Guard clauses:** use early returns to flatten nested `if` blocks.
- **`@dataclass` / `NamedTuple` over manual `__init__`:** for data-holding classes.
- **`Enum` over string/int constants:** for any symbolic set of values.

### Type annotations

- Annotate all public function signatures and class attributes.
- Avoid `Any` unless bridging untyped external code.
