#!/usr/bin/env python3
"""Reports missing and unused locale keys per language file in ExalityUI/Locales.

Explicit keys come from L['...'] / L["..."] lookups, plus names that are translated at display
time: module GetName / GetCategory return values and `.NAME = '...'` declarations.
Option keys are option field literals translated at display time (see extract.py).
Also checks that translations keep format specifiers, color codes and `highlights`,
and that tools/locale/keys.txt is up to date.
Exit code is non-zero when an explicit key is missing or a translation breaks formatting.
Missing option keys and a stale keys.txt are warnings unless --strict is given.
Usage: tools/locale/check.py [--strict]
"""
import os
import re
import sys

import extract

LOCALES = os.path.join(extract.ADDON, 'Locales')

ENTRY = re.compile(r'^\s*\[\s*(?:' + extract.STRING + r')\s*\]\s*=\s*(?:' + extract.STRING + r')\s*,?\s*$')
FORMAT = re.compile(r'%[-+ #0]*\d*(?:\.\d+)?[sdifgxXcq%]')
COLOR = re.compile(r'\|c[0-9a-fA-F]{8}|\|r')


def locale_entries(path):
    entries = {}
    duplicates = []
    for number, line in enumerate(open(path, encoding='utf-8'), 1):
        m = ENTRY.match(line)
        if not m:
            continue
        key, value = extract.pick(m), extract.pick(m, 2)
        if key in entries:
            duplicates.append((number, key))
        entries[key] = value
    return entries, duplicates


def markup(text):
    return (FORMAT.findall(text), len(COLOR.findall(text)), text.count('`'))


def main():
    strict = '--strict' in sys.argv[1:]
    keys = extract.explicit_keys()
    options = {k: v for k, v in extract.option_keys().items() if k not in keys}
    known = dict(options)
    known.update(keys)
    files = sorted(f for f in os.listdir(LOCALES) if re.match(r'^[a-z]{2}[A-Z]{2}\.lua$', f))
    failed = False
    print(f'{len(keys)} explicit keys and {len(options)} option keys in code, {len(files)} locale files')

    expected = sorted(extract.escape(k) for k in known)
    if extract.read_keys() != expected:
        print('WARNING: tools/locale/keys.txt is out of date, run tools/locale/extract.py')
        failed = failed or strict

    for name in files:
        entries, duplicates = locale_entries(os.path.join(LOCALES, name))
        missing = [k for k in keys if k not in entries]
        missing_options = [k for k in options if k not in entries]
        unused = [k for k in entries if k not in known]
        broken = [k for k in entries if k in known and markup(k) != markup(entries[k])]
        bad = missing or broken or duplicates or (strict and missing_options)
        status = 'FAIL' if bad else 'OK'
        print(f'{name}: {status} ({len(entries)} entries, {len(missing)} missing, {len(unused)} unused, '
              f'{len(broken)} broken markup, {len(duplicates)} duplicate)')
        if missing_options:
            print(f'  {"missing" if strict else "WARNING:"} {len(missing_options)} option keys untranslated')
        for k in missing:
            print(f'  missing: {k!r} ({keys[k]})')
        if strict:
            for k in missing_options:
                print(f'  missing option key: {k!r} ({options[k]})')
        for k in broken:
            print(f'  markup differs: {k!r} -> {entries[k]!r}')
        for number, k in duplicates:
            print(f'  duplicate at line {number}: {k!r}')
        for k in unused:
            print(f'  unused: {k!r}')
        if bad:
            failed = True
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
