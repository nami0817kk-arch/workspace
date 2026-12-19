# -*- coding: utf-8 -*-
"""Report Tr.pick / (ja:, en:) pairs whose English side contains Japanese or full-width text.

scan_jp.py only looks at literals outside a translation. A Japanese word pasted into
the English argument slips past it and shows up on the English screen.
"""
import re, sys, glob, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dartstr import scan_strings, protected_spans

# かな・漢字・全角英数と記号・ASC が弾く記号(★■●◆)
BAD = re.compile('[　-ヿ一-鿿！-～★■●◆]')


def english_part(call):
    """Literals after the first top-level comma of a Tr.pick(...) / (ja: ..., en: ...)."""
    strs = list(scan_strings(call))
    ends = {s[0]: s[1] for s in strs}
    depth, i = 0, call.index('(')
    while i < len(call):
        if i in ends:
            i = ends[i]
            continue
        c = call[i]
        if c in '([{':
            depth += 1
        elif c in ')]}':
            depth -= 1
        elif c == ',' and depth == 1:
            break
        i += 1
    # 補間の中(${...})は別の Tr.pick やコードなので見ない
    return [(s[0], re.sub(r'\$\{.*?\}', '', s[4])) for s in strs if s[0] > i]


def main(root):
    hits = 0
    for p in sorted(glob.glob(os.path.join(root, '**', '*.dart'), recursive=True)):
        if os.sep + 'l10n' + os.sep in p or '/l10n/' in p:
            continue
        src = open(p, encoding='utf-8').read()
        for a, b in protected_spans(src):
            for off, body in english_part(src[a:b]):
                if BAD.search(body):
                    hits += 1
                    print(f'{p}:{src.count(chr(10), 0, a + off) + 1}: {body[:80]}')
    print(f'----- {hits} English strings with Japanese or full-width text')


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else 'lib')
