#!/usr/bin/env bash
# ABOUTME: Maps toolkit agent model IDs between anthropic and github-copilot.
# ABOUTME: Used by sync-toolkit so Pi users are not locked to the Claude provider.

normalize_toolkit_provider() {
  local raw="${1:-}"
  raw="$(printf '%s' "$raw" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')"
  case "$raw" in
    anthropic|claude|claude-code) echo "anthropic" ;;
    github-copilot|copilot|github_copilot|gh-copilot) echo "github-copilot" ;;
    *) echo "$raw" ;;
  esac
}

is_supported_toolkit_provider() {
  case "$(normalize_toolkit_provider "${1:-}")" in
    anthropic|github-copilot) return 0 ;;
    *) return 1 ;;
  esac
}

_strip_model_provider() {
  local model="${1:-}"
  if [[ "$model" == */* ]]; then
    echo "${model#*/}"
  else
    echo "$model"
  fi
}

_strip_model_date_suffix() {
  local name="${1:-}"
  echo "$name" | sed -E 's/-[0-9]{8}$//'
}

to_github_copilot_model_id() {
  local name
  name="$(_strip_model_date_suffix "$(_strip_model_provider "${1:-}")")"
  if [[ "$name" == *.* ]]; then
    echo "$name"
    return 0
  fi
  echo "$name" | sed -E 's/^(claude-(haiku|sonnet|opus)-[0-9]+)-([0-9]+)$/\1.\3/'
}

to_anthropic_model_id() {
  local name
  name="$(_strip_model_date_suffix "$(_strip_model_provider "${1:-}")")"
  echo "${name//./-}"
}

map_model_for_provider() {
  local model="${1:-}"
  local provider
  provider="$(normalize_toolkit_provider "${2:-anthropic}")"

  if [[ -z "$model" ]]; then
    echo ""
    return 0
  fi

  local current_provider=""
  local name="$model"
  if [[ "$model" == */* ]]; then
    current_provider="$(normalize_toolkit_provider "${model%%/*}")"
    name="${model#*/}"
  fi

  case "$provider" in
    github-copilot)
      echo "github-copilot/$(to_github_copilot_model_id "$name")"
      ;;
    anthropic)
      if [[ "$current_provider" == "openrouter" ]]; then
        echo "$model"
        return 0
      fi
      echo "anthropic/$(to_anthropic_model_id "$name")"
      ;;
    *)
      echo "$model"
      ;;
  esac
}

should_rewrite_model_for_provider() {
  local model="${1:-}"
  local provider
  provider="$(normalize_toolkit_provider "${2:-}")"

  if [[ -z "$model" ]]; then
    return 1
  fi

  if [[ "$model" != */* ]]; then
    case "$provider" in
      anthropic|github-copilot) return 0 ;;
      *) return 1 ;;
    esac
  fi

  local current
  current="$(normalize_toolkit_provider "${model%%/*}")"
  case "$current" in
    anthropic|github-copilot) return 0 ;;
    *) return 1 ;;
  esac
}

detect_toolkit_provider() {
  if [[ -n "${TOOLKIT_PROVIDER:-}" ]]; then
    normalize_toolkit_provider "$TOOLKIT_PROVIDER"
    return 0
  fi

  local models_json="${TOOLKIT_MODELS_JSON:-$HOME/.pi/agent/.pi/agents/models.json}"
  if [[ -f "$models_json" ]]; then
    local detected=""
    if command -v python3 >/dev/null 2>&1; then
      detected="$(python3 - "$models_json" <<'PY'
import json
import sys

path = sys.argv[1]
try:
    data = json.load(open(path, encoding="utf-8"))
except Exception:
    raise SystemExit(0)

default = data.get("default") if isinstance(data, dict) else None
if isinstance(default, dict):
    provider = default.get("provider")
    if isinstance(provider, str) and provider.strip():
        print(provider.strip())
        raise SystemExit(0)

    model = default.get("model")
    if isinstance(model, str) and "/" in model:
        print(model.split("/", 1)[0])
PY
)"
    fi
    if [[ -n "$detected" ]]; then
      normalize_toolkit_provider "$detected"
      return 0
    fi
  fi

  echo "anthropic"
}
