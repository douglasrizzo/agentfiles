#!/usr/bin/env bash
# Builds per-agent instruction files from fragments and installs them via symlinks.
# Run from anywhere — the script locates the repo root automatically.

set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/install-skills.sh <agent>
       scripts/install-skills.sh cursor [project-dir...]

Build dist/ files from fragments and install this repo's skills globally
for the selected agent using symlinks.

Supported agents:
  opencode
  cursor
  claude
  codex

The Cursor CLI reads subagents only from a project's .cursor/agents/, so
`cursor` also links the review subagents into each project-dir given, and
hides them from git through the repo's .git/info/exclude.
EOF
}

main() {
  if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
    usage
    exit 0
  fi

  if [ "$#" -lt 1 ] || { [ "$#" -gt 1 ] && [ "$1" != "cursor" ]; }; then
    usage >&2
    exit 1
  fi

  local repo_root
  repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)

  # Build dist/ files from fragments before installing
  bash "$repo_root/scripts/build.sh"

  case "$1" in
    opencode)
      install_opencode "$repo_root"
      ;;
    cursor)
      shift
      install_cursor "$repo_root" "$@"
      ;;
    claude)
      install_claude "$repo_root"
      ;;
    codex)
      install_codex "$repo_root"
      ;;
    *)
      echo >&2 "Error: unsupported agent '$1'."
      usage >&2
      exit 1
      ;;
  esac
}

# ── Shared: install skills to ~/.agents/skills/ (read by both OpenCode and Cursor) ───

install_skills() {
  local repo_root=$1
  local target_base="${2:-$HOME/.agents/skills}"

  mkdir -p "$target_base"

  # Clean up stale skill symlinks at legacy per-tool paths.
  # Note: ~/.claude/skills and ~/.codex/skills are NOT listed here — they are real
  # targets for the claude and codex installs respectively.
  for legacy in "$HOME/.cursor/skills" "$HOME/.config/opencode/skills"; do
    if [ -d "$legacy" ]; then
      for link in "$legacy"/*/; do
        [ -L "${link%/}" ] && rm -f "${link%/}"
      done
      # Remove empty legacy dir
      rmdir "$legacy" 2>/dev/null || true
    fi
  done

  # Prune stale symlinks from earlier installs of this repo (renamed or removed
  # skills). Only touch symlinks that point into this repo's skills/ — real
  # directories and links owned by other tools are left untouched.
  local link dest
  for link in "$target_base"/*; do
    [ -L "$link" ] || continue
    dest=$(readlink "$link")
    case "$dest" in
      "$repo_root"/skills/*)
        if [ ! -e "$link" ]; then
          rm -f "$link"
        fi
        ;;
    esac
  done

  local dir name target
  for dir in "$repo_root"/skills/*/; do
    [ -d "$dir" ] && [ -f "$dir/SKILL.md" ] || continue
    name=$(basename "$dir")
    target="$target_base/$name"
    if [ -L "$target" ]; then
      rm -f "$target"
    elif [ -d "$target" ]; then
      rm -rf "$target"
    fi
    ln -sfn "${dir%/}" "$target"
  done

  echo "  Skills: $target_base/<skill> × $(ls -d "$repo_root"/skills/*/ | wc -l | tr -d ' ')"
}

# ── Shared: symlink agent definition files into a tool's agents directory ─────────────

# install_agents <repo_root> <target_dir> <source_file>...
# Symlink each source agent file into target_dir. Prunes stale symlinks that point
# into this repo but no longer resolve (e.g. renamed/removed agents); foreign files
# and links owned by other tools are left untouched.
install_agents() {
  local repo_root=$1 target_dir=$2
  shift 2

  mkdir -p "$target_dir"

  local link dest
  for link in "$target_dir"/*; do
    [ -L "$link" ] || continue
    dest=$(readlink "$link")
    case "$dest" in
      "$repo_root"/*)
        [ -e "$link" ] || rm -f "$link"
        ;;
    esac
  done

  local src name target
  for src in "$@"; do
    [ -f "$src" ] || continue
    name=$(basename "$src")
    target="$target_dir/$name"
    if [ -L "$target" ] || [ -e "$target" ]; then
      rm -f "$target"
    fi
    ln -sf "$src" "$target"
  done
}

# ── OpenCode ────────────────────────────────────────────────────────────────────────

install_opencode() {
  local repo_root=$1

  # AGENTS.md → ~/.config/opencode/AGENTS.md
  mkdir -p "$HOME/.config/opencode"
  ln -sf "$repo_root/dist/AGENTS.md" "$HOME/.config/opencode/AGENTS.md"

  # Agents → ~/.config/opencode/agents/  (hand-written prose agents + generated review-*)
  install_agents "$repo_root" "$HOME/.config/opencode/agents" \
    "$repo_root"/agents/*.md "$repo_root"/dist/agents/opencode/*.md

  # Skills → ~/.agents/skills/ (shared with Cursor)
  install_skills "$repo_root" "$HOME/.agents/skills"

  # Review checklists → ~/.agents/review-checklists (read by the review-* subagents)
  ln -sfn "$repo_root/checklists" "$HOME/.agents/review-checklists"

  echo "Installed for OpenCode:"
  echo "  ~/.config/opencode/AGENTS.md → dist/AGENTS.md"
  echo "  ~/.config/opencode/agents/ → $(ls "$repo_root"/agents/*.md "$repo_root"/dist/agents/opencode/*.md 2>/dev/null | wc -l | tr -d ' ') agent(s)"
  echo "  ~/.agents/skills/<skill> × $(ls -d "$repo_root"/skills/*/ | wc -l | tr -d ' ')"
  echo "  ~/.agents/review-checklists → checklists/"
}

# ── Cursor ──────────────────────────────────────────────────────────────────────────

install_cursor() {
  local repo_root=$1
  shift

  if ! command -v jq > /dev/null; then
    echo >&2 "Error: jq is required for the Cursor install (brew install jq)."
    exit 1
  fi

  mkdir -p "$HOME/.cursor/rules"

  # Engineering standards → ~/.cursor/rules/engineering-standards.mdc
  ln -sf "$repo_root/dist/engineering-standards.mdc" \
         "$HOME/.cursor/rules/engineering-standards.mdc"

  # Context7 rule → ~/.cursor/rules/context7.mdc
  ln -sf "$repo_root/dist/context7.mdc" \
         "$HOME/.cursor/rules/context7.mdc"

  # Remove stale rule files from previous installs
  local stale
  for stale in \
    "$HOME/.cursor/rules/python-engineering-standards.mdc" \
    "$HOME/.cursor/rules/python-examples.mdc"; do
    if [ -L "$stale" ] || [ -f "$stale" ]; then
      rm -f "$stale"
      echo "  Removed stale: $(basename "$stale")"
    fi
  done

  # Skills → ~/.agents/skills/ (shared with OpenCode)
  install_skills "$repo_root" "$HOME/.agents/skills"

  # Review checklists → ~/.agents/review-checklists (read by the review-* subagents)
  ln -sfn "$repo_root/checklists" "$HOME/.agents/review-checklists"

  # Subagents → ~/.cursor/agents/ (read by the editor; the CLI needs the per-project copy)
  install_agents "$repo_root" "$HOME/.cursor/agents" "$repo_root"/dist/agents/cursor/*.md

  # Hooks → ~/.cursor/hooks.json: the engineering standards at sessionStart, ruff format
  # afterFileEdit. Merged, not overwritten: other hooks in the file are kept, and our
  # entries are replaced in place.
  local hooks="$HOME/.cursor/hooks.json" tmp
  [ -s "$hooks" ] || echo '{"version": 1, "hooks": {}}' > "$hooks"
  tmp=$(mktemp)
  jq --arg start "$repo_root/hooks/cursor-session-start.sh" \
     --arg edit "$repo_root/hooks/cursor-after-file-edit.sh" '
    def register($event; $cmd):
      .hooks[$event] = [(.hooks[$event] // [])[] | select(.command != $cmd)]
                       + [{command: $cmd}];
    .version //= 1
    | register("sessionStart"; $start)
    | register("afterFileEdit"; $edit)
  ' "$hooks" > "$tmp"
  mv "$tmp" "$hooks"

  echo "Installed for Cursor:"
  echo "  ~/.cursor/rules/engineering-standards.mdc → dist/engineering-standards.mdc"
  echo "  ~/.cursor/rules/context7.mdc → dist/context7.mdc"
  echo "  ~/.cursor/hooks.json sessionStart → hooks/cursor-session-start.sh"
  echo "  ~/.cursor/hooks.json afterFileEdit → hooks/cursor-after-file-edit.sh"
  echo "  ~/.agents/skills/<skill> × $(ls -d "$repo_root"/skills/*/ | wc -l | tr -d ' ')"
  echo "  ~/.agents/review-checklists → checklists/"
  echo "  ~/.cursor/agents/<agent> × $(ls "$repo_root"/dist/agents/cursor/*.md | wc -l | tr -d ' ')"

  local project
  for project in "$@"; do
    install_cursor_project "$repo_root" "$project"
  done
}

# install_cursor_project <repo_root> <project_dir>
# Link the review subagents into <project_dir>/.cursor/agents/ for the Cursor CLI and
# list them in the repo's .git/info/exclude. A real file of the same name is the
# project's own and is left alone.
install_cursor_project() {
  local repo_root=$1 project
  project=$(cd "$2" && pwd -P)
  local target_dir="$project/.cursor/agents"
  mkdir -p "$target_dir"

  local src target
  for src in "$repo_root"/dist/agents/cursor/*.md; do
    target="$target_dir/$(basename "$src")"
    if [ -e "$target" ] && [ ! -L "$target" ]; then
      echo >&2 "  Skipped $target: the project has its own file"
      continue
    fi
    ln -sfn "$src" "$target"
  done

  local exclude pattern=".cursor/agents/review-*.md"
  if exclude=$(git -C "$project" rev-parse --git-path info/exclude 2> /dev/null); then
    case "$exclude" in /*) ;; *) exclude="$project/$exclude" ;; esac
    mkdir -p "$(dirname "$exclude")"
    grep -qxF "$pattern" "$exclude" 2> /dev/null || echo "$pattern" >> "$exclude"
  fi

  echo "  $project/.cursor/agents/<agent> × $(ls "$repo_root"/dist/agents/cursor/*.md | wc -l | tr -d ' ')"
}

# ── Claude Code ───────────────────────────────────────────────────────────────────────

install_claude() {
  local repo_root=$1

  mkdir -p "$HOME/.claude"

  # Engineering standards → ~/.claude/CLAUDE.md (core standards, Python section, and RTK;
  # Context7 guidance comes from the Context7 MCP server itself)
  ln -sf "$repo_root/dist/CLAUDE.md" "$HOME/.claude/CLAUDE.md"

  # Remove the retired Python idiom examples rule from previous installs
  if [ -L "$HOME/.claude/rules/python-examples.md" ]; then
    rm -f "$HOME/.claude/rules/python-examples.md"
    echo "  Removed stale: python-examples.md"
  fi

  # Skills → ~/.claude/skills/ (Claude Code's native global skills path)
  install_skills "$repo_root" "$HOME/.claude/skills"

  # Review checklists → ~/.claude/review-checklists (read by the review-* subagents)
  ln -sfn "$repo_root/checklists" "$HOME/.claude/review-checklists"

  # Subagents → ~/.claude/agents/ (generated review-* wrappers; Claude YAML format)
  install_agents "$repo_root" "$HOME/.claude/agents" "$repo_root"/dist/agents/claude/*.md

  echo "Installed for Claude Code:"
  echo "  ~/.claude/CLAUDE.md → dist/CLAUDE.md"
  echo "  ~/.claude/skills/<skill> × $(ls -d "$repo_root"/skills/*/ | wc -l | tr -d ' ')"
  echo "  ~/.claude/review-checklists → checklists/"
  echo "  ~/.claude/agents/<agent> × $(ls "$repo_root"/dist/agents/claude/*.md 2>/dev/null | wc -l | tr -d ' ')"
}

# ── Codex ─────────────────────────────────────────────────────────────────────────────

install_codex() {
  local repo_root=$1

  mkdir -p "$HOME/.codex"

  # Engineering standards → ~/.codex/AGENTS.md (Codex reads this globally every session;
  # dist/AGENTS.md bundles the core standards, Python section, and Context7 guidance)
  ln -sf "$repo_root/dist/AGENTS.md" "$HOME/.codex/AGENTS.md"

  # Skills → ~/.codex/skills/ (Codex's native personal-skills path; same SKILL.md format)
  install_skills "$repo_root" "$HOME/.codex/skills"

  # Review checklists → ~/.codex/review-checklists (read by the review-* subagents)
  ln -sfn "$repo_root/checklists" "$HOME/.codex/review-checklists"

  # Subagents → ~/.codex/agents/ (generated review-* wrappers; Codex TOML format)
  install_agents "$repo_root" "$HOME/.codex/agents" "$repo_root"/dist/agents/codex/*.toml

  echo "Installed for Codex:"
  echo "  ~/.codex/AGENTS.md → dist/AGENTS.md"
  echo "  ~/.codex/skills/<skill> × $(ls -d "$repo_root"/skills/*/ | wc -l | tr -d ' ')"
  echo "  ~/.codex/review-checklists → checklists/"
  echo "  ~/.codex/agents/<agent> × $(ls "$repo_root"/dist/agents/codex/*.toml 2>/dev/null | wc -l | tr -d ' ')"
}

main "$@"
