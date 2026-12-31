# Releasing

Release when there is something worth having: bug fixes soon, small
improvements collected. Versions are `v2.4.6c-mod.1`, `.2` and so on.

1. While working, describe each change a player notices in
   `Talented/CHANGES.md`, under a `## Unreleased` heading above the last
   release. Commit it with the change.
2. Try the changes in the game.
3. Run `sh tools/release.sh`. It runs the tests, sets the version, commits, tags
   and writes the ZIP and the changelog to `dist/`.
4. Publish on GitHub:

       git push --follow-tags origin main
       gh release create VERSION dist/Talented-VERSION.zip \
           --title VERSION --notes-file dist/changelog-VERSION.txt

5. On Warperia, open the addon, upload the ZIP and paste the changelog.
