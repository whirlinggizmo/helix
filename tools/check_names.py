#!/usr/bin/env python3
"""Checks the naming rules a tool can (docs/CONVENTIONS.md): that 2D and 3D are named apart, so it's never a guess whether a type is
one kind's (1 to 3, 8 and 9), that a call that occurs on its own is a property (4), that removing (5) and looking for (6) name what they're about,
that counts and indices indicate they are (7), and that what a service loads from a file is its `Data` (10 and 11):

  1. Every public type in a package of one kind (a package whose name ends in 2d or 3d: helix.render2d, helix.render3d) ends in that
     kind, a counterpart of the other kind or not, but for those that contain both kinds or don't contain either (NEUTRAL, each with its
     reason). A kind is written 2d or 3d in a name, a word as any other (docs/CONVENTIONS.md, Capitals).
  2. Every public type in a module named for a kind (Node3d.hx, AnimationClip3d.hx) ends in that kind, in every library: a module's
     subtypes are its kind's too (Attachment3d, Track3d).
  3. 2D code doesn't name any 3D type: a 2d package's code (its comments aside) doesn't use anything ending in 3d, so a type both kinds
     use is a neutral one, living outside the kinds, and a 2D application never reaches 3D through a name.
  4. A method is never named onX: a call that occurs on its own is an `onX` property (`window.onClose = save`), assigned, not passed to a
     method.
  5. A method is never named clear: removing one or all names what is removed (`files.deleteFile`, `deleteFiles`; `assets.clearCache()`).
  6. A method is never named has: whether something is there names what it looks for (`saves.hasKey`, `config.hasOption`).
  7. A public field, property or parameter of a whole number (Int, or an array of them) whose doc comment calls it an index ends in
     Index, or Indices for an array, but for a mesh's vertex indices, `indices`; one whose doc comment calls it a number of things
     ("the number of", "how many") ends in Count, or Counts for an array. Read through the compiler: Haxe's XML description of every
     library on both targets (tools/gen_apidoc.py's), each member's doc comment and each parameter's @param, so a name the doc
     comment doesn't call an index or a count isn't judged. helix-raylib, helix-jolt and helix-box2d are omitted: their names are raylib's, Jolt's and Box2D's (DECISIONS 24, 87, 88).
  8. A kind ends a name: a public type isn't named with 2d or 3d before another word (`TextureRegion2d`, not `Texture2dRegion`). A
     member isn't judged: `ShaderSamplerKind.Texture2dArray` is GLSL's, WebGL's, Godot's and Unity's spelling, recorded in CONVENTIONS.
  9. A type of neither kind alone retains a plain name (PLAIN, each with its reason): `FontData`, not `FontData2d`. Each name PLAIN lists
     is a type the libraries declare, not a redirect (rule 11), so the list stays true.
 10. The type a helix-services loader returns from a file ends in `Data` (the stage rule): `Images.load` gives an `ImageData`. A loader
     is a public method of helix-services whose first parameter is a file's path or its encoded bytes, and what it returns is what its
     callback receives. Read through the compiler, as rule 7 is. The exceptions (STAGE_EXCEPTIONS) each give the reason.
 11. A redirect isn't used: a helix-services typedef marked @:deprecated names a type agents reach for (`Image` for `ImageData`), and
     the libraries, their tests, examples and tools, and the docs name the type itself. The redirects are read from the compiler's
     description; the libraries' uses are the compiler's own deprecation warnings, and elsewhere a redirect's full path (its package
     and its name) is looked for, as an import or a type named in full requires it. docs/trials isn't judged: its records retain the
     names they were written with.

Run by helix.py test. Exits 1, listing each type, when one breaks a rule. Standard library only."""
import re
import sys
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCES = [ROOT / 'libs/platform/src/helix', ROOT / 'libs/log/src/helix', ROOT / 'libs/math/src/helix', ROOT / 'libs/geometry/src/helix', ROOT / 'libs/tweens/src/helix', ROOT / 'libs/formats/src/helix', ROOT / 'libs/services/src/helix', ROOT / 'libs/render/src/helix']

# The types of a kind's package that aren't either kind's alone, each with its reason (empty for now: the libraries don't draw yet).
NEUTRAL = {}

# The types named without a kind though one kind's names would suit them (rule 9), each with its reason.
_TEXT = 'drawn in 2D and on a surface in 3D alike'
_MODEL = "a model file's data: a kind would be read as its images' kind"
PLAIN = {'FontData': _TEXT, 'GpuFont': _TEXT, 'Glyph': _TEXT, 'Kerning': _TEXT, 'TextLayout': _TEXT, 'TextAlign': _TEXT,
         'ModelData': _MODEL, 'ModelImage': _MODEL, 'GpuModel': _MODEL}
# What a helix-services loader returns from a file without the `Data` ending (rule 10), each with its reason.
STAGE_EXCEPTIONS = {'helix.services.shaders.Shader': "a compiled program, not a file's contents",
                    'helix.services.shaders.ShaderVariants': "a shader's compiled programs, not a file's contents",
                    'helix.services.audio.AudioStream': 'read from its file as it plays, so it isn\'t in memory',
                    'helix.platform.IDecodedImage': "the platform's decoded image, handed to the GPU as it is (`Images.decodeForGpu`)"}
# The text files rule 11 reads beyond the libraries' compile: their tests, examples and tools, the engines, and the docs. docs/trials
# retains the names it was written with; vendored code and the speed contenders aren't helix's.
TEXT_SUFFIXES = ('.hx', '.md', '.py', '.json', '.hxml')
UNREAD = ('docs/trials/', 'tools/speed/contenders/', 'vendor/')
# A kind before another word in a name (rule 8).
KIND_INSIDE = re.compile(r'[23]d(?=[A-Z])')

DECLARATION = re.compile(r'^(?:@:[^\n]*?\s+)*(private\s+)?(?:extern\s+)?(?:final\s+)?'
                         r'(?:class|interface|enum abstract|enum|abstract class|abstract|typedef)\s+(\w+)', re.M)


def declared(path):
    """The public types declared at path's top level."""
    text = path.read_text(encoding='utf-8')
    return [m.group(2) for m in DECLARATION.finditer(text) if not m.group(1)]


# A comment, line or block, which may name what the code doesn't.
COMMENT = re.compile(r'//[^\n]*|/\*.*?\*/', re.S)
# A type of the 3D kind, named in code.
THREE_D = re.compile(r'\b[A-Z]\w*3d\b')
# A method named onX, declared in code.
ON_METHOD = re.compile(r'\bfunction\s+(on[A-Z]\w*)')
# A method named clear alone, declared in code.
CLEAR_METHOD = re.compile(r'\bfunction\s+clear\s*\(')
# A method named has alone, declared in code.
HAS_METHOD = re.compile(r'\bfunction\s+has\s*\(')


# A doc comment calling what it describes an index, or a number of things (rule 7).
# A number of bytes is a size, named for its unit (`capacityBytes`, `usedBytes`), not a count; "by index" indicates how an array is laid
# out, not that it contains indices.
INDEX_DOC = re.compile(r'(?<!by )\b(index|indices)\b(?! buffer)', re.I)
COUNT_DOC = re.compile(r'^(gets (or sets )?)?((the )?((largest|smallest) )?number of|how many)\b(?! bytes)', re.I)
# Packages omitted from rule 7, each with its reason.
UNJUDGED = {'helix.raylib': "raylib's names (DECISIONS 24)", 'helix.jolt': "Jolt's names, as JoltPhysics.js has them (DECISIONS 87)",
             'helix.box2d': "Box2D's C names (DECISIONS 88)"}


def whole_numbers(node):
    """'one' for an Int (or Null<Int>), 'many' for an array of them, else None: a member's or a parameter's type in Haxe's XML."""
    while node is not None and node.get('path') == 'Null' and len(node):
        node = node[0]
    if node is None:
        return None
    if node.get('path') == 'Int':
        return 'one'
    if node.get('path') == 'Array' and len(node) and whole_numbers(node[0]) == 'one':
        return 'many'
    return None


def named_wrongly(name, kind, doc):
    """Why a whole number's name breaks rule 7, by what its doc comment calls it, or None."""
    doc = ' '.join(doc.split())
    if COUNT_DOC.search(doc):
        if kind == 'one' and not name.endswith('Count'):
            return 'a count: name it ...Count'
        if kind == 'many' and not name.endswith('Counts'):
            return 'counts: name it ...Counts'
    elif INDEX_DOC.search(doc):
        if kind == 'one' and not name.endswith('Index'):
            return 'an index: name it ...Index'
        if kind == 'many' and not name.endswith('Indices') and name != 'indices':
            return 'indices: name it ...Indices'
    return None


def params(doc):
    """{name: text} of a doc comment's @param tags."""
    return {m.group(1): m.group(2) for m in re.finditer(r'@param\s+(\w+)\s+(.*?)(?=@\w+|$)', doc, re.S)}


def describe(target):
    """Haxe's XML description of every library on one target, as tools/gen_apidoc.py generates it, and the compiler's warnings."""
    import gen_apidoc
    warnings = gen_apidoc.describe(target)
    return gen_apidoc.OUT / 'xml' / f'{target}.xml', warnings


def counts_and_indices(files):
    """Rule 7's problems, over both targets' descriptions."""
    found = set()
    for file in files:
        for node in ET.parse(file).getroot():
            path = node.get('path') or ''
            if not path.startswith('helix.') or '._' in path or node.get('private') == '1' or any(path.startswith(p + '.') for p in UNJUDGED):
                continue
            for member in node:
                if member.tag in ('haxe_doc', 'meta') or (member.get('public') != '1' and member.tag != 'new') or hidden(member):
                    continue
                kids = [c for c in member if c.tag not in ('haxe_doc', 'meta', 'overloads')]
                if not kids:
                    continue
                doc = member.findtext('haxe_doc') or ''
                if kids[0].tag == 'f':
                    names = [n.lstrip('?') for n in kids[0].get('a', '').split(':')] if kids[0].get('a') else []
                    tags = params(doc)
                    for name, kind in zip(names, (whole_numbers(k) for k in kids[0])):
                        why = kind and named_wrongly(name, kind, tags.get(name, ''))
                        if why:
                            found.add(f'{path}.{member.tag}: its parameter {name} is {why}')
                elif member.get('set') != 'method':
                    kind = whole_numbers(kids[0])
                    why = kind and named_wrongly(member.tag, kind, doc.strip().split('\n\n')[0])
                    if why:
                        found.add(f'{path}.{member.tag} is {why}')
    return sorted(found)


def received(node):
    """The path of the one value a callback's function type receives and returns Void for, or None."""
    kids = list(node)
    if node.tag != 'f' or len(kids) != 2 or kids[1].get('path') != 'Void':
        return None
    value = kids[0]
    while value.get('path') == 'Null' and len(value):
        value = value[0]
    return value.get('path')


def stages(files):
    """Rule 10's problems: each helix-services loader whose result's type doesn't end in Data, over both targets' descriptions."""
    found = set()
    for file in files:
        for node in ET.parse(file).getroot():
            path = node.get('path') or ''
            if not path.startswith('helix.services.') or '._' in path or node.get('private') == '1' or hidden(node):
                continue
            for member in node:
                if member.get('public') != '1' or member.get('set') != 'method':
                    continue
                kids = [c for c in member if c.tag not in ('haxe_doc', 'meta', 'overloads')]
                if not kids or kids[0].tag != 'f':
                    continue
                arguments = list(kids[0])[:-1]
                if not arguments or arguments[0].get('path') not in ('String', 'haxe.io.Bytes'):
                    continue
                names = [n.lstrip('?') for n in kids[0].get('a', '').split(':')]
                if names[0] not in ('path', 'encoded'):
                    continue
                for argument in arguments[1:]:
                    result = received(argument)
                    if result is None or not result.startswith('helix.') or result in STAGE_EXCEPTIONS or result.endswith('Data'):
                        continue
                    name = result.rsplit('.', 1)[1]
                    found.add(f'{path}.{member.tag} returns {name} from a file: name it {name}Data, or list it in STAGE_EXCEPTIONS with why')
    return sorted(found)


def redirects(files):
    """{path: the type it names}: each helix-services typedef marked @:deprecated, from the descriptions."""
    found = {}
    for file in files:
        for node in ET.parse(file).getroot():
            path = node.get('path') or ''
            meta = node.find('meta')
            if node.tag == 'typedef' and path.startswith('helix.services.') and meta is not None \
                    and any(m.get('n') == ':deprecated' for m in meta) and len(node) and node[0].get('path'):
                found[path] = node[0].get('path')
    return found


def redirected(named, warnings):
    """Rule 11's problems: the libraries' uses of a redirect (the compiler's warnings) and the full paths of one elsewhere."""
    import subprocess
    found = set()
    if not named:
        return []
    short = {path.rsplit('.', 1)[1]: path for path in named}
    for line in ''.join(warnings).splitlines():
        match = re.search(r'^(.*?):(\d+): .*\(WDeprecated\) `(\w+)` is', line)
        if match and match.group(3) in short:
            where = Path(match.group(1))
            where = where.relative_to(ROOT).as_posix() if where.is_absolute() and ROOT in where.parents else match.group(1)
            found.add(f'{where}:{match.group(2)}: uses {short[match.group(3)]}, a redirect: name {named[short[match.group(3)]]}')
    listed = subprocess.run(['git', 'ls-files', '-z', '--cached', '--others', '--exclude-standard'], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split('\0')
    modules = {path.replace('.', '/') + '.hx' for path in named}
    full = re.compile(r'\b(' + '|'.join(re.escape(path) for path in sorted(named)) + r')\b(?!\w)')
    for relative in sorted(set(listed)):
        if not relative.endswith(TEXT_SUFFIXES) or any('/' + part in '/' + relative for part in UNREAD) \
                or any(relative.endswith(module) for module in modules):
            continue
        path = ROOT / relative
        if not path.is_file():
            continue
        for number, line in enumerate(path.read_text(encoding='utf-8', errors='replace').splitlines(), 1):
            for match in full.finditer(line):
                found.add(f'{relative}:{number}: names {match.group(1)}, a redirect: name {named[match.group(1)]}')
    return sorted(found)


def hidden(node):
    """Whether a type or member is marked @:noCompletion, a library's own."""
    meta = node.find('meta')
    return meta is not None and any(m.get('n') == ':noCompletion' for m in meta)


def problems():
    with ThreadPoolExecutor(2) as pool:
        described = list(pool.map(describe, ('js', 'cpp')))
    files = [file for file, _ in described]
    named = redirects(files)
    found = counts_and_indices(files) + stages(files) + redirected(named, [warnings for _, warnings in described])
    declared_names = set()
    for path in sorted(p for source in SOURCES for p in source.rglob('*.hx') if p.parent.name.endswith('2d')):
        code = COMMENT.sub('', path.read_text(encoding='utf-8'))
        for name in sorted(set(THREE_D.findall(code))):
            found.append(f'{path.relative_to(ROOT).as_posix()}: names {name}, a 3D type, in 2D code: use or create a neutral type')
    for path in sorted(p for source in SOURCES for p in source.rglob('*.hx')):
        relative = path.relative_to(ROOT).as_posix()
        code = COMMENT.sub('', path.read_text(encoding='utf-8'))
        for name in ON_METHOD.findall(code):
            found.append(f'{relative}: {name} is a method: a call that occurs on its own is a property, var {name}:Null<...->Void>')
        if CLEAR_METHOD.search(code):
            found.append(f'{relative}: a method is named clear: name what it empties, clearX()')
        if HAS_METHOD.search(code):
            found.append(f'{relative}: a method is named has: name what it looks for, hasX()')
        package = path.parent.name
        module = path.stem
        for name in declared(path):
            declared_names.add(name)
            if KIND_INSIDE.search(name):
                found.append(f'{relative}: {name} has its kind before another word: the kind ends the name')
            if name[-2:] in ('2d', '3d') and name[:-2] in PLAIN:
                found.append(f'{relative}: {name} is plain, {PLAIN[name[:-2]]}: name it {name[:-2]}')
            kind = '2d' if package.endswith('2d') else '3d' if package.endswith('3d') else None
            if kind and not name.endswith(kind) and name not in NEUTRAL:
                found.append(f'{relative}: {name} is in helix.{package}: name it {name}{kind}, or list it in NEUTRAL with why')
                continue
            for suffix in ('2d', '3d'):
                if module.endswith(suffix) and not name.endswith(suffix) and name not in NEUTRAL:
                    found.append(f"{relative}: {name} is in {module}'s module: name it {name}{suffix}")
    for name in sorted(set(PLAIN) - (declared_names - {path.rsplit('.', 1)[1] for path in named})):
        found.append(f'PLAIN lists {name}, which the libraries don\'t declare: remove it, or name the type it became')
    return found


def main():
    import cli
    cli.parser(__doc__).parse_args()
    found = problems()
    for line in found:
        print(line)
    print(f'check_names: {"ok" if not found else f"{len(found)} name(s) against the rules"}')
    return 1 if found else 0


if __name__ == '__main__':
    sys.exit(main())
