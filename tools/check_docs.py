"""List the libraries' public types and members that don't have a doc comment (docs/CONVENTIONS.md), and fail if there are any; fail if a
doc comment's note ("Note that ...") isn't in italics; fail if a comment or a string uses give or take (given, takes, gives ...) where it
means provided, accepts or returns; fail if a comment or a string uses no-negation ("nothing", "none", "no" before a noun ...) or a
general Germanic verb ("makes", "holds", "keeps" ...), which docs/CONVENTIONS.md's wording rules replace; and fail if the code, the examples, the tools or the docs name the earlier C frameworks (wgrender, libwgf, libwgt): what they
taught is recorded in DECISIONS.md, which may name them, and AGENTS.md, which states where to read them, may too.

Covers each library and engine (libs/<library>/src/helix, engines/<engine>/src/helix). A member that implements an interface's is documented on the
interface, and an override on what it overrides; adapters' internal packages (C bridges) are omitted."""
from pathlib import Path
import re
import sys

ROOT=Path(__file__).resolve().parents[1]
EARLIER=re.compile(r'wgrender|libwgf|libwgt',re.I)
# Where the earlier frameworks' names don't belong: everything a reader reads but the record (DECISIONS.md) and the agents' instructions
# (AGENTS.md, which states where to read them).
SOURCES=sorted(p.relative_to(ROOT).as_posix() for p in ROOT.glob('*/*/src/helix') if p.parts[-4] in ('libs','engines'))
NAMED=['libs','engines','tools','helix.py','README.md','CONTRIBUTING.md','GOALS.md','docs/ARCHITECTURE.md','docs/CONVENTIONS.md','docs/PLATFORM.md','docs/PLAN.md','docs/ROADMAP.md','docs/benchmarks.md']
# A note's paragraph starting without its italics' underscore, at a doc comment's start or a line's.
NOTE=re.compile(r'^[ \t]*(?:/\*\*[ \t]*)?Note that\b',re.M)
# Give and take, in a comment's own words (what's quoted, `code` or "a message", omitted) or a string's (its $interpolations
# omitted), but for raylib's own messages, which helix-raylib prints as raylib does.
GIVE_TAKE=re.compile(r'\b(?:give|gives|given|giving|gave|take|takes|taken|taking|took)\b',re.I)
COMMENT=re.compile(r'"(?:\\.|[^"\\\n])*"|\'(?:\\.|[^\'\\\n])*\'|/\*.*?\*/|//[^\n]*',re.S)
INTERPOLATED=re.compile(r'\$\{[^}]*\}|\$\w+')
RAYLIB_TEXT={"'SYSTEM: [$where] Screenshot taken successfully'",'"WAVE: Failed to get frame count for format conversion"',
            '"SOUND: Failed to get frame count for format conversion"',
            '"FONT: Font is not supported by LoadFontEx/LoadFontFromMemory or no glyphs found, reverted to default font"',
            '"IMAGE: Format is already 16bpp or lower, dithering could have no effect"','"// NOTE: No glyphs.image data provided\\n"'}
QUOTED=re.compile(r'`[^`\n]*`|"[^"\n]*"')
# The words the wording rules replace (docs/CONVENTIONS.md): no-negation, and general Germanic verbs. A property summary's "Gets" (or
# "Gets or sets") stays, as do: a capitalized word inside a sentence or one in capitals (an identifier: None, Keep, GET) or one after
# a dot (IHttp.get); an @param's name and that name in its comment's prose; a word in a file name (none.wav); a fenced code block;
# raylib's own text (its descriptions in vendor/raylib's *_api.json, and RAYLIB_TEXT); a licence; the parity applications' strings,
# which print as ref.c does; a string that contains a file's lines (\n); a table cell reading "none"; and the domain terms in TERMS.
WORDS=re.compile(r'(?<![-\w.])(?:no one|no(?= +[a-z])|nothing|none|nobody|nowhere|neither|nor|'+'|'.join(
    'make makes made making get gets got gotten getting hold holds held holding keep keeps kept keeping ask asks asked asking tell tells told '
    'telling say says said saying hands handed handing want wants wanted wanting let lets letting put puts putting pick picks picked '
    'bring brings brought bringing carry carries carried carrying sits sitting sat wears wearing wore goes went gone going comes came '
    'coming find finds finding sees needs needed needing shows showed showing answers answered answering knows knew'.split())+r')\b(?!\.\w)',re.I)
SENTENCE_START=re.compile(r'(?:^|[.!?]\s+|/\*\*\s*|//\s*|\n\s*\*?\s*|^[\'"])$')
SUMMARY_GETS=re.compile(r'@param\s+\w+(?:\s+Gets(?: or sets)?\b)?|/\*\*\s*Gets(?: or sets)?\b')
FENCED=re.compile(r'```.*?```',re.S)
LICENCE=re.compile(r'Permission is hereby granted|public domain',re.I)
# A body put to sleep (Box2D's and Jolt's term); picking (selecting with a pointer); the hold gesture (raylib's GESTURE_HOLD); a
# window shown or hidden (its event); a stick worn by use; the screen fits keep, keep width and keep height (`WindowFit`); and a key,
# button, stick or device a person holds (a key held, a finger holding a stick, a phone held upright), which is literal.
TERMS=re.compile(r'\b(?:puts?|putting|Putting|Puts) (?:a body |the body |it |islands |that whole island )?to sleep|\bput to sleep|'
                 r'\bpicking\b|\b(?:a|the) hold\b|\bhold gestures?\b|\bshown, hidden\b|\bworn stick\b|'
                 r'\bkeep(?: width| height)?(?=["\':])|'
                 r'\b(?:fingers?|hands?) (?:holding|holds?|held)\b|\bheld by (?:a|any) finger\b|\bwhile held\b|'
                 r'\b(?:holding|holds?|held) (?:a |the |any |each )?(?:\w+ )?(?:keys?|buttons?|sticks?|Space)\b|'
                 r'\b(?:keys?|buttons?|sticks?|device|phone)\b[^.;:]{0,40}?\bheld\b')

def raylib_descriptions():
    """raylib's own descriptions, from its API files under vendor, which helix-raylib's doc comments repeat."""
    import json
    found=set()
    def walk(o):
        if isinstance(o,dict):
            for k,v in o.items():
                if k=='description' and isinstance(v,str):found.add(v.strip().rstrip('.'))
                else:walk(v)
        elif isinstance(o,list):
            for v in o:walk(v)
    for path in (ROOT/'engines/raylib/vendor').rglob('*_api.json'):walk(json.loads(path.read_text(encoding='utf-8')))
    return found

def wording(path,found,raylib):
    """The words the wording rules replace in a comment or a string, as (offset, word), what stays omitted."""
    def blank(m):return re.sub(r'[^\n]',' ',m.group(0))
    if found[0] in '"\'':
        if found in RAYLIB_TEXT or ' ' not in found or '\\n' in found or '/parity/' in path.as_posix():return []
        if found[1:-1].strip().rstrip('.') in raylib:return []
        text=INTERPOLATED.sub(blank,found)
    else:
        body=re.sub(r'^/\*\*?|\*/$|^//','',found).strip().rstrip('.')
        if LICENCE.search(found) or body in raylib:return []
        text=TERMS.sub(blank,SUMMARY_GETS.sub(blank,QUOTED.sub(blank,FENCED.sub(blank,found))))
        for name in re.findall(r'@param\s+(\w+)',found):text=re.sub(r'\b'+name+r'\b',lambda m:' '*len(m.group(0)),text)
    text=TERMS.sub(blank,re.sub(r'\|\s*none\s*(?=\|)',blank,text))
    words=[]
    for m in WORDS.finditer(text):
        word=m.group(0)
        if len(word)>1 and word.isupper():continue
        if word[0].isupper() and not SENTENCE_START.search(text[:m.start()]):continue
        words.append((m.start(),word))
    return words

TYPE=re.compile(r'^\s*(?:@:[^\n]*\s)*(?:extern\s+|final\s+|private\s+)*(class|interface|typedef|enum abstract|enum|abstract)\s+(\w+)')
MEMBER=re.compile(r'^\s*(?:@:[\w.]+(?:\([^)]*\))?\s*)*((?:public\s+|static\s+|inline\s+|override\s+|final\s+|extern\s+|dynamic\s+)*)(function|var|final)\s+(\w+)')

def documented(lines,i):
    """Whether the declaration on line i follows a doc comment (metadata lines, and conditional compilation around them, may sit between)."""
    j=i-1
    while j>=0:
        line=lines[j].strip()
        if line=='' or line.startswith('@:') or line.startswith('#'):
            j-=1
            continue
        # A metadata call spread over lines (a list of names): back to its @: line, its parentheses balanced.
        if line.endswith(')') and not line.endswith('*/'):
            depth,k=0,j
            while k>=0:
                depth+=lines[k].count(')')-lines[k].count('(')
                if lines[k].strip().startswith('@:') and depth<=0:break
                k-=1
            if k>=0 and k<j:
                j=k-1
                continue
        break
    return j>=0 and lines[j].rstrip().endswith('*/') and any('/**' in lines[k] for k in range(max(0,j-400),j+1))

def interface_members():
    """Each interface's member names, by interface name."""
    found={}
    for path in (p for d in SOURCES for p in (ROOT/d).rglob('*.hx')):
        text=path.read_text(encoding='utf-8')
        for m in re.finditer(r'^[ \t]*(?:extern\s+|private\s+)*interface\s+(\w+)[^{]*\{(.*?)\n\}',text,re.S|re.M):
            found[m.group(1)]=set(re.findall(r'\b(?:function|var)\s+(\w+)',m.group(2)))
    return found

def main():
    import cli
    cli.parser(__doc__).parse_args()
    interfaces=interface_members();missing=[]
    for path in sorted(p for d in SOURCES for p in (ROOT/d).rglob('*.hx')):
        if '/internal/' in path.as_posix():continue
        lines=path.read_text(encoding='utf-8').splitlines();kind=None;inherited=set();depth=0;comment=False
        for i,line in enumerate(lines):
            # A doc comment's lines are skipped, declarations in a fenced example included.
            if comment:
                comment='*/' not in line;continue
            if '/**' in line and '*/' not in line[line.index('/**'):]:comment=True;continue
            t=TYPE.match(line)
            if t and depth==0:
                kind=t.group(1);inherited=set()
                for name in re.findall(r'\bimplements\s+([\w.]+)',line):inherited|=interfaces.get(name.split('.')[-1],set())
                if not documented(lines,i):missing.append(f'{path.relative_to(ROOT)}:{i+1}: {kind} {t.group(2)}')
            m=MEMBER.match(line) if depth==1 else None
            if m:
                modifiers,name=m.group(1),m.group(3)
                public=kind=='interface' or 'public' in modifiers
                if public and 'override' not in modifiers and name not in inherited and not documented(lines,i):
                    missing.append(f'{path.relative_to(ROOT)}:{i+1}: {name}')
            depth+=line.count('{')-line.count('}')
    for item in missing:print(item)
    print(f'{len(missing)} undocumented',file=sys.stderr)
    named=[]
    for where in NAMED:
        root=ROOT/where
        for path in ([root] if root.is_file() else sorted(p for p in root.rglob('*') if p.is_file() and p.suffix in ('.hx','.py','.cjs','.md','.json','.html') and 'node_modules' not in p.parts)):
            if path.resolve()==Path(__file__).resolve():continue
            for number,line in enumerate(path.read_text(encoding='utf-8',errors='replace').splitlines(),1):
                if EARLIER.search(line):named.append(f'{path.relative_to(ROOT)}:{number}: {line.strip()[:100]}')
    for item in named:print(item)
    if named:print(f'{len(named)} line(s) name the earlier frameworks; they belong in DECISIONS.md and AGENTS.md alone',file=sys.stderr)
    plain=[]
    for path in sorted(p for d in SOURCES for p in (ROOT/d).rglob('*.hx')):
        for m in re.finditer(r'/\*\*.*?\*/',path.read_text(encoding='utf-8'),re.S):
            for note in NOTE.finditer(m.group(0)):
                plain.append(f'{path.relative_to(ROOT)}:{path.read_text(encoding="utf-8")[:m.start()+note.start()].count(chr(10))+1}: a note not in italics')
    for item in plain:print(item)
    if plain:print(f'{len(plain)} note(s) not in italics: _Note that ..._',file=sys.stderr)
    worded=[]
    for path in sorted(p for d in ('libs','engines','tools/haxe') for p in (ROOT/d).rglob('*.hx')):
        text=path.read_text(encoding='utf-8')
        for m in COMMENT.finditer(text):
            found=m.group(0)
            if found[0] in '"\'':
                if found in RAYLIB_TEXT:continue
                words=INTERPOLATED.sub(lambda q:' '*len(q.group(0)),found)
            else:words=QUOTED.sub(lambda q:' '*len(q.group(0)),found)
            for word in GIVE_TAKE.finditer(words):
                worded.append(f'{path.relative_to(ROOT)}:{text[:m.start()+word.start()].count(chr(10))+1}: {word.group(0)}')
    for item in worded:print(item)
    if worded:print(f'{len(worded)} comment(s) or string(s) say give or take: provided, accepts, returns (docs/CONVENTIONS.md)',file=sys.stderr)
    raylib=raylib_descriptions();ruled=[]
    for path in sorted(p for d in ('libs','engines','tools/haxe') for p in (ROOT/d).rglob('*.hx') if 'vendor' not in p.parts):
        text=path.read_text(encoding='utf-8')
        for m in COMMENT.finditer(text):
            for offset,word in wording(path,m.group(0),raylib):
                ruled.append(f'{path.relative_to(ROOT)}:{text[:m.start()+offset].count(chr(10))+1}: {word}')
    for item in ruled:print(item)
    if ruled:print(f'{len(ruled)} word(s) the wording rules replace: not-negation, Latinate verbs (docs/CONVENTIONS.md)',file=sys.stderr)
    sys.exit(1 if missing or named or plain or worded or ruled else 0)

if __name__=='__main__':main()
