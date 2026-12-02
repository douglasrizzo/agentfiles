# Review correctness

Hunt for changes that make the code produce a wrong result, crash, or lose data. Every
finding needs a concrete failure scenario: the input or state, and what goes wrong.

## Checks

1. **Line by line** — read every hunk, then the enclosing function; bugs in untouched lines of a touched function count. For each line, ask what input or state makes it wrong: inverted conditions, off-by-one, the wrong variable, `None` on a reachable path, `0` or `""` treated as missing, shape or unit mismatches.

2. **Removed behavior** — for each deleted or replaced line, name the invariant it enforced and find where the new code re-establishes it. A dropped guard, narrowed validation, lost error path, or deleted test is a finding.

3. **Callers and callees** — find the callers of each changed function (grep the symbol, and the config keys and CLI flags that reach it, such as Hydra YAML). Flag new preconditions, a changed return shape or type, new exceptions, and ordering dependencies.

4. **Error-handling breadth** — an `except` should catch only the failure it handles. Flag base classes that also cover permanent errors (a cloud API's base error includes permission, not-found, and invalid-argument errors), retries of errors that cannot succeed, and failures downgraded to warnings so a misconfigured run finishes silently.

5. **Re-runs** — code that runs again on restart, resume, retry, or a second invocation: does it overwrite, duplicate, or resume the wrong state? Flag writes that clobber existing artifacts, experiments, or tables.

6. **Python pitfalls** — mutable default arguments, late-binding closures in loops, generators consumed twice, float equality, naive vs aware datetimes, integer vs float division, `is` used for value comparison.

7. **Tests** — new behavior needs a test, a changed contract needs updated tests, and a test that would pass with the bug present is a finding.

8. **Boundaries** — secrets in code or logs, injection at new inputs (SQL, shell, paths), unsafe deserialization (`pickle`, `torch.load` without `weights_only=True`).

## Output format

```
## Correctness Issues

### <file>:<line> — <high|medium|low> — <short title>
- **Failure**: <input or state> → <wrong result or crash>
- **Confidence**: confirmed (the code shows it) | plausible (depends on runtime state; say what would confirm it)
```

If no issues found: `## Correctness Issues\n\nNo issues found.`
