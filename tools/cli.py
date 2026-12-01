"""The tools' command lines (CONTRIBUTING.md, "Every tool responds to --help"): a parser whose help is the tool's docstring, which
refuses an argument the tool doesn't take, the run options every tool that executes applications takes alike (runs), and the command
line of a module the tools import, which doesn't have anything to run. Imported by the tools, not run. Standard library only."""
import argparse
import sys


def parser(doc):
    """An argument parser for a tool: --help prints doc, its docstring, whole and as written; an argument it wasn't given is refused (exit 2)."""
    return argparse.ArgumentParser(description=doc, formatter_class=argparse.RawDescriptionHelpFormatter)


def runs(parser, kinds=True):
    """Adds the two choices a tool that executes applications offers, the same in every tool. What runs, when kinds: --native and --page,
    each alone for that kind, both (or both omitted) for both (targets). Where: --headless, the default, off screen (a native application
    on a private display, a page in headless Chromium), so CI and unattended runs don't require either; or --headed, on this machine's
    display (a native application's window, the browser's), for timing or watching."""
    if kinds:
        parser.add_argument('--native', action='store_true', help='run the native applications (alone, or with --page both, as without either)')
        parser.add_argument('--page', action='store_true', help='run the pages (alone, or with --native both, as without either)')
    where = parser.add_mutually_exclusive_group()
    where.add_argument('--headless', dest='headed', action='store_false',
                       help='off screen: a native application on a private display, a page in headless Chromium (the default)')
    where.add_argument('--headed', dest='headed', action='store_true',
                       help="on this machine's display: a native application's window and the browser's, for timing or watching")
    parser.set_defaults(headed=False)


def targets(args):
    """(native, page): the kinds to run, from runs' --native and --page, both when both are omitted."""
    return args.native or not args.page, args.page or not args.native


def module(doc):
    """A module's command line: --help prints doc; any other command line, an empty one included, reports that it's imported, not run
    (exit 2)."""
    parser(doc).parse_args()
    sys.exit(f'{sys.argv[0]}: a module the tools import, without anything to run of its own (--help states what it is)')


if __name__ == '__main__':
    module(__doc__)
