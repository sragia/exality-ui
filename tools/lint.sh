#!/usr/bin/env bash
# Syntax errors and accidental global writes (taint risk). Libs and ExalityFrames are excluded.
# Needs luacheck for Lua 5.1: luarocks --lua-dir="$(brew --prefix luajit)" --lua-version=5.1 --local install luacheck
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LUACHECK="${LUACHECK:-$HOME/.luarocks/bin/luacheck}"
cd "$ROOT" && "$LUACHECK" ExalityUI --exclude-files 'ExalityUI/Libs/**' 'ExalityUI/ExalityFrames/**' \
    --std lua51 --only 0 111 112 121 122 --formatter plain "$@"
