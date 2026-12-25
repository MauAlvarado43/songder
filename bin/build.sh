#!/usr/bin/env sh
# Usage: bin/build.sh [apk|bundle] [--minor|--major|--keep]. Bumps the version, builds and copies to dist/.
set -e
cd "$(dirname "$0")/.."
. bin/scripts/env.sh
dart bin/scripts/build.dart "$@"
