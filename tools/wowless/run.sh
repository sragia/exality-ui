#!/usr/bin/env bash
# Headless smoke test: loads ExalityUI in wowless, opens options and walks every module/item/tab.
# Usage: tools/wowless/run.sh [product=wow] [savedvariables.lua]
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WOWLESS_DIR="${WOWLESS_DIR:-$ROOT/../wowless}"
[[ -d "$WOWLESS_DIR" ]] || WOWLESS_DIR="$HOME/projects/WoW/wowless"
PRODUCT="${1:-wow}"
SV="${2:-}"
STAGE="$(mktemp -d "${TMPDIR:-/tmp}/exui-wowless.XXXXXX")"
LOG="$STAGE/wowless-$PRODUCT.log"

mkdir -p "$STAGE/ExalityUI"
for entry in "$ROOT"/ExalityUI/*; do
    name="$(basename "$entry")"
    [[ "$name" == "ExalityUI.toc" ]] || ln -s "$entry" "$STAGE/ExalityUI/$name"
done
ln -s "$ROOT/tools/wowless/Smoke.lua" "$STAGE/ExalityUI/__Smoke.lua"
ln -s "$ROOT/tools/wowless/FontCheck.lua" "$STAGE/ExalityUI/__FontCheck.lua"
awk 'done || /^[[:space:]]*(#|$)/ { print; next } { print "__FontCheck.lua"; print; done = 1 } END { print "__Smoke.lua" }' \
    "$ROOT/ExalityUI/ExalityUI.toc" > "$STAGE/ExalityUI/ExalityUI.toc"

SVDIR="$WOWLESS_DIR/out/$PRODUCT/SavedVariables"
mkdir -p "$SVDIR"
rm -f "$SVDIR/ExalityUI.lua"
[[ -n "$SV" ]] && cp "$SV" "$SVDIR/ExalityUI.lua"

cd "$WOWLESS_DIR" || exit 1
"./build/wowless_$PRODUCT" run -p "$PRODUCT" -a "$STAGE/ExalityUI" -e 100000 -s "${WOWLESS_SCRIPTS:-update,combat,slashcmds}" > "$LOG" 2>&1
code=$?

# Errors whose first stack frame is outside ExalityUI are usually wowless gaps; show ours.
python3 - "$LOG" "$@" <<'PY'
import re, sys, collections
text = open(sys.argv[1], errors='replace').read()
blocks = re.split(r'\n(?=\[\d+\.\d+\] )', text)
# Known wowless gaps, not addon bugs.
noise = [r'LibSharedMedia-3.0: Attempt to register an invalid', r"attempt to call method 'SetSize' \(a nil value\)"]
ours, other = collections.Counter(), collections.Counter()
smoke = []
for b in blocks:
    m = re.match(r'\[[\d.]+\] (error|warning): (.*)', b)
    if not m:
        continue
    msg = m.group(2).splitlines()[0][:300]
    if 'EXUI-SMOKE' in msg:
        smoke.append(msg); continue
    if any(re.search(n, msg) for n in noise):
        continue
    if 'ExalityUI' in msg and 'Libs' not in msg:
        ours[msg] += 1
    else:
        other[msg] += 1
for s in smoke: print(s)
if not smoke: print('EXUI-SMOKE did not finish (crash or error limit hit)')
print(f'--- {sum(ours.values())} ExalityUI errors ({len(ours)} unique), {sum(other.values())} other')
for msg, n in ours.most_common(): print(f'  {n:4d}x {msg}')
if '-v' in sys.argv:
    for msg, n in other.most_common(): print(f'  [other] {n:4d}x {msg}')
PY
echo "full log: $LOG (wowless exit $code)"
