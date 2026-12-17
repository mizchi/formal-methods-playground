#!/usr/bin/env python3
"""Local equivalent of proofcert's verifier/tests/check_native_decide.py.

The bundled proofcert in the code-proof skill (cfc4616) does not ship that
script, so the template check.sh fails at step 3. This implements the
documented semantics: `native_decide` may occur only in modules listed in
the --allow file, exactly as often as listed; the `axiom` token may not
occur anywhere. Comments and string literals are stripped before counting.
"""
import re
import sys
from pathlib import Path


def strip_comments_and_strings(text: str) -> str:
    out = []
    i, n = 0, len(text)
    depth = 0
    while i < n:
        if depth == 0 and text.startswith('"', i):
            i += 1
            while i < n and text[i] != '"':
                i += 2 if text[i] == '\\' else 1
            i += 1
            out.append(' ')
        elif text.startswith('/-', i):
            depth += 1
            i += 2
            out.append(' ')
        elif depth > 0 and text.startswith('-/', i):
            depth -= 1
            i += 2
            out.append(' ')
        elif depth == 0 and text.startswith('--', i):
            while i < n and text[i] != '\n':
                i += 1
        elif depth > 0:
            out.append('\n' if text[i] == '\n' else ' ')
            i += 1
        else:
            out.append(text[i])
            i += 1
    return ''.join(out)


def main() -> int:
    root = Path(sys.argv[1]).resolve()
    allow_path = Path(sys.argv[sys.argv.index('--allow') + 1])
    allow = {}
    for line in allow_path.read_text().splitlines():
        line = line.split('#', 1)[0].strip()
        if line:
            path, count = line.rsplit(None, 1)
            allow[path] = int(count)
    bad = 0
    seen = {}
    for f in sorted(root.rglob('*.lean')):
        if '.lake' in f.parts:
            continue
        rel = str(f.relative_to(root))
        code = strip_comments_and_strings(f.read_text())
        n = len(re.findall(r'\bnative_decide\b', code))
        if n:
            seen[rel] = n
        if re.search(r'\baxiom\b', code):
            print(f'FAIL: axiom token in {rel}', file=sys.stderr)
            bad += 1
    for path, count in allow.items():
        if seen.get(path, 0) != count:
            print(f'FAIL: {path}: {seen.get(path, 0)} native_decide uses, '
                  f'allowlist says {count}', file=sys.stderr)
            bad += 1
    for path, n in seen.items():
        if path not in allow:
            print(f'FAIL: {path}: {n} native_decide uses, not in allowlist',
                  file=sys.stderr)
            bad += 1
    if not bad:
        print(f'OK: native_decide gate (local equivalent): '
              f'{sum(seen.values())} uses in {len(seen)} module(s), no axiom token')
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
