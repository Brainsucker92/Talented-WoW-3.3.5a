#!/bin/sh
# Prepares a release from the "## Unreleased" section of Talented/CHANGES.md:
# sets the version, commits, tags and builds the files in dist/. Nothing is pushed.
#
#   sh tools/release.sh           the next small version, v2.5.1 after v2.5.0
#   sh tools/release.sh v2.6.0    this version
set -eu
cd "$(dirname "$0")/.."

toc=Talented/Talented.toc
changes=Talented/CHANGES.md

die() { echo "release: $*" >&2; exit 1; }

[ -z "$(git status --porcelain)" ] || die "commit or remove your changes first"

# the text below "## Unreleased", up to the next release
notes=$(awk '/^## /{on = ($0 == "## Unreleased"); next} on' "$changes" | sed '/./,$!d')
[ -n "$notes" ] || die "no entries under '## Unreleased' in $changes"

last=$(git tag --list | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1)
version=${1:-}
if [ -z "$version" ]; then
	[ -n "$last" ] || die "name the version, there is none to count on from"
	version=${last%.*}.$((${last##*.} + 1))
fi
echo "$version" | grep -qE '^v[0-9]+\.[0-9]+\.[0-9]+$' || die "$version is not a version like v2.5.0"
[ "$version" != "$last" ] && [ "$(printf '%s\n' "$last" "$version" | sort -V | tail -1)" = "$version" ] ||
	die "$version is not newer than $last"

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
