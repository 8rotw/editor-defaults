#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TOOL="$ROOT/bin/editor-defaults.sh"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

failures=0

pass() {
  printf 'ok - %s\n' "$1"
}

report() {
  printf 'not ok - %s\n' "$1"
  failures=$((failures + 1))
}

expect_equal() {
  local label="$1" expected="$2" actual="$3"
  if [[ "$actual" == "$expected" ]]; then
    pass "$label"
  else
    report "$label (expected '$expected', got '$actual')"
  fi
}

expect_equal "list has python" "1" "$("$TOOL" list | grep -c '^python$')"
expect_equal "python indent" "4" "$("$TOOL" get python indent_size)"
expect_equal "go style" "tab" "$("$TOOL" get go indent_style)"
expect_equal "default size" "2" "$("$TOOL" show | awk -F' = ' '$1 == "indent_size" { print $2 }')"

good="$WORK/good.conf"
printf 'server {\n    listen 80;\n}\n' > "$good"
if "$TOOL" check "$good" > /dev/null; then
  pass "clean nginx file"
else
  report "clean nginx file"
fi

bad="$WORK/bad.conf"
printf 'server {\n   listen 80;\n}\n' > "$bad"
if "$TOOL" check "$bad" > /dev/null 2>&1; then
  report "misaligned nginx file should fail"
else
  pass "misaligned nginx file"
fi

set +e
"$TOOL" bogus > /dev/null 2>&1
code=$?
set -e
expect_equal "unknown command exit" "2" "$code"

if (( failures > 0 )); then
  printf '%d check(s) failed\n' "$failures"
  exit 1
fi

printf 'all checks passed\n'
