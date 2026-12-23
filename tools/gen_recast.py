"""helix-recast's committed files generated from Recast and Detour: their vendored sources, hxcpp's list of them, and the WebAssembly module a page loads.

- Sources: Recast's, Detour's and DetourCrowd's C++ (their Include and Source directories, and the release's License.txt) from the release archive
  dependencies.json pins (recast), checked against its hash, into libs/recast/vendor/recast.
- hxcpp's list: libs/recast/vendor/recast/files.xml, the file group a native build compiles, with the defines and flags that preserve the
  same paths across targets. The C libraries' qsort, cosf and sinf differ, so each source is compiled with helix-recast's own (hr_sort.h,
  included first in each).
- The module: libs/recast/wasm/recast.wasm, Recast, Detour and helix-recast's C++ (libs/recast/src/helix/recast/internal) built by
  Emscripten as a standalone module (without Emscripten's JavaScript), with the same defines. Emscripten is located at HELIX_EMSDK, EMSDK
  or ~/toolchains/emsdk. Objects are retained in build/recast-wasm between builds.

    python3 tools/gen_recast.py            # vendors the sources when they're missing, writes files.xml, builds recast.wasm
    python3 tools/gen_recast.py --vendor   # vendors the sources again, from the archive
    python3 tools/gen_recast.py --check    # fails when files.xml or the vendored tree isn't what the pin and this tool produce

Standard library only."""
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cli  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
LIBRARY = ROOT / 'libs' / 'recast'
VENDOR = LIBRARY / 'vendor' / 'recast'
INTERNAL = LIBRARY / 'src' / 'helix' / 'recast' / 'internal'
WASM = LIBRARY / 'wasm' / 'recast.wasm'
OBJECTS = ROOT / 'build' / 'recast-wasm'
# The defines every translation unit shares, natively and in the module, as a build that differs in one may produce other paths.
DEFINES = ['NDEBUG']
# The vendored directories, and those of them a build includes headers from.
PARTS = ('Recast', 'Detour', 'DetourCrowd')
INCLUDES = [f'{part}/Include' for part in PARTS]


def pin():
    """dependencies.json's recast entry."""
    return json.loads((ROOT / 'dependencies.json').read_text(encoding='utf-8'))['recast']


def vendor():
    """Replaces libs/recast/vendor/recast with the pinned release's sources, checked against the pin's hash."""
    release = pin()
    with tempfile.TemporaryDirectory() as scratch:
        archive = Path(scratch) / 'recast.tar.gz'
        print(f'gen_recast: downloading {release["url"]}')
        with urllib.request.urlopen(release['url']) as response:
            archive.write_bytes(response.read())
        digest = hashlib.sha256(archive.read_bytes()).hexdigest()
        if digest != release['sha256']:
            sys.exit(f'gen_recast: {release["url"]} has sha256 {digest}, not the pinned {release["sha256"]}')
        with tarfile.open(archive) as tar:
            tar.extractall(scratch, filter='data')
        top = next(p for p in Path(scratch).iterdir() if p.is_dir())
        if VENDOR.exists():
            shutil.rmtree(VENDOR)
        for part in PARTS:
            for source in sorted((top / part).rglob('*')):
                if source.is_file() and source.suffix in ('.cpp', '.h'):
                    target = VENDOR / source.relative_to(top)
                    target.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copyfile(source, target)
        shutil.copyfile(top / 'License.txt', VENDOR / 'License.txt')
    print(f'gen_recast: vendored Recast and Detour {release["version"]} into {VENDOR.relative_to(ROOT)}')


def tree_hash():
    """A hash of the vendored tree: each file's path and bytes, in order."""
    digest = hashlib.sha256()
    # Sorted by the path's text, as Windows orders paths themselves without regard to case.
    for path in sorted((p for part in PARTS for p in (VENDOR / part).rglob('*') if p.is_file()), key=lambda p: p.relative_to(VENDOR).as_posix()):
        digest.update(path.relative_to(VENDOR).as_posix().encode() + b'\0' + path.read_bytes())
    return digest.hexdigest()


def sources():
    """The vendored sources a build compiles, relative to the vendored directory."""
    return sorted(p.relative_to(VENDOR).as_posix() for part in PARTS for p in (VENDOR / part).rglob('*.cpp'))


def files_xml():
    """hxcpp's file group for Recast, Detour and helix-recast's C++, with the shared defines and the flags that maintain exact floating point."""
    lines = ['<xml>', '<!-- Written by tools/gen_recast.py. -->', "<files id='helix-recast' dir='${HELIX_RECAST}/vendor/recast'>",
             *[f"  <compilerflag value='-I${{HELIX_RECAST}}/vendor/recast/{i}'/>" for i in INCLUDES],
             "  <compilerflag value='-I${HELIX_RECAST}/src/helix/recast/internal'/>", *[f"  <compilerflag value='-D{d}'/>" for d in DEFINES],
             "  <compilerflag value='-include${HELIX_RECAST}/src/helix/recast/internal/hr_sort.h' unless='windows'/>",
             "  <compilerflag value='/FI${HELIX_RECAST}/src/helix/recast/internal/hr_sort.h' if='windows'/>",
             "  <compilerflag value='-ffp-contract=off' unless='windows'/>", "  <compilerflag value='/fp:precise' if='windows'/>",
             "  <compilerflag value='-O2' unless='debug'/>",
             # hxcpp rebuilds a file when its source is newer, never for a header it includes, so the headers are named.
             "  <depend name='${HELIX_RECAST}/vendor/recast/Recast/Include/Recast.h'/>", "  <depend name='${HELIX_RECAST}/vendor/recast/Detour/Include/DetourNavMesh.h'/>",
             "  <depend name='${HELIX_RECAST}/src/helix/recast/internal/hr.h'/>"]
    lines += [f"  <file name='{s}'/>" for s in sources()]
    lines += [f"  <file name='../../src/helix/recast/internal/{name}'/>" for name in sorted(p.name for p in INTERNAL.glob('*.cpp'))]
    lines += ['</files>', '</xml>', '']
    return '\n'.join(lines)


def emsdk_env():
    """The environment Emscripten's emsdk_env.sh sets, refused unless its emcc is the release dependencies.json pins, as another
    release builds another module."""
    home = os.environ.get('HELIX_EMSDK') or os.environ.get('EMSDK') or str(Path.home() / 'toolchains/emsdk')
    script = Path(home) / 'emsdk_env.sh'
    if not script.exists():
        sys.exit(f'gen_recast: Emscripten isn\'t installed at {home} (HELIX_EMSDK, EMSDK or ~/toolchains/emsdk)')
    out = subprocess.run(['bash', '-c', f'source "{script}" >/dev/null 2>&1 && env -0'], capture_output=True, check=True).stdout
    env = dict(line.split('=', 1) for line in out.decode().split('\0') if '=' in line)
    pinned = json.loads((ROOT / 'dependencies.json').read_text(encoding='utf-8'))['emscripten']['version']
    found = subprocess.run(['emcc', '--version'], env=env, capture_output=True, text=True, check=True).stdout.splitlines()[0].split(') ')[-1].split()[0]
    if found != pinned:
        sys.exit(f'gen_recast: Emscripten at {home} is {found}, not {pinned} (dependencies.json), so it would build another module')
    return env


def build_wasm():
    """Builds recast.wasm: each source compiled into build/recast-wasm once and again only when it or a header changed, then linked."""
    env = emsdk_env()
    flags = ['-Oz', '-flto', '-fno-exceptions', '-fno-rtti', '-ffp-contract=off', *[f'-I{VENDOR / i}' for i in INCLUDES], f'-I{INTERNAL}', '-include', str(INTERNAL / 'hr_sort.h')] + [f'-D{d}' for d in DEFINES]
    units = [VENDOR / s for s in sources()] + sorted(INTERNAL.glob('*.cpp'))
    headers = max(p.stat().st_mtime for p in list(VENDOR.rglob('*.h')) + list(INTERNAL.glob('*.h')))
    OBJECTS.mkdir(parents=True, exist_ok=True)

    def compile_unit(unit):
        name = unit.relative_to(ROOT).as_posix().replace('/', '_') + '.o'
        target = OBJECTS / name
        if not target.exists() or target.stat().st_mtime < max(unit.stat().st_mtime, headers):
            subprocess.run(['emcc', *flags, '-c', str(unit), '-o', str(target)], env=env, check=True)
        return target

    with ThreadPoolExecutor(max(1, os.cpu_count() or 1)) as pool:
        objects = list(pool.map(compile_unit, units))
    WASM.parent.mkdir(parents=True, exist_ok=True)
    link = ['em++', *flags, *map(str, objects), '-o', str(WASM), '--no-entry', '-sSTANDALONE_WASM', '-sFILESYSTEM=0',
            '-sALLOW_MEMORY_GROWTH=1', '-sINITIAL_MEMORY=4194304', '-sSTACK_SIZE=262144', '-sMALLOC=emmalloc', '-sERROR_ON_UNDEFINED_SYMBOLS=1', '-sSUPPORT_LONGJMP=0']
    subprocess.run(link, env=env, check=True)
    print(f'gen_recast: {WASM.relative_to(ROOT)}, {WASM.stat().st_size:,} bytes')


def main():
    parser = cli.parser(__doc__)
    parser.add_argument('--vendor', action='store_true', help='vendor the sources again from the pinned archive')
    parser.add_argument('--check', action='store_true', help='fail when files.xml or the vendored tree is not current')
    args = parser.parse_args()
    if args.check:
        problems = []
        if tree_hash() != pin()['treeSha256']:
            problems.append(f'{VENDOR.relative_to(ROOT)} is not the pinned release\'s sources (python3 tools/gen_recast.py --vendor)')
        if (VENDOR / 'files.xml').read_text(encoding='utf-8') != files_xml():
            problems.append(f'{(VENDOR / "files.xml").relative_to(ROOT)} is not current (python3 tools/gen_recast.py)')
        for problem in problems:
            print(f'gen_recast: {problem}')
        sys.exit(1 if problems else 0)
    if args.vendor or not (VENDOR / 'Recast').exists():
        vendor()
        print(f'gen_recast: tree sha256 {tree_hash()}')
    (VENDOR / 'files.xml').write_text(files_xml(), encoding='utf-8')
    build_wasm()


if __name__ == '__main__':
    main()
