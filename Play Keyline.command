#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ ! -x .build/Keyline.app/Contents/MacOS/Keyline ]] || [[ -n "$(find Sources -name '*.swift' -newer .build/Keyline.app/Contents/MacOS/Keyline -print -quit)" ]]; then
    scripts/build-mac.sh
fi
open .build/Keyline.app
