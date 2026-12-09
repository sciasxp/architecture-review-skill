#!/usr/bin/env bash
# Runs the report checker (scripts/verify.mjs) on the bundled template, which must pass, and on
# pages that must fail. Run from a folder where the `playwright` package resolves.
set -uo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SK="$ROOT/skills/architecture-review"
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
fail=0

# expect NAME CODE HTML [GREP]: the checker exits with CODE on HTML, and its output matches GREP
expect() {
  local out code
  out=$(node "$SK/scripts/verify.mjs" "$3" "$W/shots" 2>&1); code=$?
  if [ "$code" != "$2" ]; then
    printf 'FAIL %s: exit %s, want %s\n' "$1" "$code" "$2"; printf '%s\n' "$out" | sed 's/^/     | /'; fail=1
  elif [ -n "${4:-}" ] && ! grep -qE "$4" <<<"$out"; then
    printf 'FAIL %s: output lacks /%s/\n' "$1" "$4"; printf '%s\n' "$out" | sed 's/^/     | /'; fail=1
  else
    printf 'ok   %s\n' "$1"
  fi
}

expect "template passes every check"      0 "$SK/assets/template.html"
expect "broken page: overflow reported"   1 "$ROOT/tests/pages/broken.html" 'horizontal scroll'
expect "broken page: no theme toggle"     1 "$ROOT/tests/pages/broken.html" 'no #theme toggle'
expect "broken page: dead nav anchor"     1 "$ROOT/tests/pages/broken.html" 'anchor without id: missing'
expect "missing file is a usage error"    2 "$W/nope.html" 'No such file'

[ "$fail" = 0 ] && echo "all passed"
exit "$fail"
