#!/bin/sh
# Windows build of the asciijump client, x64 and ARM64, in MSYS2 (UCRT64
# and CLANGARM64, with clang): against S-Lang 2.3.3, built from the same
# pinned tarball as asciiverse/build.sh with its own Windows makefile
# (mkmake WIN32 MINGW32, static), which draws in the Windows console;
# asciiverse/win-compat.h for the POSIX calls MinGW lacks. The server,
# aj-server, is not built: it waits on poll() over a socket and stdin.
# Leaves stage-win/: asciijump.exe with gfx\ and hills\ beside it, where
# main.c looks on Windows; the release workflow zips it.
set -eu
cd "$(dirname "$0")/.."
SLANG=slang-2.3.3
SLANG_SHA256=f9145054ae131973c61208ea82486d5dd10e3c5cdad23b7c4a0617743c8f5a18
CC="${CC:-clang}"
work=$PWD/build/slang-win
if [ ! -f "$work/$SLANG/src/gw32objs/libslang.a" ]; then
  rm -rf "$work" && mkdir -p "$work"
  curl -sfL --retry 8 --retry-delay 15 --retry-all-errors \
    "https://www.jedsoft.org/releases/slang/$SLANG.tar.bz2" -o "$work/$SLANG.tar.bz2"
  echo "$SLANG_SHA256  $work/$SLANG.tar.bz2" | sha256sum -c - >/dev/null
  tar xjf "$work/$SLANG.tar.bz2" -C "$work"
  (cd "$work/$SLANG" &&
    cp src/slconfig.h src/config.h &&
    $CC -w -include unistd.h -include stdlib.h -DSLANG_DLL=0 -Isrc \
      src/mkfiles/mkmake.c src/slprepr.c -o mkmake.exe &&
    ./mkmake.exe WIN32 MINGW32 < src/mkfiles/makefile.all > src/Makefile &&
    make -C src CC="$CC" WFLAGS=-w >/dev/null)
fi
sl=$(cygpath -m "$work/$SLANG/src"); hw=$(cygpath -m "$PWD/asciiverse")
rm -rf stage-win && mkdir -p stage-win
# the game's config.h is configure's; all the code takes from it is where
# slang.h is, and without one of its own S-Lang's config.h would answer
mkdir -p build/aj-win
echo '#define HAVE_SLANG_H 1' > build/aj-win/config.h
$CC -std=gnu11 -O2 -w -I"$hw/win" -include "$hw/win-compat.h" -Ibuild/aj-win -Iinclude -I"$sl" \
  -DVERSION='"1.0.2beta"' -DPACKAGE='"asciijump"' -DDATADIR='"."' -DVARDIR='"."' \
  -o stage-win/asciijump.exe \
  scr*.c cmdline.c wsys.c frame.c skier.c hill.c skin.c matrix.c intro.c main.c \
  slang.c client.c cup.c xfnc.c \
  "$sl/gw32objs/libslang.a" -static -lws2_32 -lm
strip stage-win/asciijump.exe
cp -R gfx hills stage-win/
cp README COPYING PATCHES.md stage-win/
