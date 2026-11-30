#!/usr/bin/env bash
# Cursor afterFileEdit hook: runs `ruff format` on each Python file the agent edits, as the
# PostToolUse hook in ~/.claude/settings.json does for Claude Code. Cursor imports Claude
# Code's PreToolUse hooks but not that one.
# Registered in ~/.cursor/hooks.json by `scripts/install-skills.sh cursor`.

set -uo pipefail

file=$(jq -r '.file_path // empty')
[[ "$file" == *.py ]] || exit 0

# From the file's directory, uv runs the ruff pinned by the file's own project.
uv run --directory "$(dirname "$file")" ruff format "$file" > /dev/null 2>&1 || true
