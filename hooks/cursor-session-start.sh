#!/usr/bin/env bash
# Cursor sessionStart hook: adds the engineering standards to every new conversation.
# Registered in ~/.cursor/hooks.json by `scripts/install-skills.sh cursor`.

set -euo pipefail

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)

cat > /dev/null
jq -Rs '{additional_context: .}' < "$REPO/dist/cursor-standards.md"
