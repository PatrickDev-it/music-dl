"""Runs every check of every area, then the tripwire on the paths from before the reorganization.

    python check.py              all the areas present
    python check.py client       one area

An area is a folder `src/<name>/` with an `AREA.md`; its commands are the lines of the ```check block
in that file, run from the area's folder. They live there and only there (rfc/003). An area that is
not in this checkout (the server is a private repository) is simply not found, and the run says so.
"""

import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent
AREAS = ROOT / 'src'

# Where things were before rfc/003. A tracked file outside src/ that names one of them as a path
# from the root is following a map that no longer exists; see the mapping note in `lessons`.
MOVED = {
    'lib': 'src/client/lib', 'test': 'src/client/test', 'assets': 'src/client/assets',
    'android': 'src/client/android', 'ios': 'src/client/ios', 'windows': 'src/client/windows',
    'pubspec.yaml': 'src/client/pubspec.yaml', 'pubspec.lock': 'src/client/pubspec.lock',
    'analysis_options.yaml': 'src/client/analysis_options.yaml', 'server': 'src/server',
}
OLD_PATH = re.compile(r'(?<![\w./-])(%s)/' % '|'.join(re.escape(k) for k in MOVED if '.' not in k))
# A path into an area named from outside it must exist: the areas move inside too (rfc/003 step 5).
AREA_PATH = re.compile(r'(?<![\w./-])src/[\w./-]*[\w/]')
# A workflow that runs inside an area names that area's paths, not the root's.
RUNS_IN_AREA = re.compile(r'working-directory:\s*src/')
CHECK_BLOCK = re.compile(r'^```check\n(.*?)^```', re.S | re.M)


def commands(area: pathlib.Path) -> list[str]:
    blocks = CHECK_BLOCK.findall((area / 'AREA.md').read_text(encoding='utf-8'))
    if len(blocks) != 1:
        raise SystemExit(f'{area.name}/AREA.md: expected one ```check block, found {len(blocks)}')
    return [line.strip() for line in blocks[0].splitlines() if line.strip() and not line.lstrip().startswith('#')]


def run_area(area: pathlib.Path) -> bool:
    ok = True
    for command in commands(area):
        print(f'[{area.name}] $ {command}', flush=True)
        done = subprocess.run(command, cwd=area, shell=True)
        if done.returncode != 0:
            print(f'[{area.name}] FAILED ({done.returncode}): {command}', flush=True)
            ok = False
    return ok


def tripwire() -> list[str]:
    found = [f'{old} exists again at the root: it lives in {new}' for old, new in MOVED.items() if (ROOT / old).exists()]
    tracked = subprocess.run(['git', 'ls-files', '-z', '--', ':!src'], cwd=ROOT, capture_output=True, check=True)
    for name in tracked.stdout.decode().split('\0'):
        path = ROOT / name
        if not name or not path.is_file():
            continue
        try:
            text = path.read_text(encoding='utf-8')
        except UnicodeDecodeError:
            continue
        if RUNS_IN_AREA.search(text):
            continue
        for number, line in enumerate(text.splitlines(), 1):
            for match in OLD_PATH.finditer(line):
                found.append(f'{name}:{number}: {match.group(0)} is now {MOVED[match.group(1)]}/')
            for match in AREA_PATH.finditer(line):
                target = match.group(0)
                area = ROOT / '/'.join(target.split('/')[:2])
                # An area missing from this checkout (the private server) cannot be checked from here.
                if area.is_dir() and not (ROOT / target).exists():
                    found.append(f'{name}:{number}: {target} does not exist')
    return found


def main(argv: list[str]) -> int:
    present = sorted(p.parent for p in AREAS.glob('*/AREA.md'))
    wanted = [p for p in present if not argv or p.name in argv]
    missing = sorted(set(argv) - {p.name for p in present})
    if missing:
        print(f'not in this checkout: {", ".join(missing)}')
        return 2
    print('areas: ' + ', '.join(p.name for p in wanted), flush=True)
    failed = [p.name for p in wanted if not run_area(p)]
    stale = tripwire()
    for line in stale:
        print(f'[tripwire] {line}')
    print(f'failed areas: {", ".join(failed) or "none"} · tripwire: {len(stale)}')
    return 1 if failed or stale else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
