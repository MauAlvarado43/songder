#!/usr/bin/env sh
# Usage: bin/run.sh [flutter run options]. Runs the app on the connected phone or emulator.
set -e
cd "$(dirname "$0")/.."
. bin/scripts/env.sh
flutter run "$@"
