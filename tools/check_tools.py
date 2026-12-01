#!/usr/bin/env python3
"""Checks the tools (CONTRIBUTING.md, "Every tool responds to --help"): every Python tool (tools/*.py, tools/speed/*.py, helix.py) and Node tool (tools/*.cjs, tools/speed/*.cjs)

  1. reads its arguments through a parser, read in its source before anything runs: cli.parser or cli.module (tools/cli.py) or argparse in
     Python, cli.cjs's args in Node; a tool that doesn't is never run here, as it would perform its work with --help ignored;
  2. responds to --help with a usage line, exiting 0, within SECONDS;
  3. refuses NOT_AN_OPTION, an option that isn't any tool's, exiting non-zero;
  4. is named in CONTRIBUTING.md's table of tools, and the table doesn't name any tool that isn't there;
  5. is named verb_noun with a verb of VERBS (CONTRIBUTING.md, "Tools are named for what they are"), unless the table calls it a module
     or it is the front door (helix.py).

The tools execute in parallel, from the checkout. Executed by helix.py test. Exits 1, listing each problem. Standard library only."""
import re
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import cli  # noqa: E402

ROOT = Path(__file__).resolve().parents[1]
SECONDS = 60
NOT_AN_OPTION = '--not-an-option-of-any-tool'
# The verbs a runnable tool's name starts with: check reads and reports, test builds, executes and judges, gen generates committed files.
VERBS = ('check', 'test', 'gen', 'build', 'format', 'capture', 'watch', 'run')
PARSES = {'.py': re.compile(r'\bcli\.(parser|module)\(|argparse\.ArgumentParser\('), '.cjs': re.compile(r"cli\.cjs'\)\.args\(|require\.main === module")}


def tools():
    """Every tool, relative to the checkout."""
    found = sorted(ROOT.glob('tools/*.py')) + sorted(ROOT.glob('tools/speed/*.py')) + sorted(ROOT.glob('tools/*.cjs')) + sorted(ROOT.glob('tools/speed/*.cjs')) + [ROOT / 'helix.py']
    return [path.relative_to(ROOT).as_posix() for path in found]


def command(tool, *arguments):
    return ([sys.executable] if tool.endswith('.py') else ['node']) + [tool, *arguments]


def check(tool):
    """The problems with tool, executed only once its source contains a parser."""
    source = (ROOT / tool).read_text(encoding='utf-8')
    if not PARSES[Path(tool).suffix].search(source):
        return [f'{tool}: doesn\'t read its arguments through a parser (tools/cli.py, tools/cli.cjs), so --help would execute it; not executed']
    problems = []
    try:
        helped = subprocess.run(command(tool, '--help'), cwd=ROOT, capture_output=True, text=True, encoding='utf-8', timeout=SECONDS)
        if helped.returncode != 0 or not helped.stdout.lstrip().startswith('usage:'):
            problems.append(f'{tool}: --help exited {helped.returncode}, printing {helped.stdout.strip()[:80]!r}{helped.stderr.strip()[:200]!r}')
        refused = subprocess.run(command(tool, NOT_AN_OPTION), cwd=ROOT, capture_output=True, text=True, encoding='utf-8', timeout=SECONDS)
        if refused.returncode == 0:
            problems.append(f'{tool}: took {NOT_AN_OPTION} without refusing it')
    except subprocess.TimeoutExpired:
        problems.append(f'{tool}: still running after {SECONDS} s, so it executed rather than responding')
    return problems


def listed():
    """The tools CONTRIBUTING.md's table names, each with what the table states of it."""
    text = (ROOT / 'CONTRIBUTING.md').read_text(encoding='utf-8')
    return dict(re.findall(r'^\| `([\w./]+\.(?:py|cjs))` \| (.*)$', text, re.M))


def misnamed(tool, said):
    """Why tool's name isn't verb_noun with a verb of VERBS, or None; a module (as the table states) and the front door retain a noun."""
    if tool == 'helix.py' or '(a module' in said:
        return None
    words = Path(tool).stem.split('_')
    if len(words) < 2 or words[0] not in VERBS:
        return f'{tool}: a runnable tool is named verb_noun, its verb one of {", ".join(VERBS)} (CONTRIBUTING.md)'
    return None


def problems():
    every = tools()
    with ThreadPoolExecutor() as pool:
        found = [p for ps in pool.map(check, every) for p in ps]
    named = listed()
    found += [f'{tool}: not named in CONTRIBUTING.md\'s table of tools' for tool in every if tool not in named]
    found += [f'{tool}: named in CONTRIBUTING.md\'s table of tools, but that tool doesn\'t exist' for tool in sorted(set(named) - set(every))]
    found += [why for why in (misnamed(tool, named[tool]) for tool in every if tool in named) if why]
    return found


def main():
    cli.parser(__doc__).parse_args()
    found = problems()
    for line in found:
        print(line)
    print(f'check_tools: {"ok" if not found else f"{len(found)} problem(s)"}')
    return 1 if found else 0


if __name__ == '__main__':
    sys.exit(main())
