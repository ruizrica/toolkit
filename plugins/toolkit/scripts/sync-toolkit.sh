#!/usr/bin/env bash
# ABOUTME: Syncs this toolkit into Pi (and optional Claude) without requiring Claude CLI.
# ABOUTME: Rewrites anthropic model IDs to github-copilot when that provider is selected.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LIB_PATH="$SCRIPT_DIR/lib/providers.sh"
if [[ ! -f "$LIB_PATH" ]]; then
  echo "sync-toolkit: missing $LIB_PATH" >&2
  exit 1
fi
# shellcheck source=lib/providers.sh
source "$LIB_PATH"

REPO_URL="${TOOLKIT_REPO_URL:-https://github.com/ruizrica/toolkit}"
TOOLKIT_DIR="${TOOLKIT_DIR:-$HOME/.toolkit}"
PI_AGENT_DIR="${PI_AGENT_DIR:-$HOME/.pi/agent}"

AGENTS_DST="$PI_AGENT_DIR/.pi/agents/toolkit"
COMMANDS_DST="$PI_AGENT_DIR/.pi/prompts/toolkit"
SKILLS_DST="$PI_AGENT_DIR/skills"
COMMANDS_LINK="$PI_AGENT_DIR/.pi/commands/toolkit"
PI_SCRIPT_DST="$PI_AGENT_DIR/scripts/sync-toolkit.sh"

SKIP_COMMANDS="compact.md compact-min.md restore.md agent-memory.md"

PROVIDER=""
DRY_RUN=false
MAP_MODEL=""
DETECT_ONLY=false
INSTALL_SCRIPT_ONLY=false

usage() {
  cat <<'EOF'
Usage: sync-toolkit.sh [OPTIONS]

Pull ruizrica/toolkit and sync agents/commands/skills into Pi.
Supports --provider anthropic (default) and --provider github-copilot.

Options:
  --provider NAME     anthropic | github-copilot (aliases: claude, copilot)
  --map-model MODEL   Print the rewritten model id and exit
  --detect-provider   Print the resolved provider and exit
  --install-script    Install this script to ~/.pi/agent/scripts/sync-toolkit.sh
  --dry-run           Show actions without writing
  -h, --help          Show this help
EOF
}

resolve_plugin_root() {
  if [[ -d "$SCRIPT_DIR/../agents" && -d "$SCRIPT_DIR/../commands" ]]; then
    cd "$SCRIPT_DIR/.." && pwd
    return 0
  fi
  if [[ -d "$TOOLKIT_DIR/plugins/toolkit/agents" ]]; then
    echo "$TOOLKIT_DIR/plugins/toolkit"
    return 0
  fi
  echo ""
}

ensure_toolkit_checkout() {
  if [[ -d "$SCRIPT_DIR/../agents" ]]; then
    return 0
  fi

  if [[ -d "$TOOLKIT_DIR/.git" ]]; then
    if [[ "$DRY_RUN" == "true" ]]; then
      echo "Would pull $TOOLKIT_DIR"
      return 0
    fi
    (
      cd "$TOOLKIT_DIR"
      git pull --ff-only >/dev/null 2>&1 || {
        git fetch origin >/dev/null 2>&1
        git reset --hard origin/main >/dev/null 2>&1 || git reset --hard origin/master >/dev/null 2>&1
      }
    )
    return 0
  fi

  if [[ "$DRY_RUN" == "true" ]]; then
    echo "Would clone $REPO_URL to $TOOLKIT_DIR"
    return 0
  fi
  mkdir -p "$(dirname "$TOOLKIT_DIR")"
  git clone --quiet "$REPO_URL" "$TOOLKIT_DIR"
}

rewrite_model_frontmatter() {
  local file="$1"
  local provider="$2"
  local current mapped
  current="$(awk 'BEGIN{n=0} /^---[[:space:]]*$/{n++; next} n==1 && $1=="model:"{print $2; exit}' "$file")"
  if ! should_rewrite_model_for_provider "$current" "$provider"; then
    return 0
  fi
  mapped="$(map_model_for_provider "$current" "$provider")"
  if [[ -z "$mapped" || "$mapped" == "$current" ]]; then
    return 0
  fi
  if [[ "$DRY_RUN" == "true" ]]; then
    echo "Would rewrite $(basename "$file"): $current -> $mapped"
    return 0
  fi
  awk -v mapped="$mapped" '
    BEGIN { n=0; done=0 }
    /^---[[:space:]]*$/ { n++; print; next }
    n==1 && done==0 && $1=="model:" { print "model: " mapped; done=1; next }
    { print }
  ' "$file" > "$file.tmp"
  mv "$file.tmp" "$file"
}

copy_file() {
  local src="$1"
  local dst="$2"
  if [[ "$DRY_RUN" == "true" ]]; then
    echo "Would copy $(basename "$src") -> $dst" >&2
    return 0
  fi
  mkdir -p "$(dirname "$dst")"
  cp "$src" "$dst"
}

sync_markdown_dir() {
  local src_dir="$1"
  local dst_dir="$2"
  local skip="${3:-}"
  local changed=0
  local name

  if [[ ! -d "$src_dir" ]]; then
    echo "skip: missing $src_dir" >&2
    echo "0"
    return 0
  fi

  shopt -s nullglob
  for f in "$src_dir"/*.md; do
    name="$(basename "$f")"
    if [[ -n "$skip" ]] && echo "$skip" | grep -qw "$name"; then
      continue
    fi
    if [[ -f "$dst_dir/$name" ]] && diff -q "$f" "$dst_dir/$name" >/dev/null 2>&1; then
      continue
    fi
    copy_file "$f" "$dst_dir/$name"
    changed=$((changed + 1))
  done
  shopt -u nullglob
  echo "$changed"
}

install_pi_script() {
  if [[ "$DRY_RUN" == "true" ]]; then
    echo "Would install sync script to $PI_SCRIPT_DST"
    return 0
  fi
  mkdir -p "$(dirname "$PI_SCRIPT_DST")"
  mkdir -p "$(dirname "$PI_SCRIPT_DST")/lib"
  cp "$SCRIPT_DIR/sync-toolkit.sh" "$PI_SCRIPT_DST"
  cp "$LIB_PATH" "$(dirname "$PI_SCRIPT_DST")/lib/providers.sh"
  chmod +x "$PI_SCRIPT_DST"
  echo "Installed $PI_SCRIPT_DST"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --provider)
      PROVIDER="${2:-}"
      shift 2
      ;;
    --map-model)
      MAP_MODEL="${2:-}"
      shift 2
      ;;
    --detect-provider)
      DETECT_ONLY=true
      shift
      ;;
    --install-script)
      INSTALL_SCRIPT_ONLY=true
      shift
      ;;
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ -n "$MAP_MODEL" ]]; then
  PROVIDER="$(normalize_toolkit_provider "${PROVIDER:-$(detect_toolkit_provider)}")"
  if ! is_supported_toolkit_provider "$PROVIDER"; then
    echo "Unsupported provider: $PROVIDER" >&2
    exit 1
  fi
  map_model_for_provider "$MAP_MODEL" "$PROVIDER"
  exit 0
fi

if [[ "$DETECT_ONLY" == "true" ]]; then
  detect_toolkit_provider
  exit 0
fi

if [[ "$INSTALL_SCRIPT_ONLY" == "true" ]]; then
  install_pi_script
  exit 0
fi

PROVIDER="$(normalize_toolkit_provider "${PROVIDER:-$(detect_toolkit_provider)}")"
if ! is_supported_toolkit_provider "$PROVIDER"; then
  echo "Unsupported provider: $PROVIDER (use anthropic or github-copilot)" >&2
  exit 1
fi

echo "Syncing toolkit for provider: $PROVIDER"
ensure_toolkit_checkout

PLUGIN_ROOT="$(resolve_plugin_root)"
if [[ -z "$PLUGIN_ROOT" ]]; then
  echo "Could not locate plugins/toolkit" >&2
  exit 1
fi

AGENTS_SRC="$PLUGIN_ROOT/agents"
COMMANDS_SRC="$PLUGIN_ROOT/commands"
SKILLS_SRC="$PLUGIN_ROOT/skills"

if [[ "$DRY_RUN" != "true" ]]; then
  mkdir -p "$AGENTS_DST" "$COMMANDS_DST" "$SKILLS_DST" "$(dirname "$COMMANDS_LINK")"
fi

AGENTS_CHANGED="$(sync_markdown_dir "$AGENTS_SRC" "$AGENTS_DST")"
shopt -s nullglob
if [[ "$DRY_RUN" == "true" ]]; then
  for f in "$AGENTS_SRC"/*.md; do
    rewrite_model_frontmatter "$f" "$PROVIDER"
  done
else
  for f in "$AGENTS_DST"/*.md; do
    rewrite_model_frontmatter "$f" "$PROVIDER"
  done
fi
shopt -u nullglob
echo "Agents updated: $AGENTS_CHANGED"

CMDS_CHANGED="$(sync_markdown_dir "$COMMANDS_SRC" "$COMMANDS_DST" "$SKIP_COMMANDS")"
echo "Commands updated: $CMDS_CHANGED"

if [[ "$DRY_RUN" == "true" ]]; then
  echo "Would ensure symlink $COMMANDS_LINK -> $COMMANDS_DST"
else
  if [[ -e "$COMMANDS_LINK" && ! -L "$COMMANDS_LINK" ]]; then
    echo "Warning: $COMMANDS_LINK exists and is not a symlink" >&2
  else
    ln -sfn "$COMMANDS_DST" "$COMMANDS_LINK"
  fi
fi

if [[ -f "$SKILLS_SRC/just-bash.md" ]]; then
  copy_file "$SKILLS_SRC/just-bash.md" "$SKILLS_DST/just-bash/SKILL.md"
fi

install_pi_script

echo "Toolkit sync complete (provider=$PROVIDER)"
