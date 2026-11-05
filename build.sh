#!/bin/sh
# Full build: HTML (twice, so it can show the final exe size) + EXE
cd "$(dirname "$0")"
node build.mjs >/dev/null && win/build.sh && node build.mjs && ls -l dist/inleed.html dist/inleed.exe
