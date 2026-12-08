#!/bin/sh
# Installs the architecture-review skill into AI coding agents.
#
#   curl -fsSL https://raw.githubusercontent.com/sciasxp/architecture-review-skill/main/install.sh | sh
#   ./install.sh --agent claude,codex
#
# Run with --help for every option. POSIX sh; needs curl and tar only for the
# one-line form (a local checkout copies files directly).
set -eu

REPO="sciasxp/architecture-review-skill"
SKILL="architecture-review"
REF="main"
MARK=".installed-by-installer"

AGENTS_ALL="claude codex pi opencode gemini hermes"

usage() {
  cat <<EOF
Install the $SKILL skill into AI coding agents.

Usage: install.sh [options]

Options:
  -a, --agent LIST   Comma-separated agents: claude, codex, pi, opencode,
                     gemini, hermes, agents (shared ~/.agents/skills).
                     Default: every agent found on this machine.
      --all          Every agent in the list above except "agents".
  -d, --dir PATH     Also install into PATH/$SKILL (any agent with a skills
                     folder; repeatable).
      --link         Symlink to this checkout instead of copying (updates with
                     git pull). Needs a local checkout.
  -f, --force        Replace a $SKILL folder this installer did not create.
      --uninstall    Remove the skill from the selected agents.
  -n, --dry-run      Show what would happen; change nothing.
      --list         Show each agent's skills folder and whether it is found.
      --ref REF      Branch or tag to download when not run from a checkout
                     (default: $REF).
  -h, --help         This help.

Skills folders:
  claude    \${CLAUDE_CONFIG_DIR:-~/.claude}/skills
  codex     \${CODEX_HOME:-~/.codex}/skills
  pi        ~/.pi/agent/skills
  opencode  \${XDG_CONFIG_HOME:-~/.config}/opencode/skills
  gemini    ~/.gemini/skills
  hermes    ~/.hermes/skills
  agents    ~/.agents/skills (read by several agents; never picked automatically,
            so a tool that reads it and its own folder does not see two copies)
EOF
}

say() { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

# agent_dir NAME -> skills folder (empty if unknown)
agent_dir() {
  case $1 in
    claude)   printf '%s' "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills" ;;
    codex)    printf '%s' "${CODEX_HOME:-$HOME/.codex}/skills" ;;
    pi)       printf '%s' "$HOME/.pi/agent/skills" ;;
    opencode) printf '%s' "${XDG_CONFIG_HOME:-$HOME/.config}/opencode/skills" ;;
    gemini)   printf '%s' "$HOME/.gemini/skills" ;;
    hermes)   printf '%s' "$HOME/.hermes/skills" ;;
    agents)   printf '%s' "$HOME/.agents/skills" ;;
    *)        printf '' ;;
  esac
}

# agent_found NAME: the agent's config folder exists, or its command is on PATH
agent_found() {
  _d=$(agent_dir "$1")
  [ -d "$(dirname "$_d")" ] && return 0
  case $1 in
    pi|claude|codex|opencode|gemini) command -v "$1" >/dev/null 2>&1 ;;
    *) return 1 ;;
  esac
}

AGENTS=""
DIRS=""
LINK=0
FORCE=0
UNINSTALL=0
DRY=0
LIST=0

while [ $# -gt 0 ]; do
  case $1 in
    -a|--agent)   [ $# -ge 2 ] || die "$1 needs a value"; AGENTS="$AGENTS $(printf '%s' "$2" | tr ',' ' ')"; shift ;;
    --agent=*)    AGENTS="$AGENTS $(printf '%s' "${1#*=}" | tr ',' ' ')" ;;
    --all)        AGENTS="$AGENTS $AGENTS_ALL" ;;
    -d|--dir)     [ $# -ge 2 ] || die "$1 needs a value"; DIRS="$DIRS
$2"; shift ;;
    --dir=*)      DIRS="$DIRS
${1#*=}" ;;
    --link)       LINK=1 ;;
    -f|--force)   FORCE=1 ;;
    --uninstall)  UNINSTALL=1 ;;
    -n|--dry-run) DRY=1 ;;
    --list)       LIST=1 ;;
    --ref)        [ $# -ge 2 ] || die "$1 needs a value"; REF=$2; shift ;;
    --ref=*)      REF=${1#*=} ;;
    -h|--help)    usage; exit 0 ;;
    *)            usage >&2; die "unknown option: $1" ;;
  esac
  shift
done

[ -n "${HOME:-}" ] || die "HOME is not set"

if [ "$LIST" = 1 ]; then
  for a in $AGENTS_ALL agents; do
    if agent_found "$a"; then s="found    "; else s="not found"; fi
    printf '%-9s %s  %s\n' "$a" "$s" "$(agent_dir "$a")"
  done
  exit 0
fi

# Validate and de-duplicate the agent list.
SEL=""
for a in $AGENTS; do
  [ -n "$(agent_dir "$a")" ] || die "unknown agent: $a (known: $AGENTS_ALL agents)"
  case " $SEL " in *" $a "*) ;; *) SEL="$SEL $a" ;; esac
done

# No agent named: take every one found on this machine.
if [ -z "$SEL" ] && [ -z "$DIRS" ]; then
  for a in $AGENTS_ALL; do
    agent_found "$a" && SEL="$SEL $a"
  done
  [ -n "$SEL" ] || die "no agent found; name one with --agent (see --list) or a folder with --dir"
fi

# Targets: "label<TAB>skills-folder", one per line.
TARGETS=""
for a in $SEL; do
  TARGETS="$TARGETS$a	$(agent_dir "$a")
"
done
OLDIFS=$IFS
IFS='
'
for d in $DIRS; do
  [ -n "$d" ] && TARGETS="$TARGETS$d	$d
"
done
IFS=$OLDIFS

# Source: a local checkout when run from a file, else a downloaded tarball.
SRC=""
TMP=""
cleanup() { [ -z "$TMP" ] || rm -rf "$TMP"; }
trap cleanup EXIT INT TERM

if [ -f "$0" ]; then
  here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
  [ -f "$here/skills/$SKILL/SKILL.md" ] && SRC="$here/skills/$SKILL"
fi

if [ "$UNINSTALL" != 1 ] && [ -z "$SRC" ]; then
  [ "$LINK" = 0 ] || die "--link needs a local checkout (clone the repo and run ./install.sh)"
  command -v curl >/dev/null 2>&1 || die "curl is required to download the skill"
  command -v tar >/dev/null 2>&1 || die "tar is required to unpack the skill"
  TMP=$(mktemp -d "${TMPDIR:-/tmp}/$SKILL.XXXXXX")
  say "Downloading $REPO@$REF"
  curl -fsSL "https://codeload.github.com/$REPO/tar.gz/$REF" -o "$TMP/src.tgz" \
    || die "download failed (check the ref and your connection)"
  mkdir "$TMP/src"
  tar -xzf "$TMP/src.tgz" -C "$TMP/src" || die "could not unpack the download"
  for c in "$TMP"/src/*/skills/"$SKILL"; do
    [ -f "$c/SKILL.md" ] && SRC=$c
  done
  [ -n "$SRC" ] || die "skills/$SKILL/SKILL.md not found in $REPO@$REF"
fi

# is_ours DEST: this installer created it (marker file, or a link to our checkout)
is_ours() {
  if [ -L "$1" ]; then
    [ -n "$SRC" ] && [ "$(readlink "$1")" = "$SRC" ]
  else
    [ -f "$1/$MARK" ]
  fi
}

FAILED=0
DONE=0

do_one() {
  label=$1; dir=$2; dest=$dir/$SKILL

  if [ -e "$dest" ] || [ -L "$dest" ]; then
    if ! is_ours "$dest" && [ "$FORCE" != 1 ]; then
      warn "$label: $dest exists and was not created by this installer; skipped (use --force to replace it)"
      FAILED=$((FAILED + 1))
      return
    fi
  elif [ "$UNINSTALL" = 1 ]; then
    say "$label: not installed ($dest)"
    return
  fi

  if [ "$UNINSTALL" = 1 ]; then
    if [ "$DRY" = 1 ]; then say "$label: would remove $dest"; return; fi
    rm -rf "$dest"
    say "$label: removed $dest"
    DONE=$((DONE + 1))
    return
  fi

  if [ "$LINK" = 1 ]; then how="link -> $SRC"; else how="copy"; fi
  if [ "$DRY" = 1 ]; then say "$label: would install $dest ($how)"; return; fi

  mkdir -p "$dir"
  stage=$dir/.$SKILL.new.$$
  rm -rf "$stage"
  if [ "$LINK" = 1 ]; then
    ln -s "$SRC" "$stage"
  else
    cp -R "$SRC" "$stage"
    find "$stage" -name .DS_Store -exec rm -f {} + 2>/dev/null || true
    printf 'installed from https://github.com/%s\n' "$REPO" > "$stage/$MARK"
  fi
  rm -rf "$dest"
  mv "$stage" "$dest"
  say "$label: installed $dest ($how)"
  DONE=$((DONE + 1))
}

OLDIFS=$IFS
IFS='
'
for t in $TARGETS; do
  [ -n "$t" ] || continue
  IFS=$OLDIFS
  label=${t%%	*}
  dir=${t#*	}
  do_one "$label" "$dir"
  IFS='
'
done
IFS=$OLDIFS

if [ "$FAILED" -gt 0 ]; then
  die "$FAILED target(s) skipped; nothing was overwritten there"
fi
if [ "$DRY" != 1 ] && [ "$UNINSTALL" != 1 ] && [ "$DONE" -gt 0 ]; then
  say "Restart the agent, then ask for the skill by name: $SKILL"
fi
