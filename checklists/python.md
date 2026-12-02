# Review Python style

Check the given diff for idiomatic Python violations, naming issues, docstring format
problems, and docstring accuracy (types vs annotations, missing/extra parameters, return
type mismatches). Return a structured list of findings.

## Checks

Items tagged *(ruff …)* are enforced by those rules when the project enables them; skip them
in that case.

### Idiomatic Python

1. **Comprehensions over loops** *(ruff PERF401, C4)* — `[x * 2 for x in items]` not manual loop-append. Single-line only; multi-line logic is fine as a loop.
2. **Builtins over custom** *(ruff SIM110)* — `any`, `all`, `sum`, `min`, `max`, `sorted`, `enumerate`, `zip` before writing a manual loop.
3. **Standard library first** — check `itertools`, `functools`, `collections`, `contextlib`, `pathlib` before writing a utility.
4. **f-strings** *(ruff UP031, UP032)* — always f-strings for interpolation, never `.format()` or `%`.
5. **`pathlib` over `os.path`** *(ruff PTH)* — `pathlib.Path` for all filesystem operations.
6. **Guard clauses** — early returns to flatten nested `if` blocks.
7. **`@dataclass` / `NamedTuple`** — for data-holding classes, not manual `__init__`.
8. **`Enum` over string/int constants** — for symbolic sets of values.
9. **Entry-point guard** — on macOS and Windows, `spawn()` is the default multiprocessing start method. Scripts that use `num_workers > 0` or multi-GPU training MUST protect top-level code with `if __name__ == "__main__":`. Flag missing guards when multiprocessing is used.
10. **`@dataclass` / `Enum` for config values** — symbolic sets of values (e.g., a backend name like `"timm"` vs `"torchvision"`, image types) should use `Enum`. Data-holding configuration containers should use `@dataclass` over plain `dict`. Flag bare string constants and `dict` configs where typed structures add safety.

### Naming

- **Concise over verbose** — names should not repeat the module or class context. Example: a member of `RandomResizedCrop` doesn't need a `random_crop_` prefix on parameters.
- **No redundant prefixes** — `build_augmentation_pipeline` is fine in the `augmentations` module; `AugmentationPipelineBuilder` or `build_training_augmentation_pipeline` is not.

### Docstrings

#### Format *(ruff D)*

- **Convention** — follow the project's docstring style (e.g. `[tool.ruff.lint.pydocstyle] convention`).
- **Public APIs** — one-line summary; then `Parameters`, `Returns`, `Raises` sections with dashed underlines and consistent indentation.
- **Format** — type information in parameter descriptions, consistent indentation.
- **Ignored rules** — don't flag what the project's linter config switches off (e.g. missing module or class docstrings).
- **Focus** — flag missing or malformed sections on public functions, not on private helpers.

#### Accuracy (cross-reference docstrings against the actual code)

1. **All parameters documented** — every parameter in the function signature must appear in the docstring's `Parameters` section. Flag undocumented parameters.

2. **No phantom parameters** — the docstring must not describe parameters that don't exist in the function signature. Flag extra parameters in the docstring.

3. **Types match annotations** — the type written in the docstring's parameter description must agree with the type annotation in the signature. Example: signature says `x: float` but docstring says `x (int)` — flag the mismatch.

4. **Return value described** — if the function has a non-`None` return type annotation, the `Returns` section must describe what is returned and its type must match the annotation. Flag missing or mismatched return descriptions.

5. **Raises section accuracy** — if the function body raises exceptions (explicit `raise` statements), those exceptions should appear in the `Raises` section. Conversely, exceptions listed in `Raises` must actually be raised somewhere in the function body.

6. **Focus** — apply accuracy checks to public functions and methods. Skip private helpers, `__init__`, `__str__`/`__repr__`, and property getters.

## Output format

```
## Style Issues

### <file>:<line> — <high|medium|low> — <category>
- **Issue**: <what's wrong>
- **Fix**: <concrete suggestion>
```

Categories: `idiom`, `naming`, `docstring`, `docstring-accuracy`.

If no issues found: `## Style Issues\n\nNo issues found.`
