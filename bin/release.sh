#!/usr/bin/env sh
# Usage: bin/release.sh [--minor|--major]. Bumps the version, commits "chore: Release X.Y.Z" and
# pushes to main; the Release workflow on GitHub builds the APK and publishes it.
set -e
cd "$(dirname "$0")/.."
. bin/scripts/env.sh
if [ -n "$(git status --porcelain)" ]; then
    echo "The working tree has changes. Commit or stash them first."
    exit 1
fi
dart bin/scripts/build.dart --version-only "$@"
VERSION=$(sed -n 's/^version: *\([0-9.]*\)+.*/\1/p' pubspec.yaml)
git add pubspec.yaml lib/version.dart
git commit -q -m "chore: Release $VERSION"
git push -q
echo "== Pushed $VERSION. GitHub is building it: $(git remote get-url origin | sed 's/\.git$//')/actions"
