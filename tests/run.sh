#!/usr/bin/env bash
# Runs the skill's shell probes, taken verbatim from the markdown, on tests/fixture,
# then smoke-tests install.sh in a throwaway HOME. Exit 1 on any failure.
set -uo pipefail
# The user's git config (signing, hooks, log formats) must not change the fixture or the probe output.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SK="$ROOT/skills/architecture-review"
W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
fail=0
SH=${PROBE_SHELL:-bash}   # PROBE_SHELL=zsh runs the probes the way a zsh user's agent would

ok()  { printf 'ok   %s\n' "$1"; }
bad() { printf 'FAIL %s\n' "$1"; fail=1; }

# block FILE TEXT: print the fenced bash block of FILE that contains TEXT
block() {
  awk -v t="$2" '
    /^ *```bash/ { b = ""; on = 1; next }
    on && /^ *```/ { if (index(b, t)) { printf "%s", b; found = 1; exit } on = 0; next }
    on { b = b $0 "\n" }
    END { exit !found }' "$1" || { echo "no bash block with '$2' in $1" >&2; return 1; }
}

# probe PROFILE FILE TEXT: run that block in the fixture repo with the profile's variables
probe() {
  local vars code
  vars=$(block "$SK/profiles/$1/PROFILE.md" "SKIP=") || return 1
  code=$(block "$2" "$3") || return 1
  (cd "$W/repo" && "$SH" -c "$vars
$code" 2>&1)
}

# has / lacks NAME OUTPUT ERE
has()   { if grep -qE "$3" <<<"$2"; then ok "$1"; else bad "$1: no line matches /$3/"; printf '%s\n' "$2" | sed 's/^/     | /'; fi; }
lacks() { if grep -qE "$3" <<<"$2"; then bad "$1: a line matches /$3/"; printf '%s\n' "$2" | sed 's/^/     | /'; else ok "$1"; fi; }

# --- fixture repo: three commits; vendored and test files change alongside the app
cp -R "$ROOT/tests/fixture" "$W/repo"
# Secret-looking files are written here, not committed, so the skill's own repo holds none
printf 'API_KEY=FAKE_ENV_0123456789\n' > "$W/repo/.env"
mkdir -p "$W/repo/keys" && printf -- '-----BEGIN %s PRIVATE KEY-----\nFAKE\n' RSA > "$W/repo/keys/dev.pem"
(
  cd "$W/repo" || exit 1
  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
  git init -q && git add -f -A . && git commit -qm init
  for i in 1 2; do
    for f in Sources/App/LiveFoo.swift Sources/App/FooService.swift Pods/Lib/P.swift Tests/AppTests/LiveFooTests.swift; do
      echo "// change $i" >> "$f"
    done
    git add -f -A . && git commit -qm "change $i"
  done
) || { echo "could not build the fixture repo" >&2; exit 1; }

echo "== probes run with $SH"
echo "== detect"
out=$(probe apple "$SK/PROFILES.md" "uniq -c | sort -rn | head -8")
want=$(cd "$W/repo" && git ls-files -- '*.swift' | grep -vcE '^(Pods|\.build)/')
has   "extension count: vendored files not counted" "$out" "^ *$want swift$"

echo "== apple"
out=$(probe apple "$SK/profiles/apple/PROFILE.md" "Protocols with one conformer or none")
has   "one conformer: FooService (property and generic uses ignored)" "$out" '^FooService conformers= *1$'
lacks "one conformer: Clock has two (struct + extension)"           "$out" '^Clock '
lacks "one conformer: Pods skipped"                                   "$out" 'PodsOnly|^\./Pods'
lacks "one conformer: two conformers in one file"                    "$out" '^Theme '
lacks "imports per folder: no root row reading Pods"                  "$out" 'Alamofire'
has   "imports per folder: spaced folder"                             "$out" '^\./My App: .*SwiftUI'
has   "singletons: SKIP reads the path, not the code"                 "$out" '^\./Sources/App/Paths\.swift:'

out=$(probe apple "$SK/profiles/apple/platform.md" "'@MainActor'")
has   "main actor: a Review folder is not a view"  "$out" 'ReviewStore\.swift'
lacks "main actor: view files dropped"             "$out" 'HomeView\.swift'
has   "platform conditionals: negated and combined" "$out" 'Platform\.swift'
lacks "platform conditionals: other #if ignored"    "$out" 'Debug\.swift'

out=$(probe apple "$SK/profiles/apple/PROFILE.md" "xargs -0 cat | wc -l")
want=$(cd "$W/repo" && git ls-files -- '*.swift' | grep -vE '^(Pods|\.build)/' | tr '\n' '\0' | xargs -0 cat | wc -l)
has   "LOC: vendored code not counted" "$(head -1 <<<"$out")" "^ *$((want))$"
has   "project files found without a glob" "$out" '^\./project\.yml$'

out=$(probe apple "$SK/profiles/apple/PROFILE.md" "two or more conformers")
has   "patterns: Clock has two conformers"      "$out" '^Clock conformers= *2$'
lacks "patterns: FooService not inflated by Pods" "$out" '^FooService '
has   "patterns: two conformers in one file count twice" "$out" '^Theme conformers= *2$'

out=$(probe apple "$SK/SKILL.md" 'git log --since=')
has   "hot spots: app file ranked"  "$out" 'LiveFoo\.swift'
lacks "hot spots: no vendored file" "$out" 'Pods/'
lacks "hot spots: no test file"     "$out" 'Tests/'

out=$(probe apple "$SK/lenses/change.md" "co-change pairs")
has   "co-change: app pair found"      "$out" '3 Sources/App/FooService\.swift \| Sources/App/LiveFoo\.swift'
lacks "co-change: no vendored file"    "$out" 'Pods/'
lacks "co-change: no test file"        "$out" 'Tests/'

mig=$(block "$SK/MAP.md" "git rev-list -1 --before" | sed -e 's/<dates>/2000-01-01 2099-12-31/' -e 's/<old>/protocol /g' -e 's/<new>/final class/g')
vars=$(block "$SK/profiles/apple/PROFILE.md" "SKIP=")
out=$(cd "$W/repo" && "$SH" -c "$vars
$mig" 2>&1)
has   "migrations: counts without vendored or test files" "$out" '^2099-12-31 old= *3 new= *2$'
has   "migrations: zero before the first commit"           "$out" '^2000-01-01 old= *0 new= *0$'

echo "== pages folder"
pages=$(block "$SK/SKILL.md" 'PAGES=')
# resume DIR: run the block in DIR with a throwaway HOME, then print the folder it chose
resume() { (cd "$1" && HOME="$W/pages home" "$SH" -c "$pages
echo \"PAGES=\$PAGES\"" 2>&1); }
out=$(resume "$W/repo")
dir=$(sed -n 's/^PAGES=//p' <<<"$out")
has   "pages: folder named after the repo"       "$out" '^PAGES=.*/\.architecture-review/repo-[0-9]+$'
lacks "pages: no page yet, nothing listed"       "$out" 'open=|no matches|No such'
git -C "$W/repo" worktree add -q "$W/wt" 2>/dev/null
if [ "$(resume "$W/wt")" = "$out" ]; then ok "pages: a worktree shares the folder"; else bad "pages: a worktree got another folder"; fi
if [ "$(resume "$W/repo/Sources")" = "$out" ]; then ok "pages: a subfolder shares the folder"; else bad "pages: a subfolder got another folder"; fi
mkdir -p "$W/other/repo" "$W/plain" && git -C "$W/other/repo" init -q
if [ "$(resume "$W/other/repo")" != "$out" ]; then ok "pages: a repo with the same name gets its own"; else bad "pages: two repos share a folder"; fi
has   "pages: works outside git"                 "$(resume "$W/plain")" '^PAGES=.*/plain-[0-9]+$'
mkdir -p "$dir"
printf '<div class="act" id="act-P1"></div>\n' > "$dir/20260101-000000-full.html"
printf '<div class="act done" id="act-P1"></div><div class="act" id="act-P2"></div><div class="act" id="act-P3"></div>\n' > "$dir/20260201-000000-full.html"
has   "pages: newest first, open items counted"  "$(resume "$W/repo" | head -1)" '20260201-000000-full\.html open=2$'

echo "== links between the skill's files"
out=$(python3 - "$SK" <<'PY2'
import os, re, sys
root = sys.argv[1]
def body(f):
    return re.sub(r'^ *```.*?^ *```', '', open(f, encoding='utf8').read(), flags=re.S | re.M)
def anchors(f):
    return {re.sub(r'[^\w\- ]', '', h.lower()).replace(' ', '-') for h in re.findall(r'^#+ (.*)$', body(f), re.M)}
for d, _, files in os.walk(root):
    for f in (os.path.join(d, n) for n in files if n.endswith('.md')):
        for link in re.findall(r'\]\(([^)\s]+)\)', body(f)):
            if '://' in link: continue
            path, _, anchor = link.partition('#')
            target = os.path.normpath(os.path.join(d, path)) if path else f
            if not os.path.exists(target) or (anchor and anchor not in anchors(target)):
                print('BROKEN', os.path.relpath(f, root), link)
print('checked')
PY2
)
has   "links: checker ran"                       "$out" '^checked$'
lacks "links: every file and anchor exists"      "$out" '^BROKEN'

echo "== android"
out=$(probe android "$SK/profiles/android/PROFILE.md" "xargs -0 cat | wc -l")
has   "settings includes read without a glob" "$out" 'include\(":app"\)'

out=$(probe android "$SK/profiles/android/PROFILE.md" "Interfaces with one implementation or none")
has   "one impl: FooRepository (a provider returning it is not one)" "$out" '^FooRepository implementations= *1$'
has   "one impl: BarRepository (multi-line constructor)"  "$out" '^BarRepository implementations= *1$'
lacks "one impl: Engine has three (Kotlin + Java)"        "$out" '^Engine '
lacks "one impl: generated code skipped"                  "$out" 'Generated_Injector'
lacks "one impl: two implementations in one file"        "$out" '^Codec '

out=$(probe android "$SK/profiles/android/PROFILE.md" "Bases with two or more subclasses")
has   "patterns: Shape has two subclasses in one file (a factory returning Shape is not one)" "$out" '^Shape subclasses= *2$'

out=$(probe android "$SK/profiles/android/platform.md" "GlobalScope|runBlocking")
has   "global scope: SKIP reads the path, not the code" "$out" 'Sync\.kt:'

echo "== security"
out=$(probe apple "$SK/lenses/security.md" "Secret-shaped literals")
has   "secrets: literal found by file:line"          "$out" '^\./Sources/Sec/Secrets\.swift:1$'
lacks "secrets: no value is ever printed"            "$out" 'FAKE_'
lacks "secrets: vendored file skipped"               "$out" 'Pods/'
has   "secrets: committed .env found"                "$out" '^\.env$'
lacks "secrets: .env.example is not a secret"        "$out" 'env\.example'
has   "secrets: private key material found"          "$out" '^keys/dev\.pem$'
has   "cleartext: remote http endpoint"              "$out" '^\./Sources/Sec/Net\.swift:1$'
lacks "cleartext: localhost and namespaces dropped"  "$out" 'Local\.swift'
has   "logs: token near a log call"                  "$out" '^\./Sources/Sec/Logging\.swift:1$'
has   "crypto: weak primitive"                       "$out" '^\./Sources/Sec/Weak\.swift:1$'
has   "injection: query built by concatenation"      "$out" '^\./Sources/Sec/Query\.swift:1$'
has   "lockfiles: Package.resolved listed"           "$out" '^Package\.resolved$'
lacks "secrets: a storage key's name is not one"     "$out" 'Keys\.swift'
has   "secrets: a commented secret is still found"   "$out" '^\./Sources/Sec/OldKey\.swift:1$'

out=$(probe apple "$SK/profiles/apple/PROFILE.md" "Security: external entry points")
has   "apple security: URL entry point"              "$out" '^\./Sources/Sec/DeepLink\.swift:1$'
has   "apple security: keychain owner"               "$out" '^\./Sources/Sec/Keychain\.swift$'
has   "apple security: token in defaults"            "$out" '^\./Sources/Sec/Session\.swift:1$'
has   "apple security: ATS exception"                "$out" '^\./Sources/Sec/Info\.plist$'
lacks "apple security: doc comments dropped"        "$out" 'Keys\.swift'

out=$(probe android "$SK/profiles/android/PROFILE.md" "Security: manifest")
has   "android security: cleartext flag"             "$out" 'AndroidManifest\.xml:2$'
has   "android security: exported component"         "$out" 'AndroidManifest\.xml:3$'
has   "android security: token in preferences"       "$out" '^\./app/src/main/kotlin/Auth\.kt:1$'
has   "android security: intent extra"               "$out" '^\./app/src/main/kotlin/Auth\.kt:2$'
has   "android security: network client builder"     "$out" '^\./app/src/main/kotlin/Auth\.kt$'
lacks "android security: generated code skipped"     "$out" 'generated'

echo "== install.sh"
H="$W/home"; mkdir -p "$H/.claude"
inst() { HOME="$H" CLAUDE_CONFIG_DIR='' XDG_CONFIG_HOME='' CODEX_HOME='' sh "$ROOT/install.sh" "$@" 2>&1; }
D="$H/.claude/skills/architecture-review"

inst --agent claude --dry-run >/dev/null
if [ ! -e "$D" ]; then ok "dry run changes nothing"; else bad "dry run created $D"; fi
inst --agent claude >/dev/null
if [ -f "$D/SKILL.md" ]; then ok "copy install"; else bad "copy install: no $D/SKILL.md"; fi
has "list shows claude found" "$(inst --list)" '^claude +found'
inst --agent claude --uninstall >/dev/null
if [ ! -e "$D" ]; then ok "uninstall copy"; else bad "uninstall left $D"; fi
inst --agent claude --link >/dev/null
if [ -L "$D" ] && [ -f "$D/SKILL.md" ]; then ok "link install"; else bad "link install: $D is not a working link"; fi
inst --agent claude --uninstall >/dev/null
if [ ! -e "$D" ] && [ ! -L "$D" ]; then ok "uninstall link"; else bad "uninstall left the link $D"; fi
mkdir -p "$D"; echo mine > "$D/SKILL.md"
inst --agent claude >/dev/null
if grep -q mine "$D/SKILL.md"; then ok "foreign folder kept without --force"; else bad "foreign folder overwritten"; fi
C="$W/clone"; mkdir -p "$C"; cp -R "$ROOT/install.sh" "$ROOT/skills" "$C/"   # a copy: the guard must not be tested on the real source
HOME="$H" sh "$C/install.sh" --dir "$C/skills" --link --force >/dev/null 2>&1
if [ ! -L "$C/skills/architecture-review" ] && [ -f "$C/skills/architecture-review/SKILL.md" ]; then ok "never replaces its own source"; else bad "--dir <checkout>/skills --link --force replaced the source"; fi
HOME="$H" sh "$C/install.sh" --dir "$C/skills" --uninstall --force >/dev/null 2>&1
if [ -f "$C/skills/architecture-review/SKILL.md" ]; then ok "never uninstalls its own source"; else bad "--uninstall --force removed the source"; fi

echo "== install.sh --auto-update (stubbed uname, launchctl and crontab)"
B="$W/bin"; mkdir -p "$B"
# shellcheck disable=SC2016  # the stubs expand their own variables when they run (also below)
printf '#!/bin/sh\necho "$FAKE_OS"\n' > "$B/uname"
printf '#!/bin/sh\necho "$*" >> "%s/launchctl.log"\n' "$W" > "$B/launchctl"
# shellcheck disable=SC2016
printf '#!/bin/sh\nif [ "$1" = -l ]; then [ -f "%s/crontab" ] || exit 1; exec /bin/cat "%s/crontab"; fi\n/bin/cat > "%s/crontab.new" && mv "%s/crontab.new" "%s/crontab"\n' "$W" "$W" "$W" "$W" "$W" > "$B/crontab"
chmod +x "$B"/*
auto() { FAKE_OS=$1; shift; FAKE_OS=$FAKE_OS PATH="$B:$PATH" inst "$@"; }
rm -rf "$D"
P="$H/Library/LaunchAgents/com.github.sciasxp.architecture-review.update.plist"

has "needs --link" "$(auto Darwin --agent claude --auto-update)" 'needs --link'
auto Darwin --agent claude --link --auto-update >/dev/null
if grep -qF "<string>$ROOT</string>" "$P" 2>/dev/null; then ok "launchd: plist pulls the checkout"; else bad "launchd: no plist for $ROOT at $P"; fi
has "launchd: job loaded"        "$(command cat "$W/launchctl.log")" '^bootstrap gui/[0-9]+ '
has "launchd: --list shows it"   "$(auto Darwin --list)" '^update +on \(launchd'
auto Darwin --agent claude --uninstall >/dev/null
if [ ! -e "$P" ]; then ok "launchd: uninstall removes the plist"; else bad "launchd: plist left at $P"; fi
has "launchd: job unloaded"      "$(tail -1 "$W/launchctl.log")" '^bootout gui/[0-9]+ '

rm -f "$W/crontab"   # no crontab yet: the common first install
auto Linux --agent claude --link --auto-update >/dev/null
tab=$(command cat "$W/crontab" 2>/dev/null)
has   "cron: first schedule written"   "$tab" "^0 9 \\* \\* \\* \".*git\" -C \"$ROOT\" pull -q --ff-only # architecture-review auto-update$"
auto Linux --agent claude --link --auto-update >/dev/null   # our line is the only one
tab=$(command cat "$W/crontab" 2>/dev/null)
if [ "$(grep -c 'auto-update' <<<"$tab")" = 1 ]; then ok "cron: re-install keeps exactly one line"; else bad "cron: $(grep -c 'auto-update' <<<"$tab") lines after re-install"; fi
echo '0 1 * * * echo mine' >> "$W/crontab"
has   "cron: --list shows it"       "$(auto Linux --list)" '^update +on \(crontab\)'
auto Linux --agent claude --uninstall >/dev/null
tab=$(command cat "$W/crontab")
lacks "cron: uninstall removes the line" "$tab" 'auto-update'
has   "cron: other lines kept"           "$tab" 'echo mine'

[ "$fail" = 0 ] && echo "all passed"
exit "$fail"
