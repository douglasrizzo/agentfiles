# Shell

The Bash tool runs Homebrew's bash 5 (`CLAUDE_CODE_SHELL=/opt/homebrew/bin/bash` in `~/.claude/settings.json`) over macOS's BSD userland, not GNU tools; GNU coreutils are not installed.

- **Scripts start with `#!/usr/bin/env bash`:** `#!/bin/bash` gets macOS's bash 3.2, which lacks `declare -A`, `mapfile` and `${v,,}`.
- **BSD tools:** there is no `timeout`; use the Bash tool's `timeout` parameter or `ssh -o ConnectTimeout=…`. In-place sed is `sed -i ''`. File size is `stat -f %z`, not `stat -c %s`. `find` has no `-printf`.
- **BSD `date`:** there is no `-d`. Parse with `date -j -f '%F %T' '2026-01-01 00:00:00' +%s` (fields the format leaves out take the current time) and shift with `date -v-1d`.
