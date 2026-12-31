#!/bin/bash
# tsmux's tests against a native .mpy on a stock Unix port: the canned stream
# muxed to TS and HLS, ffmpeg decoding each part, and the example.
# MICROPYTHON is the port and NATMOD_RUN the folder holding tsmux.mpy; the
# release workflow sets both. The native file publishes no C function table.
set -euo pipefail
if ! command -v ffmpeg >/dev/null; then
    sudo apt-get update -qq && sudo apt-get install -y -qq ffmpeg
fi
export MICROPYPATH="$NATMOD_RUN"
"$MICROPYTHON" -c "import tsmux; assert tsmux._standalone and not hasattr(tsmux, '_api')"
"$MICROPYTHON" tests/test_tsmux.py --out "$NATMOD_RUN/out"
python3 tests/check_tsmux_ffmpeg.py "$NATMOD_RUN/out"
"$MICROPYTHON" examples/tsmux_canned.py
