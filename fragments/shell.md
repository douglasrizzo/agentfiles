# Shell

When the environment reports `Shell: zsh` (the macOS default), the Bash tool runs zsh with BSD userland, not bash with GNU tools. Errors from zsh start with `(eval):1:`.

- **Quote globs passed as arguments:** `--include='*.py'`, `'gs://bucket/*'`. An unmatched glob is an error in zsh (`no matches found`) and the command never runs; bash passes it through as text.
- **Brace variables before `:` or `[`:** `"${B}:src/x.py"`, `"${p}[x]"`. zsh reads `$B:s…` as a modifier (`bad substitution`) and `$p[…]` as a subscript.
- **No word splitting:** `H="ssh -o … host"; $H cmd` fails with `command not found`. Use an array, `H=(ssh -o … host); "${H[@]}" cmd`, or a function.
- **Reserved names:** don't assign `status` (read-only) or `path` (tied to `PATH`).
- **BSD tools:** there is no GNU `timeout`; use the Bash tool's `timeout` parameter or `ssh -o ConnectTimeout=…`. In-place sed is `sed -i ''`.
