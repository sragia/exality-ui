# Offline checks

- `tools/lint.sh` – luacheck for syntax errors and global writes.
- `tools/wowless/run.sh [product] [savedvariables.lua] [-v]` – loads ExalityUI in
  [wowless](https://github.com/wowless/wowless) (expected at `../wowless`, override with `WOWLESS_DIR`),
  opens the options and walks every module, item and tab, then toggles edit mode. Prints errors from
  ExalityUI files; `-v` also shows errors from Blizzard code/Libs. Only `wow` (live retail) works,
  `wowf` (Forever) fails inside wowless itself.

Building wowless (macOS): `brew install cmake ninja pkg-config autoconf automake libtool`, then in the
wowless checkout `git submodule update --init --depth 1 && cmake --preset default &&
cmake --build --preset default --target wowless_wow wow`.

wowless is a simulator: missing APIs, no units, no secrets. Passing it means the code loads and the options
build, not that it works in game.

`FontCheck.lua` is loaded first and reports `SetText` on a FontString created without a font or template (the client errors with "Font not set"; wowless itself does not).
