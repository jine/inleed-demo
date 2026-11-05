#!/bin/sh
# Build dist/inleed.exe. Run `node build.mjs` first (writes data.h + blob.h).
# Deliberately conventional so antivirus ML heuristics don't flag it: 64-bit, standard CRT/WinMain,
# ASLR + DEP + relocations on, version info + manifest, no packing or runtime unpacking.
cd "$(dirname "$0")"
x86_64-w64-mingw32-windres app.rc -O coff -o app.res || exit 1
x86_64-w64-mingw32-gcc -Os -s -mwindows -ffunction-sections -Wl,--gc-sections -Wl,--dynamicbase -Wl,--nxcompat -Wl,--high-entropy-va $EXTRA \
  -o ../dist/inleed.exe main.c app.res -lopengl32 -lgdi32 -lwinmm -luser32 -lkernel32
