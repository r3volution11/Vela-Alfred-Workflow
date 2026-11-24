#!/bin/zsh
# Builds Vela.alfredworkflow, the Alfred workflow, from this repository.
#
#   scripts/build.sh                    # build/Vela.alfredworkflow
#   scripts/build.sh --output <file>    # somewhere else
#   scripts/build.sh --skip-tests
#
# First it checks the workflow: info.plist is a valid property list with a
# version like 1.0.0, scripts/vela.js compiles (osacompile -l JavaScript),
# and the tests pass (node --test test/*.test.mjs scripts/*.test.mjs, which
# never talk to Vela). If one fails, nothing is built.
#
# The workflow it zips has info.plist (as Alfred writes it, XML), icon.png,
# icons/*.png and scripts/vela.js, and nothing else. Its version is
# info.plist's own "version"; "readme", which Alfred shows as the
# workflow's About, is README.md from its first "##" heading to the "end of
# the workflow's About" marker. Every file gets the same date and
# permissions, so the same sources make the same file.
#
# The release workflow (.github/workflows/release.yml) runs it for a v*
# tag and attaches the result to the GitHub release. Vela's
# scripts/update-alfred-workflow.sh --local runs it with --output to bundle
# a build of this checkout in Vela.
#
# Options:
#   --output <file>   Where to write it (default: build/Vela.alfredworkflow).
#   --skip-tests      Don't run the tests (the other checks still run).
set -euo pipefail
invoked_from=$PWD
cd "${0:A:h}/.."

output=build/Vela.alfredworkflow
run_tests=1
while (( $# )); do
  case "$1" in
    --output)
      [[ $# -ge 2 && -n "$2" ]] || { print -u2 -r -- "--output needs a file."; exit 2; }
      output="$2"
      [[ "$output" == /* ]] || output="$invoked_from/$output"
      shift ;;
    --skip-tests) run_tests=0 ;;
    -h|--help) sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) print -u2 -r -- "Unknown option: $1"; exit 2 ;;
  esac
  shift
done
fail() { print -P "%F{red}error:%f $1" >&2; exit 1; }
output=${output:a}

# ---------------------------------------------------------------- checks
plutil -lint -s info.plist || fail "info.plist isn't a valid property list (above)."
version=$(plutil -extract version raw info.plist 2>/dev/null) || fail "info.plist has no version."
[[ "$version" =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]] || fail "info.plist's version is \"$version\", not a version like 1.0.0."
work=$(mktemp -d -t vela-alfred)
trap 'rm -rf "$work"' EXIT
osacompile -l JavaScript -o "$work/vela.scpt" scripts/vela.js \
  || fail "scripts/vela.js doesn't compile (above)."
if (( run_tests )); then
  command -v node >/dev/null || fail "The tests need Node.js 20 or later (brew install node), or pass --skip-tests."
  print "    Testing the workflow…"
  node --test test/*.test.mjs scripts/*.test.mjs > "$work/test.log" 2>&1 || {
    # Each failed test, with its error.
    awk '/not ok/ { print; next } /^ +error:/ { show = 1 } /^ +(code|stack|expected|actual|operator|name|failureType):/ { show = 0 } show' \
      "$work/test.log" | head -60 >&2
    fail "The workflow's tests failed (node --test test/*.test.mjs scripts/*.test.mjs)."
  }
  print "    $(grep -E '^# pass' "$work/test.log" | sed 's/^# pass /passed: /') tests"
  if grep -q "no Vela.sdef on this Mac" "$work/test.log"; then
    print "    (No Vela.sdef on this Mac, so the terms weren't checked against Vela's dictionary: see README.md.)"
  fi
fi

# ---------------------------------------------------------------- the workflow
staging="$work/Vela"
mkdir -p "$staging/scripts" "$staging/icons"
cp info.plist icon.png "$staging/"
cp scripts/vela.js "$staging/scripts/"
cp icons/*.png "$staging/icons/"

# The About Alfred shows: README.md from its first "##" heading to the marker.
about=$(awk '/end of the workflow.s About/ { exit } /^## / { started = 1 } started' README.md)
[[ -n "$about" ]] || fail "README.md has no \"##\" section before its \"end of the workflow's About\" marker."
plutil -replace readme -string "$about" "$staging/info.plist"
plutil -convert xml1 "$staging/info.plist"

# Same date and permissions on every file, and a sorted list, so the same
# sources make the same zip, whoever builds it.
find "$staging" -type d -exec chmod 755 {} +
find "$staging" -type f -exec chmod 644 {} +
find "$staging" -exec touch -h -t 202601010000 {} +
mkdir -p "${output:h}"
rm -f "$output"
(cd "$staging" && find . -mindepth 1 | LC_ALL=C sort | sed 's|^\./||' | zip -q -X -@ "$output")

print "    ${output#$PWD/} (version $version, $(stat -f %z "$output") bytes)"
print "    sha256 $(shasum -a 256 "$output" | cut -d' ' -f1)"
