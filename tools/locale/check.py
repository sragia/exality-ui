#!/usr/bin/env python3
"""Reports missing and unused locale keys per language file in ExalityUI/Locales.

Keys come from L['...'] / L["..."] lookups, plus names that are translated at display
time: module GetName / GetCategory return values and `.NAME = '...'` declarations.
Also checks that translations keep format specifiers, color codes and `highlights`.
Exit code is non-zero when a key is missing or a translation breaks formatting.
Usage: tools/locale/check.py
"""
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
ADDON = os.path.join(ROOT, 'ExalityUI')
LOCALES = os.path.join(ADDON, 'Locales')
SKIP_DIRS = {'Libs', 'ExalityFrames', 'Locales'}

STRING = r"""'((?:[^'\\\n]|\\.)*)'|"((?:[^"\\\n]|\\.)*)\""""
LOOKUP = re.compile(r'\bL\[\s*(?:' + STRING + r')\s*\]')
DISPLAY_NAME = re.compile(
    r'(?:GetName|GetCategory)\s*(?:=\s*function\s*\(\s*(?:self)?\s*\)|\(\s*\))\s*\n\s*return\s+(?:' + STRING + r')')
NAME_FIELD = re.compile(r'\.NAME\s*=\s*(?:' + STRING + r')')
ENTRY = re.compile(r'^\s*\[\s*(?:' + STRING + r')\s*\]\s*=\s*(?:' + STRING + r')\s*,?\s*$')
FORMAT = re.compile(r'%[-+ #0]*\d*(?:\.\d+)?[sdifgxXcq%]')
COLOR = re.compile(r'\|c[0-9a-fA-F]{8}|\|r')

ESCAPES = {'n': '\n', 't': '\t', '\\': '\\', "'": "'", '"': '"'}


def unescape(text):
    return re.sub(r'\\(.)', lambda m: ESCAPES.get(m.group(1), m.group(0)), text)


def pick(match, offset=0):
    a, b = match.group(1 + offset), match.group(2 + offset)
    return unescape(a if a is not None else b)


def code_keys():
    keys = {}
    for dirpath, dirnames, filenames in os.walk(ADDON):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS]
        for name in filenames:
            if not name.endswith('.lua'):
                continue
            path = os.path.join(dirpath, name)
            text = open(path, encoding='utf-8').read()
            rel = os.path.relpath(path, ROOT)
            for pattern in (LOOKUP, DISPLAY_NAME, NAME_FIELD):
                for m in pattern.finditer(text):
                    line = text.count('\n', 0, m.start()) + 1
                    keys.setdefault(pick(m), f'{rel}:{line}')
    return keys


def locale_entries(path):
    entries = {}
    duplicates = []
    for number, line in enumerate(open(path, encoding='utf-8'), 1):
        m = ENTRY.match(line)
        if not m:
            continue
        key, value = pick(m), pick(m, 2)
        if key in entries:
            duplicates.append((number, key))
        entries[key] = value
    return entries, duplicates


def markup(text):
    return (FORMAT.findall(text), len(COLOR.findall(text)), text.count('`'))


def main():
    keys = code_keys()
    files = sorted(f for f in os.listdir(LOCALES) if re.match(r'^[a-z]{2}[A-Z]{2}\.lua$', f))
    failed = False
    print(f'{len(keys)} keys in code, {len(files)} locale files')
    for name in files:
        entries, duplicates = locale_entries(os.path.join(LOCALES, name))
        missing = [k for k in keys if k not in entries]
        unused = [k for k in entries if k not in keys]
        broken = [k for k in entries if k in keys and markup(k) != markup(entries[k])]
        status = 'OK' if not (missing or broken or duplicates) else 'FAIL'
        print(f'{name}: {status} ({len(entries)} entries, {len(missing)} missing, {len(unused)} unused, '
              f'{len(broken)} broken markup, {len(duplicates)} duplicate)')
        for k in missing:
            print(f'  missing: {k!r} ({keys[k]})')
        for k in broken:
            print(f'  markup differs: {k!r} -> {entries[k]!r}')
        for number, k in duplicates:
            print(f'  duplicate at line {number}: {k!r}')
        for k in unused:
            print(f'  unused: {k!r}')
        if missing or broken or duplicates:
            failed = True
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
