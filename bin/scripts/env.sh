#!/usr/bin/env sh
# Puts Flutter on PATH when it is missing. Other scripts load it with ". bin/scripts/env.sh".
if ! command -v flutter >/dev/null 2>&1; then
    for d in "$FLUTTER_ROOT/bin" /opt/flutter/bin "$HOME/flutter/bin" "$HOME/development/flutter/bin" "$HOME/snap/flutter/common/flutter/bin"; do
        if [ -x "$d/flutter" ]; then
            PATH="$d:$PATH"
            export PATH
            break
        fi
    done
fi
if ! command -v flutter >/dev/null 2>&1; then
    echo "Flutter not found. Install it or set FLUTTER_ROOT."
    exit 1
fi
