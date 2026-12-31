#!/bin/sh
# Prepares a release from the "## Unreleased" section of Talented/CHANGES.md:
# sets the version, commits, tags and builds the files in dist/. Nothing is pushed.
#
#   sh tools/release.sh
set -eu
cd "$(dirname "$0")/.."

toc=Talented/Talented.toc
changes=Talented/CHANGES.md
base=v2.4.6c-mod

die() { echo "release: $*" >&2; exit 1; }

[ -z "$(git status --porcelain)" ] || die "commit or remove your changes first"

# the text below "## Unreleased", up to the next release
notes=$(awk '/^## /{on = ($0 == "## Unreleased"); next} on' "$changes" | sed '/./,$!d')
[ -n "$notes" ] || die "no entries under '## Unreleased' in $changes"

# one more than the highest release so far
last=$(git tag --list "$base.*" | sed "s/^$base\.//" | sort -n | tail -1)
version=$base.$((${last:-0} + 1))

(cd Talented && lua5.1 tests/run.lua) || die "the tests fail"

sed -i "s/^## Version: [^\r]*/## Version: $version/" "$toc"
sed -i "s/^## Unreleased\$/## $version ($(date +%F))/" "$changes"
git commit -qm "Release $version" "$toc" "$changes"
git tag -a "$version" -m "Release $version"

mkdir -p dist
zip=dist/Talented-$version.zip
rm -f "$zip"
git archive --format=zip -o "$zip" "$version" Talented \
	':(exclude)Talented/tests' ':(exclude)Talented/GLOSSARY.md'
printf '%s\n' "$notes" > "dist/changelog-$version.txt"

echo
echo "Ready: $zip and dist/changelog-$version.txt"
echo "Publishing is described in RELEASING.md."
