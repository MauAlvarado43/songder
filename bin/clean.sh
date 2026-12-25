#!/usr/bin/env sh
# Usage: bin/clean.sh. Removes build output; dist/ is kept.
set -e
cd "$(dirname "$0")/.."
. bin/scripts/env.sh
flutter clean
echo "Clean. dist/ was kept."
