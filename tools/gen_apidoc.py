"""Generate the libraries' API reference from their doc comments: as HTML with dox (pinned in dependencies.json) into build/api, and as
Markdown in each library's api/ directory, committed, so the repository contains a readable reference: api/README.md is the library's
index, listing each package's types with their summaries, and each type has a page with its public members, named for it
(engines/gyre/api/Model3d.md), so an agent opens the one type it reads; a library's defines are in defines.md. helix-raylib's pages are a
page for each package instead (PACKAGE_PAGES), laid out as raylib's modules.

The reference is what an application writes against: a type or member marked @:noCompletion is a library's own (an adapter's internals,
checked by tools/check_adapters.py), hidden from the language server and omitted here as dox omits it. Haxe describes the code once per
target (XML), js and cpp; a library's code doesn't have a target conditional, so both must describe the same types with the same public
members, and the tool fails when they differ. The adapters are each one target's: each description contains its own target's (the
compiler indicates which, by the target each package types for), and the reference presents both, each marked with its target. The HTML
is generated from one description, js's with cpp's adapters added, so dox doesn't have anything to mark as one target's. Of the tools
(helix.platform.tools), which execute in the compiler, it presents ShaderCompiler, whose compile an application calls: a macro, its
signature from the compiler's macro context (tools/haxe/Fields.hx), as Haxe's description types a macro's arguments as Dynamic.
helix-raylib's facades (Raylib, Raymath, Rlgl and the extras modules) are laid out as tools/gen_raylib.py specifies: their members under
headings, and what refuses to compile listed apart. Raylib, Raymath, Rlgl and Raygui each have pages of their own in engines/raylib/api/,
Raylib's one for each of raylib's modules (core.md, shapes.md and the rest) and one for its constants. Code is read through the compiler,
never as text (docs/CONVENTIONS.md, Tools). A @:structInit class is presented as the object an application writes, each field with its
default. --check regenerates the Markdown in memory and fails when a library's api/ differs, so a change to a doc comment is committed
with its reference (helix.py test runs it). A library's llms.txt, its one-page summary for agents, is compared with the reference in both
runs: a signature it gives is a line of the reference, a type it names is a library's, and a page it links exists. An engine whose
llms.txt is an index (FULL, Gyre) links every type's page, and has two files beside it, generated and checked with the pages: llms-medium.txt,
its llms.txt and its guides, and llms-full.txt, its llms.txt and every type's page.
--check --library helix-services, given once for each library, describes only those libraries' packages and checks only their api/ and
llms.txt (helix.py test gives the libraries it selected). A name of another library is then read from that library's committed api/."""
import json
import re
import os
from pathlib import Path
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
import pins  # noqa: E402
from check_layers import LAYERS  # noqa: E402
pins.use_haxelib()
OUT=ROOT/'build/api'
# The adapters: each compiles on its own target alone, so each target's description contains its own, and the reference presents both.
ADAPTERS='helix.platform.adapters'
# What the reference states of its targets, once.

# The company and product every application names (ApplicationName), which the adapters' code reads as it's typed.
NAMED=['-D','helix-company=helix','-D','helix-product=apidoc']

def types_for(package,target):
    """Whether a package types for a target, as the compiler reports."""
    out=['-js',str(OUT/'probe.js')] if target=='js' else ['-cpp',str(OUT/'probe-cpp')]
    ran=subprocess.run(['haxe',*sum((['-lib',name] for name in pins.LIBRARIES),[]),'--macro',f"include('{package}')",*NAMED,'--no-output',*out],cwd=ROOT,capture_output=True,text=True)
    return ran.returncode==0

ADAPTER_TARGETS={}
# Every macro function's signature, and helix-raylib's facades' layout (tools/gen_raylib.py), read as the reference is generated.
MACROS={}
LAYOUT={}

def adapter_packages(target):
    """The adapters' packages for one target: those the compiler types for it. Each types for one target alone, the browser's (js) or
    native (cpp); one that doesn't type for exactly one target stops the reference."""
    if not ADAPTER_TARGETS:
        packages=[f'{ADAPTERS}.{d.parent.name}.{d.name}' for d in sorted((ROOT/'libs/platform/src/helix/platform/adapters').glob('*/*/')) if d.parent.name!='shared']
        OUT.mkdir(parents=True,exist_ok=True)
        with ThreadPoolExecutor(8) as pool:
            found=list(pool.map(lambda p:(p,types_for(p,'js'),types_for(p,'cpp')),packages))
        for package,js,cpp in found:
            if js==cpp:
                which='types for both targets' if js else "doesn't type for either target"
                sys.exit(f'gen_apidoc: {package} {which}; an adapter is for one')
            ADAPTER_TARGETS[package]='js' if js else 'cpp'
    return [p for p,t in ADAPTER_TARGETS.items() if t==target]

def describe(target,libraries=None):
    """Haxe's XML description of libraries' packages (every library's without libraries) for one target, with that target's adapters
    when they include helix-platform. A type of another library is described too when theirs refer to it."""
    if libraries is None:libraries=list(pins.LIBRARIES)
    output=OUT/'xml'/f'{target}.xml';output.parent.mkdir(parents=True,exist_ok=True)
    # The tools run in the compiler or Haxe's interpreter, not on a target; an application meets ShaderCompiler alone, its compile a
    # macro.
    ignore=[ADAPTERS+'*','helix.platform.tools']
    roots=roots_of(libraries)
    args=['haxe',*sum((['-lib',name] for name in pins.LIBRARIES),[]),'-xml',str(output),'-D','doc-gen',*NAMED,'--no-output']
    for root in roots:args+=['--macro',f"include('{root}',true,["+",".join(f"'{p}'" for p in ignore)+"])"]
    if 'helix-platform' in libraries:
        args+=['helix.platform.tools.ShaderCompiler']
        for package in adapter_packages(target):args+=['--macro',f"include('{package}')"]
    args+=['-js',str(OUT/'unused.js')] if target=='js' else ['-cpp',str(OUT/'unused-cpp')]
    subprocess.run(args,cwd=ROOT,check=True)

def hidden(node):
    """Whether a type or member is marked @:noCompletion, the engine's own."""
    meta=node.find('meta')
    return meta is not None and any(m.get('n')==':noCompletion' for m in meta)

def public_types(file):
    """A target's XML description's documented types: helix's public ones not hidden, {path: node} (a module's private types have a
    path through the module, helix.asset._AssetService.Attempt)."""
    return {n.get('path'):n for n in ET.parse(file).getroot()
        if (n.get('path') or '').startswith('helix.') and '._' not in n.get('path') and n.get('private')!='1' and not hidden(n)}

def hidden_paths(file):
    """The paths of a description's hidden types: helix's marked @:noCompletion."""
    return {n.get('path') for n in ET.parse(file).getroot() if (n.get('path') or '').startswith('helix.') and hidden(n)}

def leaks(file):
    """Each visible member whose signature names a hidden type, 'Type.member: Hidden', so the reference never points at what it omits:
    such a member is the engine's too (hide it, or declare it private), or the type isn't. An optional argument may: a game omits it."""
    secret=hidden_paths(file);found=[]
    def named(node):
        for e in node.iter():
            if e.get('path') in secret:yield e.get('path')
    def signature(member):
        """What a game meets of a member: its type, but for a method's optional arguments (omitted, as a GPU or an adapter for tests)."""
        kids=[c for c in member if c.tag not in ('haxe_doc','meta')]
        if not kids:return []
        t=kids[0]
        if member.get('set')!='method' or t.tag!='f':return [t]
        names=t.get('a','').split(':') if t.get('a') else [];parts=list(t)
        return [k for n,k in zip(names,parts[:-1]) if not n.startswith('?')]+parts[-1:]
    for path,node in sorted(public_types(file).items()):
        for member in node:
            if member.tag in ('haxe_doc','meta') or member.get('public')!='1' or hidden(member):continue
            for name in sorted({n for part in signature(member) for n in named(part)}):found.append(f'{path}.{member.tag}: {name}')
    return found

def adapter(path):
    """Whether a type is an adapter's, described on its own target alone."""
    return path.startswith(ADAPTERS+'.')

def roots_of(libraries):
    """The package roots libraries own (check_layers' LAYERS): helix.services for helix-services."""
    return [root for library,_,owned,_ in LAYERS if library in libraries for root in owned]

def within(path,roots):
    """Whether a type's path is in one of the package roots."""
    return any(path.startswith(root+'.') for root in roots)

def same_on_both(js,cpp,roots):
    """Fails unless both targets describe the same documented types of the package roots, each with the same public members as written;
    the adapters aside. A type of another library is described where a target's code refers to it, which may differ between targets."""
    a={p:n for p,n in public_types(js).items() if not adapter(p) and within(p,roots)}
    b={p:n for p,n in public_types(cpp).items() if not adapter(p) and within(p,roots)}
    differ=[f'{p}: only on {"js" if p in a else "cpp"}' for p in sorted(set(a)^set(b))]
    for path in sorted(set(a)&set(b)):
        known=set(a)
        ma={m[:2] for m in (member_lines(c,known) for c in a[path]) if m};mb={m[:2] for m in (member_lines(c,known) for c in b[path]) if m}
        differ+=[f'{path}: {sig} only on {"js" if (sig,d) in ma else "cpp"}' for sig,d in sorted(ma^mb)]
    if differ:
        sys.exit('gen_apidoc: js and cpp describe the API differently (engine code doesn\'t have a target conditional):\n  '+'\n  '.join(differ))

# The packages whose classes of static calls each receive a page of their own, with the types only they take: helix-raylib's extras, each
# imported apart, so a reader opens the one it uses.
SPLIT={'helix.raylib.extras'}

def split(package,types,entries,texts):
    """A split package's pages: each class of static calls first, then the package's other types each after the first of those classes
    whose section names it, and a type that those sections don't name on a page of its own."""
    def calls(path):
        node=types[path]
        fields=[f for f in node if f.tag not in ('haxe_doc','meta','extends','implements')]
        return node.tag=='class' and fields and all(f.get('static')=='1' for f in fields)
    sections=list(zip([t for t,_ in entries],[h for _,h in entries],texts))
    pages={short(t):[(t,h,x)] for t,h,x in sections if calls(t)}
    left=[s for s in sections if not calls(s[0])]
    def names(text,t):return re.search(r'\b'+re.escape(short(t))+r'\b',text)
    # A type is placed after the class whose section names it; one named only by a type already placed (VirtualButtonOptions, by
    # VirtualGamepadOptions) is placed with that type, in later passes.
    while left:
        placed=[]
        for t,h,x in left:
            owner=next((name for name,members in pages.items() if names(members[0][2],t)),None) or \
                next((name for name,members in pages.items() for m in members[1:] if names(m[2],t)),None)
            if owner:pages[owner].append((t,h,x));placed.append(t)
        if not placed:
            for t,h,x in left:pages[short(t)]=[(t,h,x)]
            break
        left=[s for s in left if s[0] not in placed]
    return sorted(pages.items())

def summary(section):
    """A type's section's first sentence: its summary, for an index line."""
    paragraphs=[p for p in section.split('\n\n') if p and not p.startswith(('#','*','```'))]
    return re.split(r'(?<=\.)\s',paragraphs[0].replace('\n',' '),1)[0] if paragraphs else ''

def anchor(heading):
    """The anchor GitHub gives a heading: lower case, its spaces as hyphens, its other punctuation dropped."""
    return re.sub(r'[^\w\- ]','',heading.lower()).replace(' ','-')

def heading(path,node):
    """A type's section's heading: its name with its type parameters."""
    params=node.get('params','')
    return short(path)+(f'<{params.replace(":",", ")}>' if params else '')

def short(path):
    """A type's name without its package."""
    return path.rsplit('.',1)[-1]

def page_package(path):
    """The package a type is listed under in its library's index, and whose page it's on in PACKAGE_PAGES: its own, the adapters' all
    under one."""
    return ADAPTERS if adapter(path) else path.rsplit('.',1)[0]

# The libraries whose pages are a page for each package: helix-raylib's, laid out as raylib's modules (gen_raylib), where a raylib user
# looks a call up. Every other library's type has a page of its own, api/<Type>.md, so an agent opens the one type it reads.
PACKAGE_PAGES={'helix.raylib'}

def per_type(path):
    """Whether a type (or a package's types) has a page of its own: its library isn't one of PACKAGE_PAGES."""
    return '.'.join(path.split('.')[:2]) not in PACKAGE_PAGES

def type_file(path):
    """The Markdown file a type is on, from the checkout's root: its own page in its library's api/ directory (helix.gyre.Model3d is
    engines/gyre/api/Model3d.md), or its package's page."""
    if per_type(path):return (pins.LIBRARIES['helix-'+path.split('.')[1]].relative_to(ROOT)/'api'/f'{short(path)}.md').as_posix()
    return package_file(page_package(path))

def package_file(package):
    """The Markdown file a package's page is, from the checkout's root: in its library's api/ directory, types.md for the library's own
    package and the rest by their names below it (helix.services.audio is libs/services/api/audio.md)."""
    parts=package.split('.')
    return (pins.LIBRARIES['helix-'+parts[1]].relative_to(ROOT)/'api'/('types.md' if len(parts)==2 else '-'.join(parts[2:])+'.md')).as_posix()

# The helix types a page's signatures name, gathered as type_text writes them: a page lists the imports of those of another library.
SIGNED=set()

def type_text(node,known):
    """A type as Haxe writes it, from the XML's type element, helix's own types by their short names (the index locates them)."""
    tag=node.tag
    if tag in ('c','x','t','e'):
        path=node.get('path');params=[type_text(c,known) for c in node]
        if path.startswith('helix.'):SIGNED.add(path)
        # A method's type parameter arrives as '<method>.T': written as Haxe writes it, T.
        head,_,last=path.rpartition('.')
        method=head and '.' not in head and head[:1].islower() and head not in ('haxe','sys','js','cpp','eval','hl','helix')
        name=last if method else short(path) if path.startswith('helix.') else path
        return name+(f'<{", ".join(params)}>' if params else '')
    if tag=='d':return 'Dynamic'
    if tag=='f':
        names=node.get('a','').split(':') if node.get('a') else []
        kids=list(node);ret=type_text(kids[-1],known) if kids else 'Void'
        args=[(f'{n}:' if n else '')+type_text(k,known) for n,k in zip(names,kids[:-1])] if names and names!=[''] else [type_text(k,known) for k in kids[:-1]]
        return '('+', '.join(args)+') -> '+ret if len(args)!=1 or ':' in (args[0] if args else '') else f'{args[0]} -> {ret}'
    if tag=='a':
        return '{'+', '.join(f'{c.tag}:{type_text(list(c)[0],known)}' for c in node if len(c))+'}'
    return node.tag

TAG=re.compile(r'^\s*@(param|return|returns|throws|exception|see|since|deprecated)\s+(.*)$')

def doc_parts(node):
    """A doc comment as (summary, remarks, tags): the first paragraph, the paragraphs after it (fenced code retained as written, a list
    an item a line, prose joined), and the Javadoc-style tags at the end, each (name, value, text); value is the parameter's name for param and throws."""
    d=node.find('haxe_doc')
    if d is None or not (d.text or '').strip():return '','',[]
    raw=[l.rstrip() for l in d.text.strip().split('\n')]
    # A fenced block's lines retain their indentation past the opening fence's, so its code reads as written.
    lines=[];prefix=None
    for line in raw:
        if line.strip().startswith('```'):
            prefix=None if prefix is not None else line[:len(line)-len(line.lstrip())]
            lines.append(line.strip())
        elif prefix is not None:lines.append(line[len(prefix):] if line.startswith(prefix) else line.lstrip())
        else:lines.append(line.strip())
    tags=[];body=[]
    for line in lines:
        m=TAG.match(line)
        if m:
            name,text=m.groups();value=None
            if name in ('param','throws','exception'):
                value,_,text=text.partition(' ');text=text.strip()
            tags.append((name,value,text))
        elif tags and line:tags[-1]=(tags[-1][0],tags[-1][1],tags[-1][2]+' '+line)
        else:body.append(line)
    # Paragraphs: blank lines apart; a fenced block is one paragraph, its lines retained.
    paragraphs=[];fence=False
    for line in body:
        if line.startswith('```'):
            fence=not fence
            if fence:paragraphs.append([line])
            else:paragraphs[-1].append(line)
        elif fence:paragraphs[-1].append(line)
        elif not line:
            if paragraphs and paragraphs[-1]:paragraphs.append([])
        else:
            if not paragraphs:paragraphs.append([])
            paragraphs[-1].append(line)
    paragraphs=['\n'.join(p) if p and p[0].startswith('```') else listed(p) if p and p[0].startswith('- ') else ' '.join(p) for p in paragraphs if p]
    return (paragraphs[0] if paragraphs else ''),'\n\n'.join(paragraphs[1:]),tags

def listed(lines):
    """A list's lines as its items, each on a line of its own, a line that doesn't start an item joined to the one before."""
    items=[]
    for line in lines:
        if line.startswith('- ') or not items:items.append(line)
        else:items[-1]+=' '+line
    return '\n'.join(items)

def doc_text(node):
    """A doc comment's summary, one paragraph."""
    return doc_parts(node)[0]

def tag_lines(tags):
    """The tags as Markdown list items: a parameter by name, the return as 'returns', an exception as 'throws' and its type."""
    return [f'- `{v}`: {t}' if n=='param' else f'- throws `{v}`: {t}' if n in ('throws','exception') else f'- {"returns" if n in ("return","returns") else n}: {t}' for n,v,t in tags]

def doc_lines(node,indent=''):
    """A doc comment as Markdown lines after its summary: the tags as a list, then the remarks, each line indented."""
    _,remarks,tags=doc_parts(node)
    lines=tag_lines(tags)
    if remarks:lines+=(['']+remarks.split('\n') if lines else remarks.split('\n'))
    return [indent+l if l else '' for l in lines]

def macro_signatures(roots):
    """Every macro function's signature, {(class, name): signature}, as declared: the description doesn't assign a macro function a line
    and types its arguments as Dynamic, so the classes with a static without a line are compiled once more with tools/haxe/Fields.hx's
    build macro, which reads their fields as the compiler parsed them. Its ExprOf<T> arguments are presented as the T the application
    passes and its result as the T the application receives, a bare Expr, which doesn't return anything to the application, as Void; a
    last Array<Expr>, which takes any arguments, as ...name. Only the classes in the package roots are read."""
    root=ET.parse(OUT/'xml/js.xml').getroot()
    classes=sorted(c.get('path') for c in root if c.tag=='class' and c.get('interface')!='1' and within(c.get('path') or '',roots)
                   and any(f.get('static')=='1' and f.get('set')=='method' and f.get('line') is None for f in c))
    if not classes:return {}
    fields=OUT/'xml/macro-fields.json'
    subprocess.run(['haxe',*sum((['-lib',name] for name in pins.LIBRARIES),[]),*classes,'-cp',str(ROOT/'tools/haxe'),
                    '--macro',f'Fields.write("{fields.as_posix()}", {json.dumps(classes)})','-D','doc-gen',*NAMED,'--no-output','-js',str(OUT/'unused.js')],cwd=ROOT,check=True)
    shown=lambda t:short_types(re.sub(r'^ExprOf<(.*)>$',r'\1',t or 'Dynamic'))
    out={}
    for f in json.loads(fields.read_text(encoding='utf-8')):
        if not f['isMacro']:continue
        # A last Array<Expr> takes any arguments, a macro's rest, presented as ...name.
        rest=f['args'] and re.fullmatch(r'Array<(haxe\.macro\.)?Expr>',f['args'][-1]['type'] or '')
        args=', '.join(('...'+a['name'] if rest and i==len(f['args'])-1 else ('?' if a['optional'] and not a['value'] else '')+a['name']+':'+shown(a['type'])+(f' = {a["value"]}' if a['value'] else '')) for i,a in enumerate(f['args']))
        result='Void' if f['result'] in ('Expr','haxe.macro.Expr',None) else shown(f['result'])
        out[(f['owner'],f['name'])]=f'{"static " if f["isStatic"] else ""}macro function {f["name"]}({args}):{result}'
    return out

def short_types(text):
    """A type's text with helix's types by their short names, as the reference writes them."""
    return re.sub(r'\bhelix(?:\.\w+)*\.([A-Z]\w*)',r'\1',text)

def member_lines(member,known,instance=()):
    """A public member as a Haxe signature and its doc, or None for a private one or the meta; instance names an abstract's properties,
    statics of its implementation whose accessors take the value."""
    # An abstract's constructor, its implementation's _new, which the compiler hides itself: presented as the new an application calls.
    constructor=member.tag=='_new' and bool(instance)
    if member.tag in ('haxe_doc','meta') or member.get('public')!='1' or hidden(member) and not constructor:return None
    name='new' if constructor else member.tag;static='' if constructor else 'static ' if member.get('static')=='1' else ''
    kids=[c for c in member if c.tag not in ('haxe_doc','meta')]
    if not kids:return None
    t=kids[0]
    if name in instance:static=''
    # An inline method is a variable of a function type: written as the method it is.
    if (member.get('set')=='method' or member.get('get')=='inline') and t.tag=='f':
        names=t.get('a','').split(':') if t.get('a') else [];values=(t.get('v') or '').split(':') if t.get('v') else []
        parts=list(t);ret=type_text(parts[-1],known) if parts else 'Void'
        # An abstract's method is a static of its implementation taking the value first, as this: written as the game calls it.
        if names[:1]==['this']:names,parts,values,static=names[1:],parts[1:],values[1:],''
        args=[]
        for i,(n,k) in enumerate(zip(names,parts[:-1])):
            v=values[i] if i<len(values) else ''
            ty=type_text(k,known)
            # An optional argument is nullable as written; the compiler's XML wraps a typedef's in Null<> on Windows and not elsewhere.
            if n.startswith('?') and ty.startswith('Null<') and ty.endswith('>'):ty=ty[5:-1]
            # A rest argument as the application writes it, not the Rest<T> it compiles to.
            if ty.startswith('haxe.Rest<') and ty.endswith('>'):n,ty='...'+n,ty[10:-1]
            args.append(f'{n}:{ty}'+(f' = {v}' if v else ''))
        sig=f'{static}function {name}({", ".join(args)})'+('' if name=='new' else f':{ret}')
    else:
        # A property's access as its source declares it: accessor is get or set, and a read-only one with a getter (null or never alike
        # from outside) reads (get, never).
        get=member.get('get','default');setter=member.get('set','default')
        get={'accessor':'get'}.get(get,get);setter={'accessor':'set'}.get(setter,setter)
        if get=='get' and setter=='null':setter='never'
        access='' if (get,setter)==('default','default') else f'({get}, {setter})'
        final_='final ' if member.get('final')=='1' else 'var '
        # A constant: inline, read-only.
        if (get,setter)==('inline','null'):final_,access='inline var ',''
        sig=f'{static}{final_}{name}{access}:{type_text(t,known)}'
    return sig,doc_text(member),member

def forms(body):
    """A type's members, an overloaded one followed by its other forms, which the compiler's XML nests in the first (overloads)."""
    for member in body:
        yield member
        others=member.find('overloads')
        for other in ([] if others is None else others):
            if member.get('static')=='1':other.set('static','1')
            yield other

def member_block(members):
    """Members as one block of signatures, then each one's doc."""
    lines=['```haxe']+[sig for sig,_,_ in members]+['```','']
    for sig,d,node_ in members:
        if d:
            lines.append(f'- `{sig.split("(")[0].split(":")[0].split()[-1]}`: {d}')
            lines+=doc_lines(node_,'  ')
    return lines+['']

def sectioned(members,layout=None):
    """A class's members: in one block, or, when helix-raylib's generator lays the class out (tools/gen_raylib.py, a facade), a block under
    each heading, and the members that refuse to compile as lists of names, those helix-raylib won't have apart from those it hasn't yet."""
    if not layout:return member_block(members)
    named,refused=layout
    skipped={n for kind in refused.values() for n in kind}
    groups={};order=[]
    for sig,d,n in members:
        if n.tag in skipped:continue
        key=named.get(n.tag,'')
        if key not in groups:groups[key]=[];order.append(key)
        groups[key].append((sig,d,n))
    lines=[]
    for key in order:lines+=([f'### {key}',''] if key else [])+member_block(groups[key])
    if refused['unsupported']:
        lines+=['### Unsupported in helix-raylib','','Each of these is raylib\'s name (or emscripten\'s, which raylib\'s web applications call), and a call to it is unsupported, its message stating what to use instead.','',
                ', '.join(f'`{n}`' for n in refused['unsupported'])+'.','']
    if refused['unimplemented']:
        lines+=['### Not in helix-raylib yet','','Each of these is raylib\'s name, and a call to it doesn\'t compile, stating so.','',
                ', '.join(f'`{n}`' for n in refused['unimplemented'])+'.','']
    return lines

# helix-raylib's facades at its package's top (Raylib, Raymath, Rlgl, Raygui) are long, so each is a page of its own beside the library's
# README.md, which retains its description and links it; Raylib's is a page for each of raylib's modules (rcore's is core.md) and one for its
# constants. By page, from the checkout's root.
PAGES={}

def paged(path,members):
    """A facade's members on pages of their own (PAGES); returns what its library's README.md displays of them: the pages, and what
    refuses to compile."""
    named,refused=LAYOUT[path]
    folder=Path(package_file(path.rsplit('.',1)[0])).parent
    groups=[['',[]]]
    for line in sectioned(members,(named,{'unsupported':[],'unimplemented':[]})):
        if line.startswith('### '):groups.append([line[4:],[]])
        else:groups[-1][1].append(line)
    pages={}
    for title,lines in groups:
        if not lines:continue
        module=re.match(r'r(\w+): ',title) if short(path)=='Raylib' else None
        name=module.group(1) if module else 'constants' if short(path)=='Raylib' else short(path).lower()
        page=pages.setdefault(name,{'titles':[],'lines':[]})
        page['titles'].append(title)
        page['lines']+=lines if module or short(path)!='Raylib' and len(groups)<=2 else ([f'## {title}',''] if title else [])+lines
    links=[]
    for name,page in pages.items():
        heading=short(path) if short(path)!='Raylib' else page['titles'][0] if name!='constants' else 'Raylib\'s constants'
        PAGES[(folder/f'{name}.md').as_posix()]='\n'.join([f'# {heading}','','[Back to the library](README.md)','']+page['lines']).rstrip('\n')+'\n'
        links.append(f'- [{name}.md]({name}.md): {heading}')
    out=['Its members are on their own pages:','']+links if len(links)>1 else [f'Its members are on their own page: [{name}.md]({name}.md).']
    return out+['']+sectioned([],(named,refused))

# The sections of Raylib's functions in the HTML, one for each of raylib's modules as its cheatsheet has them: each one's name and the
# sections of gen_raylib's Raylib.hx whose functions it contains (a module's own and the calls helix-raylib writes in place of its calls that wait).
RAYLIB_MODULES=(('core',('RCore','RWindowAsync','RFilesAsync','RCompiledShaders')),('shapes',('RShapes',)),('textures',('RTextures','RTexturesAsync')),
    ('text',('RText','RTextAsync')),('models',('RModels','RModelsAsync')),('audio',('RAudio','RAudioAsync')))
# raylib 5.5's groups of functions, as raylib.h's comments head them less 'functions' and '-related' (its misc. functions by the
# comments within them): each group's first function, its heading and its module.
RAYLIB_GROUPS=(('InitWindow','Window','core'),('ShowCursor','Cursor','core'),
    ('ClearBackground','Drawing','core'),('LoadVrStereoConfig','VR stereo config for VR simulator','core'),
    ('LoadShader','Shader management','core'),('GetScreenToWorldRay','Screen-space','core'),
    ('SetTargetFPS','Timing','core'),('SwapScreenBuffer','Custom frame control','core'),
    ('SetRandomSeed','Random values generation','core'),('TakeScreenshot','Screenshots, config flags and URLs','core'),
    ('TraceLog','Logging and memory','core'),('SetTraceLogCallback','Custom callbacks','core'),
    ('LoadFileData','Files management','core'),('FileExists','File system','core'),
    ('IsKeyPressed','Input: keyboard','core'),('IsGamepadAvailable','Input: gamepads','core'),
    ('IsMouseButtonPressed','Input: mouse','core'),('GetTouchX','Input: touch','core'),
    ('SetGesturesEnabled','Gestures and touch handling','core'),('UpdateCamera','Camera system','core'),
    ('SetShapesTexture','Basic shapes drawing','shapes'),('DrawSplineLinear','Splines drawing','shapes'),
    ('GetSplinePointLinear','Spline segment point evaluation','shapes'),
    ('CheckCollisionRecs','Basic shapes collision detection','shapes'),('LoadImage','Image loading','textures'),
    ('GenImageColor','Image generation','textures'),('ImageCopy','Image manipulation','textures'),
    ('ImageClearBackground','Image drawing','textures'),('LoadTexture','Texture loading','textures'),
    ('GenTextureMipmaps','Texture configuration','textures'),('DrawTexture','Texture drawing','textures'),
    ('ColorIsEqual','Color/pixel','textures'),('GetFontDefault','Font loading/unloading','text'),
    ('DrawFPS','Text drawing','text'),('SetTextLineSpacing','Text font info','text'),
    ('LoadUTF8','Text codepoints management','text'),('TextCopy','Text strings management','text'),
    ('DrawLine3D','Basic geometric 3D shapes drawing','models'),('LoadModel','Model management','models'),
    ('DrawModel','Model drawing','models'),('UploadMesh','Mesh management','models'),
    ('GenMeshPoly','Mesh generation','models'),('LoadMaterials','Material loading/unloading','models'),
    ('LoadModelAnimations','Model animations loading/unloading','models'),('CheckCollisionSpheres','Collision detection','models'),
    ('InitAudioDevice','Audio device management','audio'),('LoadWave','Wave/Sound loading/unloading','audio'),
    ('PlaySound','Wave/Sound management','audio'),('LoadMusicStream','Music management','audio'),
    ('LoadAudioStream','AudioStream management','audio'))
# Where a call of helix-raylib's own is placed that isn't raylib's call and Async: after the call named.
RAYLIB_AFTER={'GetMouseRay':'GetScreenToWorldRay','LoadSavedFileDataAsync':'SaveFileData','LoadSavedFileTextAsync':'SaveFileText',
    'SavedFileExistsAsync':'FileExists','LoadCompiledShader':'LoadShaderFromMemory','LoadCompiledShaderAsync':'LoadCompiledShader',
    'LoadCompiledShaderFromMemory':'LoadCompiledShaderAsync','CompileShaderFile':'LoadCompiledShaderFromMemory'}
# The calls helix-raylib refuses that raylib.h doesn't declare, a group at the end of a module: each group's prefix, heading and module.
RAYLIB_OTHERS=(('emscripten_','Emscripten (emscripten.h)','core'),)
# What for_dox wrote: Raylib's modules in order, each with its groups' headings, each by the first function under it
# ([(module, [(function, heading)])]), and its constants' groups, each by the first constant under it ([(constant, heading)]).
RAYLIB_SECTIONS=[]
RAYLIB_CONSTANTS=[]

def for_dox(source,output):
    """The description dox reads: source's, with Raylib's functions in raylib's order: by module (RAYLIB_MODULES), then raylib.h's
    order, the ones helix-raylib refuses among them, each call written in place of one right after it, and the calls raylib.h doesn't
    declare in groups of their own (RAYLIB_OTHERS). RAYLIB_SECTIONS contains the modules and their groups, RAYLIB_CONSTANTS the
    constants' groups. As text, as merged() is."""
    import gen_raylib
    text=source.read_text(encoding='utf-8')
    named,_=LAYOUT['helix.raylib.Raylib']
    raylib=re.search(r'^\t<class path="helix\.raylib\.Raylib" [^>]*file="([^"]*)">\n(.*?)^\t</class>\n',text,re.M|re.S)
    order=[f['name'] for f in json.loads((ROOT/'engines/raylib/vendor/raylib/raylib_api.json').read_text(encoding='utf-8'))['functions']]
    index={name:i for i,name in enumerate(order)}
    starts=[(index[first],heading,module) for first,heading,module in RAYLIB_GROUPS]
    def group(name):
        return max((s for s in starts if s[0]<=index[name]),default=None)
    titles={title:name for name,title in gen_raylib.TARGETS['Raylib.hx'][0]}
    module_of={section:where for where,sections in RAYLIB_MODULES for section in sections}
    def parent(name):
        return name[:-len('Async')] if name.endswith('Async') and name[:-len('Async')] in index else RAYLIB_AFTER.get(name)
    members={module:{} for module,_ in RAYLIB_MODULES}
    kept=raylib.group(2)
    def other(name):
        return next((o for o in RAYLIB_OTHERS if name.startswith(o[0])),None)
    def module(name):
        # raylib's call in its group's module, as raylib.h groups it; a call of helix-raylib's own beside the call it's written for.
        if other(name):
            return other(name)[2]
        while name not in index and parent(name):
            name=parent(name)
        return group(name)[2] if name in index and group(name) else None
    for member in re.finditer(r'^\t\t<(\w+)\b(?:[^>]*?/>|[^>]*>.*?</\1>)\n',raylib.group(2),re.M|re.S):
        name=member.group(1)
        if module_of.get(titles.get(named.get(name))) is None and name not in index and name not in RAYLIB_AFTER and not other(name):
            continue
        where=module(name)
        if where is None:
            sys.exit(f'gen_apidoc: {name} has no place among Raylib\'s modules')
        members[where][name]=member.group(0);kept=kept.replace(member.group(0),'',1)
    for name,_ in gen_raylib.TARGETS['Raylib.hx'][0]:
        # The module class's own description gives way to Raylib's sections.
        text=re.sub(r'^\t<class path="helix\.raylib\.modules\.'+name+r'" .*?^\t</class>\n','',text,count=1,flags=re.M|re.S)
    functions=[]
    RAYLIB_SECTIONS.clear()
    for where,_ in RAYLIB_MODULES:
        mine=members[where]
        after={}
        for name in mine:
            if name not in index and not other(name):
                after.setdefault(parent(name),[]).append(name)
        ordered=[]
        def place(name):
            ordered.append(name)
            for child in after.pop(name,[]):
                place(child)
        for name in order:
            if name in mine:
                place(name)
        for prefix,_,_ in RAYLIB_OTHERS:
            ordered+=[n for n in mine if n.startswith(prefix)]
        if after:
            sys.exit(f'gen_apidoc: Raylib\'s {where} has no place for {", ".join(n for kids in after.values() for n in kids)}')
        headings,last=[],None
        for name in ordered:
            here=other(name) or group(name if name in index else next(n for n in reversed(ordered[:ordered.index(name)]) if n in index))
            if here and here!=last:
                headings.append((name,here[1]));last=here
        RAYLIB_SECTIONS.append((where,headings))
        functions+=[mine[n] for n in ordered]
    # The constants by group, in raylib.h's order: its defines, the colors, then its enums.
    enums={gen_raylib.enum_heading(e):i for i,e in enumerate(json.loads((ROOT/'engines/raylib/vendor/raylib/raylib_api.json').read_text(encoding='utf-8'))['enums'])}
    def rank(heading):
        return 0 if heading=="raylib.h's defines" else 1 if heading=='Colors' else 2+enums[heading] if heading in enums else 99
    groups={}
    for member in re.finditer(r'^\t\t<(\w+)\b(?:[^>]*?/>|[^>]*>.*?</\1>)\n',raylib.group(2),re.M|re.S):
        heading=named.get(member.group(1))
        if heading and member.group(0) in kept and 'set="method"' not in member.group(0):
            groups.setdefault(heading,[]).append(member);kept=kept.replace(member.group(0),'',1)
    RAYLIB_CONSTANTS.clear()
    constants=[]
    for heading in sorted(groups,key=rank):
        RAYLIB_CONSTANTS.append((groups[heading][0].group(1),heading))
        constants+=[m.group(0) for m in groups[heading]]
    text=text.replace(raylib.group(0),raylib.group(0).replace(raylib.group(2),''.join(constants+functions)+kept),1)
    output.write_text(text,encoding='utf-8')

def merged(js,cpp,output):
    """One description from both targets': js's, and cpp's adapters; writes it to output, the description the reference is generated
    from. Merged as Haxe wrote them, as text: ElementTree would rewrite what dox reads (an empty haxe_doc, CDATA)."""
    blocks=[m.group(0) for m in re.finditer(r'^\t<(class|enum|typedef|abstract) path="'+re.escape(ADAPTERS)+r'\..*?^\t</\1>\n',cpp.read_text(encoding='utf-8'),re.M|re.S)]
    expected=sum(1 for n in ET.parse(cpp).getroot() if adapter(n.get('path') or ''))
    if len(blocks)!=expected:sys.exit(f'gen_apidoc: found {len(blocks)} of the {expected} native adapter types in {cpp.name}')
    text=js.read_text(encoding='utf-8')
    output.write_text(text[:text.rindex('</haxe>')]+''.join(blocks)+'</haxe>\n',encoding='utf-8')

def markdown(xml,native=frozenset()):
    """The Markdown files from an XML description: {relative path: text}. native contains the native adapters' paths, the rest the browser's."""
    types=public_types(xml)
    known=set(types);secret=hidden_paths(xml)
    files={};index={}
    for path in sorted(types):
        node=types[path];name=short(path);header=heading(path,node);SIGNED.clear()
        kind='interface' if node.get('interface')=='1' else {'class':'class','enum':'enum','typedef':'typedef','abstract':'abstract'}[node.tag]
        # What it extends and implements, by name: an interface's base, an adapter's interface. A hidden base is the engine's own,
        # omitted.
        above={word:[e for e in node.findall(word) if e.get('path') not in secret] for word in ('extends','implements')}
        parents=''.join(f', {word} '+', '.join(f'`{short(e.get("path"))}`' for e in found) for word,found in above.items() if found)
        # Its source, relative to its page: a link on GitHub and in a checkout alike.
        source=node.get('file','')
        # A library reached through a haxelib dev link is reported by its absolute path: converted to one relative to the checkout.
        if Path(source).is_absolute() and Path(source).resolve().is_relative_to(ROOT.resolve()):source=Path(source).resolve().relative_to(ROOT.resolve()).as_posix()
        # The import that names it: its own path, as each visible type is its own file (checked above).
        target=(', native (cpp)' if path in native else ', for the browser (js)') if adapter(path) else ''
        lines=[f'## {header}','',f'*{kind}*{target} in [`{source}`]({os.path.relpath(ROOT/source,ROOT/Path(type_file(path)).parent).replace(os.sep,"/")})'+f', `import {path};`'+parents,'']
        doc=doc_text(node)
        if doc:
            lines+=[doc,'']
            more=doc_lines(node)
            if more:lines+=more+['']
        file=page_package(path)
        # An abstract's values and members are its implementation class's statics: an enum abstract's values (:enum) listed by name, the
        # rest as a class's members.
        impl=node.find('impl') if node.tag=='abstract' else None
        body=impl[0] if impl is not None and len(impl) else node
        if node.tag=='abstract':
            values=[c for c in body if c.find('meta') is not None and any(m.get('n')==':enum' for m in c.find('meta'))]
            if values:
                documented=[c for c in values if doc_text(c)]
                if documented:
                    for c in values:lines.append(f'- `{name}.{c.tag}`'+(f': {doc_text(c)}' if doc_text(c) else ''))
                else:lines.append('Values: '+', '.join(f'`{c.tag}`' for c in values)+'.')
                lines.append('')
        if node.tag=='class' or node.tag=='abstract' and body is not node:
            # A property's accessors (get_x, set_x; an interface's are public) are the property, listed once.
            properties={c.tag for c in body if c.get('set')!='method' and c.get('get') is not None}
            enum={c.tag for c in body if c.find('meta') is not None and any(m.get('n')==':enum' for m in c.find('meta'))} if node.tag=='abstract' else set()
            # An abstract's property is the value's when its accessor takes the value (this).
            instance={c.tag for c in body if c.tag in properties and any((a.tag==f'get_{c.tag}' or a.tag==f'set_{c.tag}') and len(a) and (a[0].get('a') or '').split(':')[0]=='this' for a in body)} if node.tag=='abstract' else set()
            members=[m for m in (member_lines(c,known,instance) for c in forms(body) if c.tag not in enum and not (c.tag[:4] in ('get_','set_') and c.tag[4:] in properties)) if m]
            members=[(MACROS.get((path,n.tag),sig),d,n) for sig,d,n in members]
            members.sort(key=lambda m:0 if m[0].split('(')[0].endswith(' new') else 1)
            # A @:structInit class is written as an object where one is expected, not constructed: presented as that object, each field
            # with its default.
            if node.find('meta') is not None and any(m.get('n')==':structInit' for m in node.find('meta')) and node.find('new') is not None:
                f=node.find('new').find('f');names=f.get('a','').split(':') if f.get('a') else []
                fields=[n+':'+type_text(k[0] if n.startswith('?') and k.get('path')=='Null' and len(k) else k,known) for n,k in zip(names,list(f)[:-1])]
                lines+=['Written as an object where one is expected; a field marked `?` may be omitted, for its default:','','```haxe','{'+', '.join(fields)+'}','```','']
                # A field's :value is its default. A method's is its arguments' defaults, which its signature states already.
                members=[(sig+''.join(f' = {v[0].text}' for meta in n.findall('meta') for v in meta if v.get('n')==':value' and len(v) and n.get('set')!='method'),d,n) for sig,d,n in members if not sig.split('(')[0].endswith(' new')]
            if members:lines+=paged(path,members) if path in LAYOUT and path.count('.')==2 and path.startswith('helix.raylib.') else sectioned(members,LAYOUT.get(path))
        elif node.tag=='enum':
            for c in node:
                if c.tag in ('haxe_doc','meta'):continue
                args=c.get('a','');lines.append(f'- `{c.tag}'+(f'({", ".join(a+":"+type_text(k,known) for a,k in zip(args.split(":"),c))})' if args else '')+'`'+(f': {doc_text(c)}' if doc_text(c) else ''))
                # Its remarks and tags too: a value's default or its limits are often in them.
                lines+=doc_lines(c,'  ')
            lines.append('')
        elif node.tag=='typedef':
            inner=[c for c in node if c.tag not in ('haxe_doc','meta')]
            if inner:
                if inner[0].tag=='a':
                    for f in inner[0]:
                        if len(f):lines.append(f'- `{f.tag}:{type_text(list(f)[0],known)}`'+(f': {doc_text(f)}' if doc_text(f) else ''))
                else:
                    # A type of helix's own is linked to its page, or to its section on its package's page, where its members are.
                    of=inner[0].get('path');text=f'`{type_text(inner[0],known)}`'
                    if of in known and page_package(of) not in SPLIT:
                        there=os.path.relpath(ROOT/type_file(of),ROOT/Path(type_file(path)).parent).replace(os.sep,'/')
                        text=f'[{text}]({there}'+('' if per_type(of) else f'#{anchor(heading(of,types[of]))}')+')'
                    lines.append(f'An alias of {text}.')
                lines.append('')
        # Another library's types its signatures name, by the import that names each and a link to its page: an application imports them
        # itself, as the short name alone isn't found.
        library='.'.join(path.split('.')[:2])
        others=sorted(t for t in SIGNED if t in types and t!=path and '.'.join(t.split('.')[:2])!=library)
        if others:
            links=[]
            for t in others:
                # A type on a page split by group (SPLIT) is named without a link, as the typedef's alias is.
                if page_package(t) in SPLIT:links.append(f'`import {t};`');continue
                there=os.path.relpath(ROOT/type_file(t),ROOT/Path(type_file(path)).parent).replace(os.sep,'/')
                links.append(f'[`import {t};`]({there}'+('' if per_type(t) else f'#{anchor(heading(t,types[t]))}')+')')
            lines[3:3]=['Types of other libraries it names: '+', '.join(links)+'.','']
        index.setdefault(file,[]).append((path,header));files.setdefault(file,[]).append('\n'.join(lines))
    # A page a type (a page a package in PACKAGE_PAGES), and a library's README.md its index: its packages, the library's own first, each
    # type with its summary, then its shader includes and its defines.
    out={};full={}
    libraries={}
    for package in files:libraries.setdefault('.'.join(package.split('.')[:2]),[]).append(package)
    for library,packages in sorted(libraries.items()):
        ordered=sorted(packages,key=lambda p:(p!=library,p))
        lines=[f'# {library}','','Generated from the doc comments by `tools/gen_apidoc.py`.','','## Packages','']
        for package in ordered:
            if package in SPLIT:
                lines.append(f'- `{package}`')
                for extra,members in split(package,types,index[package],files[package]):
                    page=Path(package_file(package)).with_suffix('').name+'-'+extra.lower()+'.md'
                    out[Path(package_file(package)).with_name(page).as_posix()]='\n'.join(
                        [f'# {extra}','','[Back to the library](README.md)','']+[text for _,_,text in members]).rstrip('\n')+'\n'
                    lines+=[f'  - [{extra}]({page}): {summary(members[0][2])}']+[f'    - [{short(t)}]({page}#{anchor(h)})' for t,h,_ in members[1:]]
                continue
            if per_type(package):
                lines.append(f'- `{package}`')
                for (t,h),text in zip(index[package],files[package]):
                    out[type_file(t)]='\n'.join([f'# {h}','','[Back to the library](README.md)','',text.split('\n',2)[2]]).rstrip('\n')+'\n'
                    lines.append(f'  - [{short(t)}]({Path(type_file(t)).name})'+(f': {summary(text)}' if summary(text) else ''))
                    full.setdefault(library,[]).append(text)
                continue
            out[package_file(package)]='\n'.join([f'# {package}','','[Back to the library](README.md)','']+files[package]).rstrip('\n')+'\n'
            page=Path(package_file(package)).name
            lines+=[f'- [`{package}`]({page})']+[f'  - [{short(t)}]({page}#{anchor(h)})' for t,h in index[package]]
        lines.append('')
        if library=='helix.raylib':lines+=['## Shader includes','','[shaders.md](shaders.md): '+', '.join(f'`<helix/raylib/shaders/{n}>`' for n in INCLUDES),'']
        if library in DEFINES:lines+=['## Defines','','[defines.md](defines.md): the defines a build\'s hxml sets.','']
        out[Path(package_file(library)).with_name('README.md').as_posix()]='\n'.join(lines).rstrip('\n')+'\n'
        if library in FULL:
            out[full_file(library)]=full_text(library,full[library])
            out[full_file(library,'llms-medium.txt')]=medium_text(library)
    out.update(PAGES)
    out['engines/raylib/api/shaders.md']=includes_page()
    return out

# The libraries whose llms.txt is an index of their type pages, each line a link to api/<Type>.md: each also has llms-full.txt beside it,
# its llms.txt followed by every type's page, for an agent that reads everything at once (llmstxt.org), and llms-medium.txt, its llms.txt followed
# by the guides named here, for one that writes an application.
FULL={'helix.gyre':['FEATURES.md','SHADERS.md']}
FULL_FILES=['llms-medium.txt','llms-full.txt']

def full_file(library,name='llms-full.txt'):
    """A library's llms-full.txt, or llms-medium.txt, from the checkout's root (helix.gyre's is engines/gyre/llms-full.txt)."""
    return (pins.LIBRARIES['helix-'+library.split('.')[1]].relative_to(ROOT)/name).as_posix()

def medium_text(library):
    """A library's llms-medium.txt: its llms.txt as written, then each of its guides."""
    directory=(ROOT/full_file(library)).parent
    return '\n\n'.join((directory/name).read_text(encoding='utf-8').rstrip('\n') for name in ['llms.txt',*FULL[library]])+'\n'

def full_text(library,sections):
    """A library's llms-full.txt: its llms.txt as written, then each type's section as its page has it, the links relative to the library's
    directory in place of its api/ directory."""
    def moved(text):
        text=text.replace('](../','](')
        return re.sub(r'\]\((?![a-z]+:|\.\./|/|#)([^)]+\.md(?:#[^)]*)?)\)',r'](api/\1)',text)
    index=(ROOT/full_file(library)).with_name('llms.txt').read_text(encoding='utf-8').rstrip('\n')
    return '\n\n'.join([index,'# The API reference',f'Each type of `{library}` with its members and their doc comments, as its page in `api/` has them. '
                         'Generated by `tools/gen_apidoc.py` from the doc comments and `llms.txt`.']+[moved(t).rstrip('\n') for t in sections])+'\n'

# helix-raylib's GLSL includes an application's own shader may use, each documented by the comment that opens it.
INCLUDES=['skinning.glsl','lights.glsl','pbr.glsl']

def includes_page():
    """helix-raylib's shader includes, as their opening comments describe them: the prose as paragraphs, an indented example as GLSL,
    and the first paragraph without the include's own name before its colon."""
    lines=['# helix-raylib\'s shader includes','','[Back to the library](README.md)','',
           'A shader of the application\'s own is raylib\'s GLSL (`#version 330`, or `100`), compiled ahead of time by '
           '`CompileShaderFile`. It may include these.','']
    for name in INCLUDES:
        text=(ROOT/'engines/raylib/src/helix/raylib/shaders'/name).read_text(encoding='utf-8')
        comment=[]
        for line in text.splitlines():
            if not line.startswith('//'):break
            comment.append(line[2:])
        blocks=[]  # (kind, lines): 'p' a paragraph, 'code' an example
        for line in comment:
            kind='code' if line.startswith('    ') else None if line.strip()=='' else 'p'
            if kind is None:
                blocks.append(None);continue
            text_=line[5:] if kind=='code' else line.strip()
            if blocks and blocks[-1] is not None and blocks[-1][0]==kind:blocks[-1][1].append(text_)
            else:blocks.append((kind,[text_]))
        blocks=[b for b in blocks if b is not None]
        first=' '.join(blocks[0][1]).split(':',1)[1].strip()
        lines+=[f'## `<helix/raylib/shaders/{name}>`','',first[:1].upper()+first[1:] if not first.startswith('raylib') else first,'']
        for kind,body in blocks[1:]:
            lines+=(['```glsl']+body+['```',''] if kind=='code' else [' '.join(body),''])
    return '\n'.join(lines).rstrip('\n')+'\n'

# Who a name belongs to when it isn't helix's: the doc writes it after its owner (raylib's `LoadOBJ`, MTL's `Kd`).
OWNERS=r"(?:raylib(?: [\d.]+)?|rlgl|raygui|raymath|rlights|MTL|glTF)'s? $"

def known_names(xml,libraries):
    """The names a doc may give of the libraries' types: each public type's path and short name, and its members' and values' names. The
    description's types for libraries, and for every other library its committed api/, which is current when libraries contain every
    library a change affects (helix.py test's selection): the type an import line names, and the member a signature line of its fenced
    blocks or a list item names."""
    known=set()
    for node in public_types(xml).values():
        known.update((node.get('path'),node.get('path').split('.')[-1]))
        known.update(c.tag for c in node.iter())
    for name,directory in pins.LIBRARIES.items():
        if name in libraries:continue
        for page in sorted((directory/'api').glob('*.md')):
            fenced=False
            for line in page.read_text(encoding='utf-8').splitlines():
                if line.startswith('```'):fenced=not fenced;continue
                found=re.findall(r'\b(?:function|var|final)\s+(\w+)',line) if fenced else re.findall(r'`import ((?:\w+\.)*(\w+));`',line)
                for f in found:known.update(f if isinstance(f,tuple) else (f,))
                item=None if fenced else re.match(r'\s*- `(?:\w+\.)?(\w+)',line)
                if item:known.add(item.group(1))
                if line.startswith('Values: '):known.update(re.findall(r'`(\w+)`',line))
    return known

def unknown_names(xml,pages,libraries):
    """The names helix-raylib's pages give in backticks that aren't in any library's reference: (page, name) pairs. A name is one an
    application would call or write, a type, function or constant, starting with a capital. One after its owner (OWNERS) is another's.
    One the shader includes declare is in shaders.md. `String` is Haxe's own, the type a refusal throws."""
    known={'String'}|known_names(xml,libraries)
    known.update(re.findall(r'\w+',pages['engines/raylib/api/shaders.md']))
    unknown=[]
    for name,text in sorted(pages.items()):
        if not name.startswith('engines/raylib/api/') or name.endswith('/shaders.md'):continue
        fenced=False
        for line in text.splitlines():
            if line.startswith('```'):fenced=not fenced
            if fenced or line.startswith('```'):continue
            for m in re.finditer(r'`([^`]+)`',line):
                n=m.group(1)
                if not re.fullmatch(r'[A-Z]\w*(\.\w+)*',n) or n.endswith('_') or re.search(OWNERS,line[:m.start()]):continue
                if n not in known and n.split('.')[-1] not in known:unknown.append((name,n))
    return sorted(set(unknown))

# Haxe's own types, which a library's llms.txt may name beside the libraries' own.
HAXE_TYPES={'Array','Bool','Dynamic','Float','Int','String','Void','haxe.io.Bytes'}

def stale_summaries(xml,pages,libraries):
    """The problems of each library's llms.txt, the one-page summary beside its api/, as (file, line, message). A line of a fenced block
    beginning `function ` or `var ` is a line of the reference's block for its type: the type a `// Type` line in the block names, or
    else the type the nearest heading above names. A backticked name starting with a capital outside the blocks is a public type of a
    library (its name or its full path), with members or values after it that a library has, or one of Haxe's own (HAXE_TYPES). A link
    to a relative path is to a page of the reference or a file in the checkout. An index (FULL) links every type's page."""
    known=set(HAXE_TYPES)|known_names(xml,libraries)
    found=[]
    for name,directory in pins.LIBRARIES.items():
        if name not in libraries:continue
        summary=directory/'llms.txt'
        if not summary.is_file():continue
        file=summary.relative_to(ROOT).as_posix();api=(directory/'api').relative_to(ROOT).as_posix()+'/'
        # An index links every type's page.
        if name.replace('helix-','helix.',1) in FULL:
            linked=set(re.findall(r'\]\((api/[^)#\s]+)',summary.read_text(encoding='utf-8')))
            found+=[(file,1,f'{Path(page).stem} isn\'t in the index: link api/{Path(page).name}') for page in sorted(pages)
                    if page.startswith(api) and 'api/'+Path(page).name not in linked]
        # Each type's lines in its section's fenced blocks, over the library's pages.
        members={}
        for name,text in pages.items():
            if not name.startswith(api):continue
            owner=None;fenced=False
            for line in text.splitlines():
                # A type's section on a package's page, or a type's own page by its title.
                if line.startswith('## ') or line.startswith('# ') and line[2:].split('<')[0].strip()==Path(name).stem:owner=line.split(' ',1)[1].strip()
                elif line.startswith('```'):fenced=not fenced
                elif fenced and owner:members.setdefault(owner,set()).add(line)
        heading=None;owner=None;fenced=False
        for number,line in enumerate(summary.read_text(encoding='utf-8').splitlines(),1):
            if line.startswith('```'):
                fenced=not fenced;owner=heading;continue
            if fenced:
                if line.startswith('// '):
                    owner=line[3:].strip()
                    if owner not in members:found.append((file,number,f'{owner} isn\'t a type of {api}: name one of its sections'))
                elif line.startswith(('function ','var ')) and owner not in members:
                    found.append((file,number,'a signature without its type: put it under a heading or a // line naming the type'))
                elif line.startswith(('function ','var ')) and line not in members[owner]:
                    found.append((file,number,f'{line} isn\'t a line of {owner} in {api}: copy the line from there'))
                continue
            if line.startswith('#'):
                named=re.fullmatch(r'#+\s+`?(\w+)`?\s*',line);heading=named.group(1) if named else None
            # A link within the checkout is to a page the reference has or a file there (api/Model3d.md, README.md).
            for m in re.finditer(r'\]\(([^)\s]+)\)',line):
                target=m.group(1).split('#')[0]
                if not target or re.match(r'[a-z]+:',target):continue
                there=os.path.normpath(os.path.join(directory.relative_to(ROOT).as_posix(),target)).replace(os.sep,'/')
                if there not in pages and (owned(there,libraries) or not (ROOT/there).exists()):found.append((file,number,f'{m.group(1)} isn\'t a page of the reference or a file: link one'))
            for m in re.finditer(r'`([^`]+)`',line):
                n=m.group(1)
                if not re.fullmatch(r'([a-z]\w*\.)*[A-Z]\w*(\.\w+)*',n):continue
                # The type, by its short name or its full path, then the members after it.
                parts=n.split('.');at=next(i for i,part in enumerate(parts) if part[0].isupper())
                if '.'.join(parts[:at+1]) not in known or any(part not in known for part in parts[at+1:]):
                    found.append((file,number,f'`{n}` isn\'t a type or a member of any library: name one, or write the word without backticks'))
    return found

def main():
    import cli
    p=cli.parser(__doc__);p.add_argument('--check',action='store_true',help="don't write anything; fail when a library's api/ isn't what the sources give")
    p.add_argument('--library',action='append',metavar='LIBRARY',help="with --check, check only this library's api/ and llms.txt (helix-services), given once for each library")
    a=p.parse_args()
    if a.library is not None:
        unknown=[name for name in a.library if name not in pins.LIBRARIES]
        if unknown:p.error(f'{", ".join(unknown)} isn\'t a library here. The known ones: {", ".join(pins.LIBRARIES)}')
        if not a.check:p.error('--library requires --check: the reference is written whole')
    generate(check=a.check,libraries=a.library)

# The libraries with defines of their own: their haxelib, the macro registering them, and an example.
DEFINES={'helix.math':('helix-math','helix.math.macros.Defines','-D helix-math-standard-trig'),
         'helix.platform':('helix-platform','helix.platform.macros.Defines','-D helix-product=Asteroids'),
         'helix.raylib':('helix-raylib','helix.raylib.internal.Defines','-D helix-raylib-asset-hosts=../assets')}

def defines_section(env,library,macro,example):
    """A library's defines, as its init macro registers them for the compiler (its Defines.ALL), so the reference and
    haxe --help-user-defines can't differ."""
    done=subprocess.run(['haxe','-lib',library,'--macro',f'{macro}.describe()'],cwd=ROOT,
                        env=env,capture_output=True,text=True,encoding='utf-8',check=True)
    lines=[f'# {library}\'s defines','','[Back to the library](README.md)','',f'Set in a build\'s hxml, as `{example}`'+(' (quoted when the value has a space: `-D "helix-company=Whirling Gizmo"`)' if library=='helix-platform' else '')+'. '
           '`haxe --help-user-defines` lists them too, and an editor completes them in an hxml file.','']
    for define in json.loads(done.stdout.strip().splitlines()[-1]):
        params=''.join(f'=<{p}>' for p in define.get('params',[]))
        lines.append(f'- `{define["define"]}{params}`: {define["doc"]}')
    return '\n'.join(lines)+'\n'

def written(libraries=None):
    """The API pages in the checkout, each library's api/*.md, llms-medium.txt and llms-full.txt (or each of libraries'), from the checkout's root."""
    return [p.relative_to(ROOT).as_posix() for name,d in pins.LIBRARIES.items() if libraries is None or name in libraries
            for p in sorted((d/'api').glob('*.md'))+[f for f in [d/name for name in FULL_FILES] if f.is_file()]]

def owned(page,libraries):
    """Whether a page, from the checkout's root, is in the api/ directory of one of libraries, or is its llms-medium.txt or llms-full.txt."""
    return any(page.startswith((pins.LIBRARIES[name]/'api').relative_to(ROOT).as_posix()+'/') or page in [(pins.LIBRARIES[name]/file).relative_to(ROOT).as_posix() for file in FULL_FILES]
               for name in libraries)

def generate(check=False,libraries=None):
    """Each library's api/ and the HTML in build/api from the doc comments; with check, doesn't write anything and fails when an api/ isn't what they give.
    With libraries too, a check of those libraries' api/ and llms.txt alone. What another tool calls (tools/build_pages.py): main reads the
    command line, this doesn't."""
    every=libraries is None
    if every:libraries=list(pins.LIBRARIES)
    elif not check:raise ValueError('generate: libraries requires check, as the reference is written whole')
    if not libraries:
        print('gen_apidoc: the libraries given don\'t contain any');return
    version=json.loads((ROOT/'dependencies.json').read_text(encoding='utf-8'))['dox']
    env=dict(os.environ,HAXELIB_PATH=str(ROOT/'build/haxelib'));(ROOT/'build/haxelib').mkdir(parents=True,exist_ok=True)
    # dox generates the HTML alone: a check (the Markdown, from Haxe's own description) doesn't require an install.
    if not check and not (ROOT/'build/haxelib/dox'/version.replace('.',',')).is_dir():subprocess.run(['haxelib','--always','install','dox',version],env=env,check=True,stdout=subprocess.DEVNULL)
    if OUT.exists() and not check:shutil.rmtree(OUT)
    # Both targets described at once: each is a compiler of its own, writing its own files.
    if 'helix-platform' in libraries:adapter_packages('js')
    with ThreadPoolExecutor(2) as pool:list(pool.map(lambda target:describe(target,libraries),('js','cpp')))
    global MACROS,LAYOUT
    MACROS=macro_signatures(roots_of(libraries))
    if 'helix-raylib' in libraries:
        import gen_raylib
        LAYOUT=gen_raylib.layout()
    same_on_both(OUT/'xml/js.xml',OUT/'xml/cpp.xml',roots_of(libraries))
    merged(OUT/'xml/js.xml',OUT/'xml/cpp.xml',OUT/'xml/api.xml')
    native={p for p in public_types(OUT/'xml/cpp.xml') if adapter(p)}
    # A visible type is its own file, so it's imported by its own path (import helix.scene.transitions.Fade): one in another type's module is
    # imported through that module's (helix.scene.Transition.Fade), which is never guessed.
    lodgers=sorted(f'{p} (in {n.get("file")})' for p,n in public_types(OUT/'xml/api.xml').items() if n.get('module') and n.get('module')!=p)
    if lodgers:sys.exit('gen_apidoc: visible types in another type\'s file; give each its own file, or hide it:\n  '+'\n  '.join(lodgers))
    leaked=leaks(OUT/'xml/api.xml')
    if leaked:sys.exit('gen_apidoc: visible members name hidden (@:noCompletion) types; hide or privatize the member, or unhide the type:\n  '+'\n  '.join(leaked))
    pages=markdown(OUT/'xml/api.xml',native)
    # A page a type is named for it, so two names that differ only in case would be one file on Windows and macOS.
    folded={}
    for name in pages:folded.setdefault(name.lower(),[]).append(name)
    clashes=[' and '.join(names) for names in folded.values() if len(names)>1]
    if clashes:sys.exit('gen_apidoc: pages whose names differ only in case, one file on Windows and macOS; rename a type:\n  '+'\n  '.join(clashes))
    for library,(name,macro,example) in DEFINES.items():
        if name in libraries:pages[Path(package_file(library)).with_name('defines.md').as_posix()]=defines_section(env,name,macro,example)
    # The pages of another library's types described with libraries' are partial, so they're left out.
    if not every:pages={name:text for name,text in pages.items() if owned(name,libraries)}
    # A departure from raylib is addressed where it's encountered: every name a doc or a refusal gives is one the application can look up.
    unknown=unknown_names(OUT/'xml/api.xml',pages,libraries) if 'helix-raylib' in libraries else []
    if unknown:sys.exit("gen_apidoc: helix-raylib's docs name what isn't in any reference; name what the application uses, or the name's owner "
                        "(raylib's `LoadOBJ`):\n  "+'\n  '.join(f'{n} in {p}' for p,n in unknown))
    # A library's llms.txt repeats signatures from its reference, so it moves with the library as the reference does.
    summaries=stale_summaries(OUT/'xml/api.xml',pages,libraries)
    if summaries:sys.exit('gen_apidoc: an llms.txt differs from the reference:\n  '+'\n  '.join(f'{f}:{n}: {m}' for f,n,m in summaries))
    if check:
        stale=[name for name,text in pages.items() if not (ROOT/name).is_file() or (ROOT/name).read_text(encoding='utf-8')!=text]
        extra=[name for name in written(libraries) if name not in pages]
        if stale or extra:
            # The first differing lines of each stale page, so a check failing on another system reports what differs there.
            import difflib
            for name in stale:
                if (ROOT/name).is_file():
                    diff=list(difflib.unified_diff((ROOT/name).read_text(encoding='utf-8').splitlines(),pages[name].splitlines(),'committed '+name,'generated '+name,lineterm='',n=1))
                    print('\n'.join(diff[:40]),flush=True)
            sys.exit('gen_apidoc: the API pages are stale ('+', '.join(stale+extra)+'); run python3 tools/gen_apidoc.py and commit it')
        print('gen_apidoc: the API pages are current'+('' if every else ' ('+', '.join(libraries)+')'));return
    for name in written():
        if name not in pages:(ROOT/name).unlink()
    for name,text in pages.items():(ROOT/name).parent.mkdir(parents=True,exist_ok=True);(ROOT/name).write_text(text,encoding='utf-8')
    # One description, both targets' merged (the same but for the adapters): dox doesn't mark anything as one target's and doesn't offer
    # a filter by one. It omits what's @:noCompletion itself.
    # Each type's View Source on GitHub, at the commit described, so the code linked is the code documented.
    described=subprocess.run(['git','rev-parse','HEAD'],cwd=ROOT,capture_output=True,text=True,encoding='utf-8')
    commit=described.stdout.strip() if described.returncode==0 else 'main'
    for_dox(OUT/'xml/api.xml',OUT/'xml/dox.xml')
    subprocess.run(['haxelib','run','dox','-i',str(OUT/'xml/dox.xml'),'-o',str(OUT),'-in','^helix','-D','source-path',f'https://github.com/whirlinggizmo/helix/blob/{commit}/',
        '--title','HeliX API','--toplevel-package','helix','--keep-field-order','-D','website','https://github.com/whirlinggizmo/helix'],cwd=ROOT,env=env,check=True)
    # dox links a module's path (helix/raylib/Raylib.hx), without its library's root (engines/raylib/src/): each link receives its file.
    files={}
    for element in ET.parse(OUT/'xml/dox.xml').getroot():
        file=(ROOT/element.get('file','')).resolve()
        if file.is_relative_to(ROOT) and 'src' in file.parts:
            relative=file.relative_to(ROOT).as_posix();files[relative.split('/src/',1)[1]]=relative
    blob=f'https://github.com/whirlinggizmo/helix/blob/{commit}/'
    for page in OUT.rglob('*.html'):
        text=page.read_text(encoding='utf-8')
        linked=re.sub(re.escape(blob)+r'([^"]+)',lambda m:blob+files.get(m.group(1),m.group(1)),text)
        if linked!=text:page.write_text(linked,encoding='utf-8')
    print('API reference:',OUT/'index.html','and each library\'s api/')

if __name__=='__main__':main()
