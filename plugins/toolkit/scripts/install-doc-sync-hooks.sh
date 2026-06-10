#!/usr/bin/env bash
# install-doc-sync-hooks.sh — install chain-preserving git hooks that keep the
# onboarding doc pack fresh. Existing hooks are preserved: they are moved to
# <hook>.pre-doc-sync and invoked first by the new wrapper.
set -euo pipefail

PROJECT_DIR="${1:-$(pwd)}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOC_SYNC="$SCRIPT_DIR/doc-sync.sh"
HOOKS_DIR="$(git -C "$PROJECT_DIR" rev-parse --git-path hooks 2>/dev/null)"

if [ -z "$HOOKS_DIR" ]; then
  echo "install-doc-sync-hooks: not a git repo: $PROJECT_DIR" >&2
  exit 1
fi
mkdir -p "$HOOKS_DIR"

install_hook() { # install_hook <name> <doc-sync-mode>
  local name="$1"
  local mode="$2"
  local hook="$HOOKS_DIR/$name"
  if [ -f "$hook" ] && ! grep -q "doc-sync.sh" "$hook"; then
    mv "$hook" "$hook.pre-doc-sync"
    echo "preserved existing $name -> $name.pre-doc-sync"
  fi
  cat > "$hook" <<EOF
#!/usr/bin/env bash
# installed by toolkit install-doc-sync-hooks.sh (chain-preserving)
[ -x "\$0.pre-doc-sync" ] && "\$0.pre-doc-sync" "\$@"
bash "$DOC_SYNC" $mode || true
EOF
  chmod +x "$hook"
  echo "installed: $name -> doc-sync.sh $mode"
}

install_hook post-commit update
install_hook pre-commit check
