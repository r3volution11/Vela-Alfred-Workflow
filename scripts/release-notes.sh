#!/bin/zsh
# Prints CHANGELOG.md's section for a version, without its heading: the
# GitHub release's notes (.github/workflows/release.yml), and the list of
# changes for the Alfred Gallery's "Update Existing Workflow" issue.
#
#   scripts/release-notes.sh 1.1.0
#
# The section's heading must be "## 1.1.0 - <date>", as 2026-11-23: one
# still dated "Unreleased", or empty, fails, so a release can't go out
# without its notes. scripts/build.sh --release runs it for info.plist's
# version.
set -euo pipefail
cd "${0:A:h}/.."
fail() { print -P "%F{red}error:%f $1" >&2; exit 1; }

version=${1:-}
[[ "$version" =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]] || fail "Give a version like 1.1.0 (scripts/release-notes.sh <version>)."
[[ -f CHANGELOG.md ]] || fail "There's no CHANGELOG.md."

heading=$(awk -v version="$version" 'index($0, "## " version) == 1 { rest = substr($0, length(version) + 4); if (rest == "" || rest ~ /^ /) { print; exit } }' CHANGELOG.md)
[[ -n "$heading" ]] || fail "CHANGELOG.md has no section for $version: add \"## $version - $(date +%F)\" with its changes."
[[ "$heading" =~ ' - [0-9]{4}-[0-9]{2}-[0-9]{2}$' ]] \
  || fail "CHANGELOG.md's \"$heading\" needs the release's date, as \"## $version - $(date +%F)\"."

# The section, from after its heading to the next "## ", without the blank
# lines around it.
notes=$(awk -v heading="$heading" '
  $0 == heading { found = 1; next }
  found && /^## / { exit }
  found && !started && /^[[:space:]]*$/ { next }
  found { started = 1; print }
' CHANGELOG.md)
[[ -n "${notes//[[:space:]]/}" ]] || fail "CHANGELOG.md's section for $version is empty."
print -r -- "$notes"
