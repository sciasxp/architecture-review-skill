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
# copy buttons: fixtures are the template plus one prompt block (a real prompt, and an empty one)
inject() { python3 - "$SK/assets/template.html" "$2" "$1" <<'PY'
import sys
t, text, out = sys.argv[1:4]
s = open(t).read()
blk = '<figure><div class="act"><div class="command"><div class="command-top"><span class="label">Prompt</span><button class="copy" hidden data-done="Copied">Copy</button></div><pre>%s</pre></div></div></figure>\n' % text
marker = '<section class="read">\n <footer'
assert s.count(marker) == 1
open(out, 'w').write(s.replace(marker, blk + marker))
PY
}
inject "$W/copy-ok.html" 'Context: repo X at abc123. Problem: A reaches B in Foo.swift:12. Goal: no import of B. Done when: build and tests pass.'
inject "$W/copy-empty.html" ''
expect "copy: button copies the prompt"   0 "$W/copy-ok.html" '"copy": "ok"'
expect "copy: empty prompt is reported"   1 "$W/copy-empty.html" 'prompt is empty or too short'

# print: the template plus a wide table, then the same page with one print rule taken out
print_page() { python3 - "$SK/assets/template.html" "$1" "$2" "$3" <<'PY'
import sys
t, out, old, new = sys.argv[1:5]
s = open(t).read()
row = lambda c: '<tr>' + f'<{c}><code>module/LongIdentifierLongIdentifier</code></{c}>' * 5 + '</tr>'
if old:
    assert s.count(old) == 1, old
    s = s.replace(old, new)
open(out, 'w').write(s.replace('</main>', '<div class="scroll"><table>' + row('th') + row('td') + '</table></div></main>'))
PY
}
print_page "$W/print-ok.html" '' ''
print_page "$W/print-cut.html" 'th,td,th code,td code{overflow-wrap:anywhere}' ''
print_page "$W/print-dark.html" ':root[data-theme],:root:not([data-theme]){' ':root{'
print_page "$W/print-bar.html" '}.toolbar,.tools,nav,' '}.tools,nav,'
expect "print: a wide table fits the page" 0 "$W/print-ok.html" '"print": "ok"'
expect "print: a cut table is reported"    1 "$W/print-cut.html" 'cut off in print'
expect "print: a dark page is reported"    1 "$W/print-dark.html" 'prints dark'
expect "print: a visible bar is reported"  1 "$W/print-bar.html" 'visible in print: \.toolbar'

expect "missing file is a usage error"    2 "$W/nope.html" 'No such file'

[ "$fail" = 0 ] && echo "all passed"
exit "$fail"
