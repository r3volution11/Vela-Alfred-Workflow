#!/bin/zsh
# Builds Vela.alfredworkflow, the Alfred workflow, from this repository,
# and build/gallery, what goes to the Alfred Gallery.
#
#   scripts/build.sh                    # build/Vela.alfredworkflow and build/gallery
#   scripts/build.sh --output <file>    # the workflow somewhere else
#   scripts/build.sh --skip-tests
#   scripts/build.sh --release          # for a release: stricter (below)
#
# First it checks the workflow: info.plist is a valid property list with a
# version like 1.0.0 and a readme, scripts/vela.js compiles (osacompile -l
# JavaScript), and the tests pass (node --test test/*.test.mjs
# scripts/*.test.mjs, which never talk to Vela). If one fails, nothing is
# built. Every image the readme shows must be in images/: a release build
# (--release) stops when one isn't, any other build only warns, so the
# workflow builds before the screenshots are taken. --release also needs
# CHANGELOG.md's section for the version, with its date
# (scripts/release-notes.sh).
#
# The workflow it zips has info.plist (as Alfred writes it, XML), icon.png,
# icons/*.png, images/* and scripts/vela.js, and nothing else. Its version
# is info.plist's own "version", and its "readme" is the About Alfred
# shows. Every file gets the same date and permissions, so the same sources
# make the same file.
#
# build/gallery is exactly what goes in workflows/r3volution11/vela/ of
# alfredapp/gallery-edits: readme.md (info.plist's readme), icon.png
# (256 x 256) and images/. README.md, "Alfred Gallery", says when it's
# needed.
#
# The release workflow (.github/workflows/release.yml) runs it with
# --release for a v* tag and attaches the workflow to the GitHub release.
# Vela's scripts/update-alfred-workflow.sh --local runs it with --output to
# bundle a build of this checkout in Vela.
#
# Options:
#   --output <file>   Where to write the workflow (default: build/Vela.alfredworkflow).
#   --skip-tests      Don't run the tests (the other checks still run).
#   --release         Stop if an image the readme shows isn't in images/, or
#                     CHANGELOG.md has no dated section for the version.
set -euo pipefail
invoked_from=$PWD
cd "${0:A:h}/.."

output=build/Vela.alfredworkflow
gallery=build/gallery
run_tests=1
release=0
while (( $# )); do
  case "$1" in
    --output)
      [[ $# -ge 2 && -n "$2" ]] || { print -u2 -r -- "--output needs a file."; exit 2; }
      output="$2"
      [[ "$output" == /* ]] || output="$invoked_from/$output"
      shift ;;
    --skip-tests) run_tests=0 ;;
    --release) release=1 ;;
    -h|--help) sed -n '2,40p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) print -u2 -r -- "Unknown option: $1"; exit 2 ;;
  esac
  shift
done
fail() { print -P "%F{red}error:%f $1" >&2; exit 1; }
warn() {
  print -P "%F{yellow}warning:%f $1" >&2
  # An annotation on the run's summary page, on GitHub.
  [[ -z "${GITHUB_ACTIONS:-}" ]] || print -r -- "::warning file=info.plist::$1"
}
output=${output:a}

# ---------------------------------------------------------------- checks
plutil -lint -s info.plist || fail "info.plist isn't a valid property list (above)."
version=$(plutil -extract version raw info.plist 2>/dev/null) || fail "info.plist has no version."
[[ "$version" =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]] || fail "info.plist's version is \"$version\", not a version like 1.0.0."
readme=$(plutil -extract readme raw info.plist 2>/dev/null) || fail "info.plist has no readme (the workflow's About)."
[[ -n "${readme//[[:space:]]/}" ]] || fail "info.plist's readme (the workflow's About) is empty."
if (( release )); then
  scripts/release-notes.sh "$version" >/dev/null || fail "A release needs its notes in CHANGELOG.md (above)."
fi

# Every image the readme shows, as ![…](path) or <img src="path">: local
# ones must be in images/, which goes in the workflow and the Gallery.
images=(${(f)"$(print -r -- "$readme" \
  | grep -oE '!\[[^]]*\]\([^)[:space:]]+|<img[^>]* src="[^"]+"' \
  | sed -E 's/^!\[[^]]*\]\(//; s/^<img[^>]* src="//; s/"$//' \
  | grep -vE '^[a-z]+:' | LC_ALL=C sort -u || true)"})
missing=()
for image in $images; do
  [[ "$image" == images/* && "$image" != *..* ]] || fail "info.plist's readme shows $image: put it in images/, and show it as images/<name>."
  [[ -f "$image" ]] || missing+=("$image")
done
if (( ${#missing} )); then
  message="info.plist's readme shows ${(j:, :)missing}, not in images/ yet."
  (( release )) && fail "$message A release needs every image its About shows."
  warn "$message Alfred's About and the Gallery would show them as missing; a release build (--release) stops here."
fi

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
# The images: the files in images/, without hidden ones such as .DS_Store.
image_files=(images/*(N.))
staging="$work/Vela"
mkdir -p "$staging/scripts" "$staging/icons"
cp info.plist icon.png "$staging/"
cp scripts/vela.js "$staging/scripts/"
cp icons/*.png "$staging/icons/"
if (( ${#image_files} )); then
  mkdir -p "$staging/images"
  cp $image_files "$staging/images/"
fi
# As Alfred writes it: XML, without the comment at the top.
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

# ---------------------------------------------------------------- the Gallery
rm -rf "$gallery"
mkdir -p "$gallery"
print -r -- "$readme" > "$gallery/readme.md"
sips -z 256 256 icon.png --out "$gallery/icon.png" >/dev/null || fail "sips couldn't make the Gallery's 256 x 256 icon.png."
if (( ${#image_files} )); then
  mkdir -p "$gallery/images"
  cp $image_files "$gallery/images/"
fi
count="${#image_files} image"
(( ${#image_files} == 1 )) || count+="s"
print "    $gallery: readme.md, icon.png (256 x 256) and $count, for workflows/r3volution11/vela/"
