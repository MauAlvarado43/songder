#!/usr/bin/env sh
# Usage: bin/setup.sh. Fetches dependencies and checks the environment.
set -e
cd "$(dirname "$0")/.."
. bin/scripts/env.sh
flutter --version
flutter pub get
echo "Done."
