#!/usr/bin/env python3
"""Collects locale keys from ExalityUI sources and writes them to tools/locale/keys.txt.

Explicit keys: L['...'] lookups, module GetName / GetCategory return values and `.NAME = '...'`.
Option keys: option field literals translated at display time by Options/Fields.lua
(`label`, `description`, `buttonText`, tooltip `text`, dropdown option tables,
CDM builder spec labels). Option keys are found heuristically.
Usage: tools/locale/extract.py
"""
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
ADDON = os.path.join(ROOT, 'ExalityUI')
KEYS_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'keys.txt')
SKIP_DIRS = {'Libs', 'ExalityFrames', 'Locales'}

STRING = r"""'((?:[^'\\\n]|\\.)*)'|"((?:[^"\\\n]|\\.)*)\""""
S = r'(?:' + STRING + r')'
LOOKUP = re.compile(r'\bL\[\s*' + S + r'\s*\]')
DISPLAY_NAME = re.compile(
    r'(?:GetName|GetCategory)\s*(?:=\s*function\s*\(\s*(?:self)?\s*\)|\(\s*\))\s*\n\s*return\s+' + S)
NAME_FIELD = re.compile(r'\.NAME\s*=\s*' + S)

END = r'(?!\s*\.\.)'
OPTION_LITERALS = [
    re.compile(r'\b(?:label|description|buttonText)\s*=\s*' + S + END),
    re.compile(r'\btooltip\s*=\s*\{\s*text\s*=\s*' + S + END),
    re.compile(r'\bspec\(\s*' + S + r'\s*,\s*' + S + END),
    re.compile(r'\bB:(?:Title|Description)\(\s*' + S + END),
    re.compile(r'\bB:(?:Disclaimer|Info|Button)\([^,()]*,\s*' + S + END),
    re.compile(r'\boverrideToggle\([^,()]*,\s*' + S + r'\s*,\s*' + S + END),
]
SECOND_STRING = (OPTION_LITERALS[2], OPTION_LITERALS[-1])
DROPDOWN_BLOCK = re.compile(r'\b(?:options\s*=|getOptions\s*=\s*function\s*\([^)]*\)\s*return)\s*\{')
DROPDOWN_REF = re.compile(r'\b(?:options\s*=|getOptions\s*=\s*function\s*\([^)]*\)\s*return)\s*([A-Za-z_][\w.]*)\s*[,}\n]|'
                          r'\bgetOptions\s*=\s*function\s*\([^)]*\)\s*return\s+([A-Za-z_][\w.]*)\s+end')
ENTRY_VALUE = re.compile(r'(?:\[\s*' + S + r'\s*\]|\[\s*-?\d+\s*\]|([A-Za-z_]\w*))\s*=\s*' + S + r'\s*(?=[,}\n])')
NON_LABEL_KEYS = {'type', 'name', 'icon', 'texture', 'file', 'path', 'id', 'ID', 'value', 'key', 'anchor', 'point'}
FORMAT = re.compile(r'%[-+ #0]*\d*(?:\.\d+)?[sdifgxXcq%]')
CONSTANT = re.compile(r'^[A-Z0-9_]+$')
IDENTIFIER = re.compile(r'^[a-z][A-Za-z0-9]*$')

ESCAPES = {'n': '\n', 't': '\t', '\\': '\\', "'": "'", '"': '"'}


def unescape(text):
    return re.sub(r'\\(.)', lambda m: ESCAPES.get(m.group(1), m.group(0)), text)


def pick(match, offset=0):
    a, b = match.group(1 + offset), match.group(2 + offset)
    if a is None and b is None:
        return None
    return unescape(a if a is not None else b)


def is_text(value):
    if value is None or CONSTANT.match(value) or IDENTIFIER.match(value):
        return False
    return re.search(r'[^\W\d_]', FORMAT.sub('', value)) is not None


def strip_comments(text):
    """Blanks out comments (keeping offsets and newlines) so brace matching sees only code."""
    out = []
    i, n = 0, len(text)
    while i < n:
        c = text[i]
        if c in '\'"':
            j = i + 1
            while j < n and text[j] != c and text[j] != '\n':
                j += 2 if text[j] == '\\' else 1
            out.append(text[i:j + 1])
            i = j + 1
        elif text.startswith('--', i):
            long = re.match(r'--\[(=*)\[', text[i:])
            if long:
                end = text.find(']' + long.group(1) + ']', i)
                end = n if end < 0 else end + len(long.group(1)) + 2
            else:
                end = text.find('\n', i)
                end = n if end < 0 else end
            out.append(re.sub(r'[^\n]', ' ', text[i:end]))
            i = end
        elif text.startswith('[[', i) or re.match(r'\[=+\[', text[i:i + 8]):
            long = re.match(r'\[(=*)\[', text[i:])
            end = text.find(']' + long.group(1) + ']', i)
            end = n if end < 0 else end + len(long.group(1)) + 2
            out.append(re.sub(r'[^\n]', ' ', text[i:end]))
            i = end
        else:
            out.append(c)
            i += 1
    return ''.join(out)


def block_at(text, start):
    """Returns the top level contents of the table starting at text[start] == '{'."""
    depth = 0
    top = []
    i, n = start, len(text)
    while i < n:
        c = text[i]
        if c in '\'"':
            j = i + 1
            while j < n and text[j] != c and text[j] != '\n':
                j += 2 if text[j] == '\\' else 1
            if depth == 1:
                top.append(text[i:j + 1])
            i = j + 1
            continue
        if c == '{':
            depth += 1
            if depth == 2:
                top.append('{')
        elif c == '}':
            depth -= 1
            if depth == 0:
                return ''.join(top)
            if depth == 1:
                top.append('}')
        elif depth == 1:
            top.append(c)
        i += 1
    return ''.join(top)


def entry_values(block):
    for m in ENTRY_VALUE.finditer(block):
        key = m.group(3)
        if key in NON_LABEL_KEYS:
            continue
        yield pick(m, 3)


def lua_files():
    for dirpath, dirnames, filenames in os.walk(ADDON):
        dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
        for name in sorted(filenames):
            if name.endswith('.lua'):
                path = os.path.join(dirpath, name)
                yield path, os.path.relpath(path, ROOT), open(path, encoding='utf-8').read()


def explicit_keys():
    keys = {}
    for _, rel, text in lua_files():
        for pattern in (LOOKUP, DISPLAY_NAME, NAME_FIELD):
            for m in pattern.finditer(text):
                line = text.count('\n', 0, m.start()) + 1
                keys.setdefault(pick(m), f'{rel}:{line}')
    return keys


def option_keys():
    keys = {}
    sources = [(rel, strip_comments(text)) for _, rel, text in lua_files()]

    def add(value, rel, text, pos):
        if is_text(value):
            keys.setdefault(value, f'{rel}:{text.count(chr(10), 0, pos) + 1}')

    refs = set()
    for rel, text in sources:
        for pattern in OPTION_LITERALS:
            offset = 2 if pattern in SECOND_STRING else 0
            for m in pattern.finditer(text):
                add(pick(m, offset), rel, text, m.start())
        for m in DROPDOWN_BLOCK.finditer(text):
            for value in entry_values(block_at(text, m.end() - 1)):
                add(value, rel, text, m.start())
        for m in DROPDOWN_REF.finditer(text):
            refs.add((m.group(1) or m.group(2)).split('.')[-1])
    refs -= {'nil', 'true', 'false', 'function', 'options', 'self'}
    if refs:
        definition = re.compile(r'\b(' + '|'.join(sorted(map(re.escape, refs))) + r')\s*=\s*\{')
        for rel, text in sources:
            for m in definition.finditer(text):
                for value in entry_values(block_at(text, m.end() - 1)):
                    add(value, rel, text, m.start())
    return keys


def escape(key):
    return key.replace('\\', '\\\\').replace('\n', '\\n').replace('\t', '\\t')


def write_keys(keys):
    lines = sorted(escape(k) for k in keys)
    content = '\n'.join(lines) + '\n'
    with open(KEYS_FILE, 'w', encoding='utf-8') as f:
        f.write(content)
    return len(lines)


def read_keys():
    if not os.path.exists(KEYS_FILE):
        return None
    return open(KEYS_FILE, encoding='utf-8').read().splitlines()


def all_keys():
    keys = dict(option_keys())
    keys.update(explicit_keys())
    return keys


def main():
    count = write_keys(all_keys())
    print(f'{count} keys written to {os.path.relpath(KEYS_FILE, ROOT)}')
    return 0


if __name__ == '__main__':
    sys.exit(main())
