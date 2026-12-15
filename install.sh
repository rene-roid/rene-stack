#!/usr/bin/env bash
# rene-stack installer.
#   ./install.sh                         global: link skills into every installed agent (Claude Code, Codex, Gemini CLI)
#   ./install.sh --project <dir> [tools] per project: copy rule files for tools that only read project rules
#        tools: --cursor --copilot --windsurf --agents --gemini --all   (default: --all)
#   ./install.sh --uninstall             remove the global links/blocks
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
START="<!-- rene-stack:start -->"
END="<!-- rene-stack:end -->"

say() { printf '  %s\n' "$*"; }

# Print a file without the rene-stack block and without trailing blank lines.
strip_block() {
  awk -v s="$START" -v e="$END" '
    $0==s {skip=1; next}  $0==e {skip=0; next}  skip {next}
    /^[[:space:]]*$/ {blank++; next}
    {while (blank > 0) {print ""; blank--} print}
  ' "$1"
}

# Replace (or append) the rene-stack block inside a shared instructions file, leaving the rest untouched.
upsert_block() {
  local file="$1" src="$2"
  mkdir -p "$(dirname "$file")"
  touch "$file"
  local tmp; tmp="$(mktemp)"
  strip_block "$file" >"$tmp"
  { cat "$tmp"; [ -s "$tmp" ] && echo; echo "$START"; cat "$src"; echo "$END"; } >"$file"
  rm -f "$tmp"
}

remove_block() {
  local file="$1"
  [ -f "$file" ] || return 0
  local tmp; tmp="$(mktemp)"
  strip_block "$file" >"$tmp" && mv "$tmp" "$file"
}

link_skills() {
  local dest="$1" label="$2"
  mkdir -p "$dest"
  for skill in "$REPO"/skills/*/; do
    local name target
    name="$(basename "$skill")"; target="$dest/$name"
    if [ -L "$target" ] || [ ! -e "$target" ]; then
      ln -sfn "${skill%/}" "$target"; say "$label: linked $name"
    else
      say "$label: SKIPPED $name ($target exists and is not a rene-stack link)"
    fi
  done
}

unlink_skills() {
  local dest="$1"
  for skill in "$REPO"/skills/*/; do
    local target; target="$dest/$(basename "$skill")"
    if [ -L "$target" ] && [ "$(readlink "$target")" = "${skill%/}" ]; then rm "$target"; fi
  done
}

global_install() {
  echo "Installing rene-stack globally:"
  local any=0
  if [ -d "$HOME/.claude" ] || command -v claude >/dev/null; then link_skills "$HOME/.claude/skills" "Claude Code"; any=1; fi
  if [ -d "$HOME/.codex" ]  || command -v codex  >/dev/null; then link_skills "$HOME/.codex/skills"  "Codex";       any=1; fi
  if [ -d "$HOME/.gemini" ] || command -v gemini >/dev/null; then
    upsert_block "$HOME/.gemini/GEMINI.md" "$REPO/dist/GEMINI.md"; say "Gemini CLI: updated ~/.gemini/GEMINI.md"; any=1
  fi
  [ "$any" = 1 ] || say "No supported agent found (looked for Claude Code, Codex, Gemini CLI)."
  echo "Done. Skills are symlinked, so 'git pull' in $REPO updates them."
}

global_uninstall() {
  unlink_skills "$HOME/.claude/skills"
  unlink_skills "$HOME/.codex/skills"
  remove_block "$HOME/.gemini/GEMINI.md"
  echo "rene-stack removed."
}

project_install() {
  local dir="$1"; shift
  [ -d "$dir" ] || { echo "No such directory: $dir" >&2; exit 1; }
  local tools=("$@"); [ ${#tools[@]} -gt 0 ] || tools=(--all)
  echo "Installing rene-stack into $dir:"
  for t in "${tools[@]}"; do
    case "$t" in
      --cursor|--all)   mkdir -p "$dir/.cursor/rules"; cp "$REPO"/dist/cursor/.cursor/rules/*.mdc "$dir/.cursor/rules/"; say "Cursor: .cursor/rules/";;&
      --copilot|--all)  mkdir -p "$dir/.github/instructions"; cp "$REPO"/dist/copilot/.github/instructions/*.md "$dir/.github/instructions/"; say "Copilot: .github/instructions/";;&
      --windsurf|--all) mkdir -p "$dir/.windsurf/rules"; cp "$REPO"/dist/windsurf/.windsurf/rules/*.md "$dir/.windsurf/rules/"; say "Windsurf: .windsurf/rules/";;&
      --agents|--all)   upsert_block "$dir/AGENTS.md" "$REPO/dist/AGENTS.md"; say "AGENTS.md (Codex, OpenCode, Aider, Zed, Jules...)";;&
      --gemini|--all)   upsert_block "$dir/GEMINI.md" "$REPO/dist/GEMINI.md"; say "Gemini CLI: GEMINI.md";;
      --cursor|--copilot|--windsurf|--agents) ;;
      *) echo "Unknown option: $t" >&2; exit 1;;
    esac
  done
}

case "${1:-}" in
  "")          global_install ;;
  --uninstall) global_uninstall ;;
  --project)   [ -n "${2:-}" ] || { echo "Usage: $0 --project <dir> [tools]" >&2; exit 1; }; d="$2"; shift 2; project_install "$d" "$@" ;;
  -h|--help)   sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//' ;;
  *)           echo "Unknown option: $1 (see --help)" >&2; exit 1 ;;
esac
