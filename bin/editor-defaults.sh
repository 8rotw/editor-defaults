#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="$ROOT/config/overrides.toml"

usage() {
  cat <<'EOF'
usage: editor-defaults <command> [arguments]

commands:
  list                 print every language profile
  get <language> <key> print one value, e.g. get python indent_size
  check <file>...      verify indentation against the profile
  show                 print resolved defaults
EOF
}

value_for() {
  local language="$1" key="$2"
  awk -v lang="$language" -v key="$key" '
    /^\[/ {
      section = $0
      gsub(/[\[\]]/, "", section)
      next
    }
    section == lang {
      split($0, parts, "=")
      name = parts[1]
      gsub(/[ \t]/, "", name)
      if (name == key) {
        value = parts[2]
        gsub(/^[ \t"]+/, "", value)
        gsub(/[ \t"]+$/, "", value)
        print value
        exit
      }
    }
  ' "$CONFIG"
}

profile_for() {
  local file="$1"
  case "${file##*.}" in
    py) echo python ;;
    go) echo go ;;
    sh|bash) echo shell ;;
    toml) echo toml ;;
    md) echo markdown ;;
    yml|yaml) echo yaml ;;
    conf) echo nginx ;;
    *) echo default ;;
  esac
}

cmd_list() {
  local section
  while IFS= read -r line; do
    case "$line" in
      \[*\])
        section="${line#[}"
        section="${section%]}"
        printf '%s\n' "$section"
        ;;
    esac
  done < "$CONFIG"
}

cmd_get() {
  local language="${1:-}" key="${2:-}" value
  if [[ -z "$language" || -z "$key" ]]; then
    usage >&2
    exit 2
  fi
  value="$(value_for "$language" "$key")"
  if [[ -z "$value" ]]; then
    printf 'no value for %s.%s\n' "$language" "$key" >&2
    exit 1
  fi
  printf '%s\n' "$value"
}

cmd_show() {
  local key
  for key in indent_style indent_size trim_trailing_whitespace; do
    printf '%s = %s\n' "$key" "$(value_for default "$key")"
  done
}

check_file() {
  local file="$1" language style size status number indent
  language="$(profile_for "$file")"
  style="$(value_for "$language" indent_style)"
  size="$(value_for "$language" indent_size)"
  style="${style:-space}"
  size="${size:-2}"
  status=0
  number=0
  while IFS= read -r line; do
    number=$((number + 1))
    if [[ -z "${line// /}" ]]; then
      continue
    fi
    indent="${line%%[! ]*}"
    if [[ "$style" == "tab" ]]; then
      if (( ${#indent} > 0 )); then
        printf '%s:%d: leading spaces, expected tabs\n' "$file" "$number"
        status=1
      fi
      continue
    fi
    if [[ "$line" == $'\t'* ]]; then
      printf '%s:%d: leading tab, expected %s-space indent\n' "$file" "$number" "$size"
      status=1
    elif (( ${#indent} % size != 0 )); then
      printf '%s:%d: indent of %d is not a multiple of %s\n' "$file" "$number" "${#indent}" "$size"
      status=1
    fi
  done < "$file"
  return "$status"
}

cmd_check() {
  local status=0 file
  if (( $# == 0 )); then
    usage >&2
    exit 2
  fi
  for file in "$@"; do
    if [[ ! -f "$file" ]]; then
      printf 'missing file: %s\n' "$file" >&2
      status=1
      continue
    fi
    if ! check_file "$file"; then
      status=1
    fi
  done
  return "$status"
}

main() {
  local command="${1:-}"
  shift || true
  case "$command" in
    list) cmd_list ;;
    get) cmd_get "$@" ;;
    show) cmd_show ;;
    check) cmd_check "$@" ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
}

main "$@"
