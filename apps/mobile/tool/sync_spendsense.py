#!/usr/bin/env python3
"""Copies the SpendSense app into LifeOS (the Money space).

SpendSense (private repo, ../spendsense next to the projects folder) is the
single source of truth. This script copies it here unchanged except for:

* Dart: `lib/` -> `lib/spendsense/` (without its main.dart).
* Kotlin: native capture (SMS, notifications, banner, share, Quick Settings
  tile) -> package com.lifeos.lifeos_mobile.spendsense; user-visible app name
  becomes "LifeOS".
* Personal names in examples/comments are replaced with made-up ones,
  because this repo is public. The script fails if any remain.
* Tests that embed real personal notes are not copied (they stay in the
  private SpendSense repo).

Never edit lib/spendsense/ by hand: change SpendSense, then run
    python3 tool/sync_spendsense.py [path/to/spendsense]
"""
import pathlib
import re
import shutil
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent  # apps/mobile
SRC = pathlib.Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else (HERE / '../../../../spendsense').resolve()

KT_SRC = SRC / 'android/app/src/main/kotlin/com/spendsense/app'
KT_TEST_SRC = SRC / 'android/app/src/test/kotlin/com/spendsense/app'
KT_DST = HERE / 'android/app/src/main/kotlin/com/lifeos/lifeos_mobile/spendsense'
KT_TEST_DST = HERE / 'android/app/src/test/kotlin/com/lifeos/lifeos_mobile/spendsense'
PKG = 'com.lifeos.lifeos_mobile.spendsense'

# Made-up stand-ins for real names that appear in examples and comments.
NAMES = {
    'papaji': 'dadaji',
    'papa ji': 'dada ji',
    'sandeep': 'rakesh',
    'vivek': 'rohan',
    'banglore': 'pune',
    'sanjay': 'suresh',
    'akshay': 'amit',
    'balataiji': 'chachiji',
    'meena': 'neeta',
    'jateen': 'aarav',
    'yadav': 'mehta',
}
# Real khata totals that appear in examples/comments (lib only; consistent made-up sums).
AMOUNTS = [
    ('1,34,250', '1,12,500'),
    ('1 34250', '1 12500'),
    ('227000', '150000'),
    ('- 24000', '- 18000'),
    ('100000 - 11300 = 88700', '100000 - 23600 = 76400'),
    ('88700', '76400'),
    ('34250', '21500'),
    ('68000 + 17000', '60000 + 12000'),
    ('68000 - 20000', '60000 - 15000'),
    ('Maa - 68000', 'Maa - 60000'),
    ('101260 + 61904', '95400 + 48200'),
]
DENY_AMOUNTS = re.compile(r'88,?700|1,?34,?250|1 34250|120,?960|1,20,960|8870000|68000|101260|61904')
DENY = re.compile(r'papa ?ji|sandeep|vivek|banglore|sanjay|akshay|balataiji|meena|jateen|yadav|@gmail', re.I)

# Tests built from the user's own handwritten khata notes: private repo only.
SKIP_TESTS = {
    'unit/khata_bulk_import_test.dart',
    'unit/khata_import_test.dart',
    'db/v170_features_test.dart',
    'db/import_features_test.dart',
    'widget/v170_features_test.dart',
    'widget/import_features_test.dart',
    'widget/new_features_test.dart',
    'widget/entry_options_test.dart',
}

NATIVE_TEXT = {
    'subtitle = "SpendSense"': 'subtitle = "LifeOS"',
    '"Open SpendSense to review and categorise."': '"Open LifeOS to review and categorise."',
    '"● SpendSense"': '"● LifeOS"',
    '"SpendSense transaction banner"': '"LifeOS transaction banner"',
    '"Money with a friend: open SpendSense to choose"': '"Money with a friend: open LifeOS to choose"',
    'setContentTitle("SpendSense")': 'setContentTitle("LifeOS")',
    '"SpendSense Quick Add"': '"LifeOS Quick Add"',
}


def scrub(text: str) -> str:
    def repl(m):
        word = m.group(0)
        new = NAMES[word.lower()]
        if word.isupper():
            return new.upper()
        if word[0].isupper():
            return new[0].upper() + new[1:]
        return new

    pattern = re.compile('|'.join(re.escape(k) for k in sorted(NAMES, key=len, reverse=True)), re.I)
    return pattern.sub(repl, text)


def check(path: pathlib.Path, text: str):
    m = DENY.search(text)
    if m:
        sys.exit(f'Personal name "{m.group(0)}" left in {path}; add it to NAMES.')


def dart(src: pathlib.Path, dst: pathlib.Path):
    text = src.read_text()
    text = text.replace('package:spendsense/', 'package:lifeos_mobile/spendsense/')
    text = scrub(text)
    if '/lib/' in str(src):
        for a, b in AMOUNTS:
            text = text.replace(a, b)
    else:
        text = text.replace('10126000', '9540000')  # same total, made up
    m = DENY_AMOUNTS.search(text)
    if m:
        sys.exit(f'Personal amount "{m.group(0)}" left in {dst}; add it to AMOUNTS or SKIP_TESTS.')
    check(dst, text)
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text(text)


def kotlin(src: pathlib.Path, dst: pathlib.Path, test=False):
    text = src.read_text()
    text = text.replace('package com.spendsense.app', f'package {PKG}', 1)
    text = text.replace('com.spendsense.app.', f'{PKG}.')
    # MainActivity and resources live in the app package.
    imports = 'import com.lifeos.lifeos_mobile.MainActivity\nimport com.lifeos.lifeos_mobile.R\n'
    text = re.sub(r'(package [^\n]+\n)', r'\1\n' + imports, text, count=1)
    for a, b in NATIVE_TEXT.items():
        text = text.replace(a, b)
    text = scrub(text)
    check(dst, text)
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text(text)


def main():
    if not (SRC / 'lib/app.dart').exists():
        sys.exit(f'SpendSense not found at {SRC}')

    lib_dst = HERE / 'lib/spendsense'
    shutil.rmtree(lib_dst, ignore_errors=True)
    for f in sorted((SRC / 'lib').rglob('*.dart')):
        rel = f.relative_to(SRC / 'lib')
        if str(rel) == 'main.dart':
            continue
        dart(f, lib_dst / rel)

    test_dst = HERE / 'test/spendsense'
    shutil.rmtree(test_dst, ignore_errors=True)
    for f in sorted((SRC / 'test').rglob('*.dart')):
        rel = str(f.relative_to(SRC / 'test'))
        if rel in SKIP_TESTS:
            continue
        dart(f, test_dst / rel)

    shutil.rmtree(KT_DST, ignore_errors=True)
    for f in sorted(KT_SRC.glob('*.kt')):
        if f.name == 'MainActivity.kt':
            continue  # LifeOS has its own MainActivity that registers the same channels.
        kotlin(f, KT_DST / f.name)
    shutil.rmtree(KT_TEST_DST, ignore_errors=True)
    for f in sorted(KT_TEST_SRC.glob('*.kt')):
        kotlin(f, KT_TEST_DST / f.name, test=True)

    res = HERE / 'android/app/src/main/res/drawable'
    for name in ['ic_stat_spendsense.xml', 'ic_tile.xml']:
        shutil.copy(SRC / 'android/app/src/main/res/drawable' / name, res / name)
    fonts = HERE / 'assets/fonts'
    for f in (SRC / 'assets/fonts').glob('PlusJakartaSans-*.ttf'):
        shutil.copy(f, fonts / f.name)

    # SpendSense code is formatted at 120 columns.
    for d in (lib_dst, test_dst):
        (d / 'analysis_options.yaml').write_text(
            'include: ../../analysis_options.yaml\n\nformatter:\n  page_width: 120\n')

    version = re.search(r'^version: (\S+)', (SRC / 'pubspec.yaml').read_text(), re.M).group(1)
    (lib_dst / 'VERSION').write_text(f'Copied from SpendSense {version} by tool/sync_spendsense.py. Do not edit here.\n')
    print(f'SpendSense {version} copied into {lib_dst.relative_to(HERE)}')


if __name__ == '__main__':
    main()
