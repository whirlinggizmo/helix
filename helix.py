"""The front door for the checks: the tools, the libraries' tests, and the native tests. Python owns external tools; HXML owns Haxe
settings. The platform's examples and graphics tests on the GPU are tools/test_platform.py's; type checks alone tools/check_types.py's.

`test` runs the checks and tests of the libraries a change can affect: those its files belong to and every library above that depends on
one of them (tools/check_layers.py's LAYERS). The checks spanning every library run every time. Without names, the change is what
differs from main (its merge base with HEAD, and the working tree's uncommitted and new files). A file that isn't any library's
(helix.py, tools/, dependencies.json, the CI workflow, the size ladders' baseline docs/sizes.json) selects every library. docs/ and
Markdown files don't select any, except a library's API pages (its api/), which select it. Names (helix-services, or services) select
those libraries and their dependents, and --all every library. --dry-run prints the selection, its reasons and the tools' checks
without running anything."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT/'tools'))
import pins  # noqa: E402
from check_layers import LAYERS, TESTS as LAYER_TESTS  # noqa: E402
pins.use_haxelib()
# Each library's tests, run with that library alone on the interpreter and Node, and with --native in hxcpp.
TESTS=(('helix-platform','PlatformTests'),('helix-log','LogTests'),*(('helix-math',m) for m in ('TrigTests','RandomTests','CurveTests','VectorTests','Matrix4Tests','Matrix3Tests','Transform2dTests','QuaternionTests','Transform3dTests','InterpolateTests','MathToolsTests','SpringTests','NoiseTests','Grid2dTests','ColorTests')),
      *(('helix-geometry',m) for m in ('AabbTests','PlaneTests','SphereTests','GeometryTests','Geometry3dTests','Camera2dTests','FrustumTests','Camera3dTests','Ray3dTests','MeshDataTests','AnimationTests')),
      *(('helix-tweens',m) for m in ('TweenTests','TweenSequenceTests')),
      *(('helix-formats',m) for m in ('Utf8TextTests','GltfTests','ObjTests','BmFontTests','TrueTypeTests','DeflateTests','PngTests','QoiTests','QoaTests','GifTests','WavTests','AudioHeaderTests','TiledTests')),
      *(('helix-services',m) for m in ('ConfigTests','TimeTests','InputTests','VirtualGamepadTests','GesturesTests','SavesTests','AssetsTests','AudioTests','ImagesTests','ImageTests','ModelsTests','TileMapsTests','FontsTests','WindowTests','ShaderTests')),
      ('helix-render','RenderTests'),*(('helix-gyre',m) for m in ('ResourcesTests','ApplicationTests','RendererTests','ImageBatchTests','SceneWalkTests','SceneLayerTests','GraphicsSettingsTests','EffectsTests','OutlineTests','SceneLayer2dTests','SpriteBatch2dTests','AnimatedSprite2dTests','Text2dTests','SharpTextTests','Shapes2dTests','Pick2dTests','PointerTests','Pick3dTests','ParticleEmitter2dTests','TileMap2dTests','Collision2dTests','CollisionWorlds2dTests','Collision3dTests','CollisionWorlds3dTests','MeshCollisionTests','BoneCollidersTests','ModelTests','LightTests','LightVolumeTests','UiModelTests','SceneShadersTests','BlendTests','SkinningTests','ModelNodesTests','ModelMergeTests','BlendSpaceTests','PosingTests','SortTests','SamplingTests','ShadowTests','DecalTests','ParticleTests','TrailTests','SurfaceTests','AllocationTests')))
# The class paths a library's tests add beside its own: Gyre's run over the services' fakes.
TEST_PATHS={'helix-gyre':['-cp',pins.LIBRARIES['helix-services']/'tests']}
# The libraries whose tests link SDL3 natively: Gyre's application constructs the platform's adapters, which its tests replace with fakes.
TEST_SDL3={'helix-gyre'}

def run(args,env=None):subprocess.run(list(map(str,args)),cwd=ROOT,env=env,check=True)

def result(args,**kw):
    """The JSON a test prints last, its passed asserted."""
    done=subprocess.run(args,cwd=ROOT,stdout=subprocess.PIPE,text=True,encoding='utf-8',**kw);output=done.stdout
    # A test that dies prints its error where its JSON would be, so it's printed before the failure.
    if done.returncode:sys.exit(f'{output}\n{args[0]} exited {done.returncode}')
    value=json.loads(output[output.index('{'):]);assert value['passed'],output
    return value

# The libraries helix.py runs tests of: those in TESTS, and those with a function of their own below.
TESTED={library for library,_ in TESTS}|{'helix-jolt','helix-box2d','helix-recast','helix-raylib'}
# Each library's and engine's directory (libs/<name>, engines/<name>), from LAYERS, and its tests' directories (check_layers' TESTS): a
# changed file belongs to the library whose directory contains it.
HOMES={**{Path(directory).parent.as_posix():library for library,directory,_,_ in LAYERS},**{d:library for library,dirs in LAYER_TESTS.items() for d in dirs}}

# The size ladders' baseline (tools/gen_sizes.py), in docs/ but read by a check.
SIZES_BASELINE='docs/sizes.json'

def library_named(name):
    """The library or engine name designates in LAYERS, its haxelib's name (helix-services) or its directory's (services); None for any
    other name."""
    for library,directory,_,_ in LAYERS:
        if name in (library,Path(directory).parent.name):return library
    return None

def dependents(libraries):
    """libraries and every library in LAYERS built on one of them, directly or through another, in LAYERS' order."""
    found=set(libraries)
    while True:
        more={library for library,_,_,uses in LAYERS if library not in found and found.intersection(uses)}
        if not more:return [library for library,_,_,_ in LAYERS if library in found]
        found|=more

def changed_files():
    """The files changed against main: those differing between the merge base of HEAD and main and the working tree, and new files git
    doesn't ignore. None when this isn't a checkout or main isn't known, with the reason."""
    def git(*args):return subprocess.run(['git',*args],cwd=ROOT,capture_output=True,text=True,encoding='utf-8')
    if not (ROOT/'.git').exists():return None,'this copy isn\'t a git checkout'
    base=git('merge-base','HEAD','main')
    if base.returncode:return None,'main isn\'t known here (git merge-base HEAD main failed)'
    base=base.stdout.strip()
    files=git('diff','--name-only','-z',base).stdout.split('\0')+git('ls-files','-o','--exclude-standard','-z').stdout.split('\0')
    return sorted({f for f in files if f}),f'against main (merge base {base[:8]})'

def select(names,every):
    """The libraries to test, in LAYERS' order, and the lines stating why: those named and their dependents, every library with every, or
    else those the changed files belong to and their dependents."""
    everything=[library for library,_,_,_ in LAYERS]
    if every:return everything,['--all: every library']
    if names:
        unknown=[n for n in names if library_named(n) is None]
        if unknown:sys.exit(f'helix.py test: {", ".join(unknown)} isn\'t a library or engine here. The known ones: '+', '.join(f'{l} ({Path(d).parent.name})' for l,d,_,_ in LAYERS))
        named_libraries=[library_named(n) for n in names]
        selected=dependents(named_libraries)
        reasons=['named: '+', '.join(dict.fromkeys(named_libraries))]
    else:
        files,where=changed_files()
        if files is None:return everything,[f'{where}: every library']
        owners,outside,documents={},[],[]
        for f in files:
            home=max((h for h in HOMES if f.startswith(h+'/')),key=len,default=None)
            # A library's API pages are its reference, which gen_apidoc checks with it, and the ladders' baseline serves every library's.
            reference=home is not None and f.startswith(home+'/api/')
            if f==SIZES_BASELINE:outside.append(f)
            elif (f.endswith('.md') and not reference) or (home is None and f.startswith('docs/')):documents.append(f)
            elif home is None:outside.append(f)
            else:owners.setdefault(HOMES[home],[]).append(f)
        reasons=[f'{len(files)} file{"" if len(files)==1 else "s"} changed {where}']
        def listed(paths):return ', '.join(paths[:4])+(f' and {len(paths)-4} more' if len(paths)>4 else '')
        for library in everything:
            if library in owners:reasons.append(f'  {library}: {listed(owners[library])}')
        if documents:reasons.append(f'  docs and Markdown, beside the tools\' checks alone: {listed(documents)}')
        if outside:
            reasons.append(f'  not any library\'s, so every library (the tools and the ladders\' baseline serve them all): {listed(outside)}')
            return everything,reasons
        named_libraries=list(owners)
        selected=dependents(named_libraries)
    for library,_,_,uses in LAYERS:
        if library in selected and library not in named_libraries:reasons.append(f'  {library}: depends on {", ".join(u for u in uses if u in selected)}')
    return selected,reasons

def checks(selected):
    """The tools' checks for a selection, each a command line. Every time: the layers' check, the names' check (tools/check_names.py), the
    tools' check (tools/check_tools.py) and the doc comments' check (tools/check_docs.py), which span every library. For the libraries
    selected: the API reference's check (tools/gen_apidoc.py --check) of their api/ and llms.txt, the size ladders' check
    (tools/gen_sizes.py --check) of their ladders, the adapter rule's check (tools/check_adapters.py) with helix-platform, and the
    generated files' checks with their library (gen_raylib with helix-raylib, gen_jolt with helix-jolt, gen_box2d with helix-box2d, gen_recast with helix-recast). With
    every library selected, gen_apidoc and gen_sizes check every library, as they do without --library."""
    def tool(name,*args):return [sys.executable,f'tools/{name}.py',*args]
    every=set(selected)>={library for library,_,_,_ in LAYERS}
    # The libraries the reference and the ladders know: an engine without either isn't given to them.
    libraries=[] if every else [arg for library in selected if library in pins.LIBRARIES for arg in ('--library',library)]
    found=[tool('check_layers'),tool('check_names'),tool('check_tools')]
    if 'helix-platform' in selected:found.append(tool('check_adapters'))
    for library,name in (('helix-raylib','gen_raylib'),('helix-jolt','gen_jolt'),('helix-box2d','gen_box2d'),('helix-recast','gen_recast')):
        if library in selected:found.append(tool(name,'--check'))
    if every or libraries:found+=[tool('gen_apidoc','--check',*libraries),tool('gen_sizes','--check',*libraries)]
    return found+[tool('check_docs')]

def test(native,audio_device,selected):
    """The tools' checks for selected (checks). For each library in selected: its tests on the interpreter and Node, the shader compiler's on the interpreter, Trig's bits across targets and Trig with -D helix-math-standard-trig, helix-jolt's, helix-box2d's and helix-recast's tests on Node, Gyre's refused applications for JS and natively, helix-raylib's tests on Node; and with
    native each library's tests, the font baker (FontBakerTests), Trig's bits, helix-jolt's, helix-box2d's and helix-recast's tests in hxcpp with their digests compared to Node's,
    Trig with the define and helix-raylib's tests in hxcpp, the
    vectors' allocation in hxcpp's C++, and the platform's C tests (SDL3's dummy audio driver)."""
    for command in checks(selected):run(command)
    untested=[library for library in selected if library not in TESTED]
    if untested:print(f'helix.py test: {", ".join(untested)} selected, but helix.py doesn\'t list any test of {"its" if len(untested)==1 else "theirs"}',flush=True)
    if not selected:
        print('helix.py test: the tools\' checks passed, and the selection doesn\'t contain any library',flush=True)
        return
    (ROOT/'build/tests').mkdir(parents=True,exist_ok=True)
    if native:
        from pins import check_hxcpp
        from native_build import ARCH
        check_hxcpp()
    for library,main in TESTS:
        if library not in selected:continue
        args=['haxe','-lib',library,'-cp',pins.LIBRARIES[library]/'tests',*TEST_PATHS.get(library,[]),'-main',main,*named(main)]
        value=result(args+['--interp'])
        run(args+['-js',f'build/tests/{main}.js','-dce','full'])
        result(['node',f'build/tests/{main}.js'])
        if native:
            if library in TEST_SDL3:
                import native_build,sdl3
                found=sdl3.find()
                run(args+['-cpp',f'build/tests/{main}-cpp','-dce','full','-D','analyzer-optimize','-D',ARCH],env=native_build.env(found))
                native_build.place_runtimes(ROOT/'build/tests'/f'{main}-cpp',found)
            else:run(args+['-cpp',f'build/tests/{main}-cpp','-dce','full','-D','analyzer-optimize','-D',ARCH])
            result([str(ROOT/'build/tests'/f'{main}-cpp'/(f'{main}.exe' if sys.platform=='win32' else main))])
        print(f'{main}: {value["checks"]} checks (interpreter, Node{" and hxcpp" if native else ""})',flush=True)
    if 'helix-platform' in selected:
        # The shader compiler runs on the interpreter alone (it runs glslang and SPIRV-Cross, fetched or built into the cache the first
        # time).
        value=result(['haxe','-lib','helix-platform','-cp',pins.LIBRARIES['helix-platform']/'tests','-main','ShaderCompilerTests','--interp'])
        print(f'ShaderCompilerTests: {value["checks"]} checks (interpreter)',flush=True)
    if 'helix-services' in selected:
        value=result(['haxe','-lib','helix-services','-cp',pins.LIBRARIES['helix-services']/'tests','-main','ManifestTests','--interp'])
        print(f'ManifestTests: {value["checks"]} checks (interpreter)',flush=True)
        if native:
            # The font baker bakes as FontBakerTests compiles, built with hxcpp into the user's cache, so it runs with --native alone.
            import native_build
            shutil.rmtree(ROOT/'build/tests/fonts',ignore_errors=True)
            value=result(['haxe','-lib','helix-services','-cp',pins.LIBRARIES['helix-services']/'tests','-main','FontBakerTests',*named('FontBakerTests'),'--interp'],env=native_build.env())
            print(f'FontBakerTests: {value["checks"]} checks (interpreter, the baker in hxcpp)',flush=True)
    if 'helix-math' in selected:trig(native)
    if 'helix-jolt' in selected:jolt_tests(native)
    if 'helix-box2d' in selected:box2d_tests(native)
    if 'helix-recast' in selected:recast_tests(native)
    if 'helix-gyre' in selected:navigation_tests(native)
    if 'helix-gyre' in selected:gyre_refused()
    if 'helix-raylib' in selected:raylib_tests(native)
    if native and 'helix-math' in selected:vector_allocation()
    if native and 'helix-platform' in selected:
        # The platform's C tests: its audio and events adapters' C over SDL3, and with audio_device the real device.
        from native_build import tool
        print(subprocess.check_output([str(tool('native-sdl3mixer-audio-test'))],text=True,encoding='utf-8',env=dict(os.environ,SDL_AUDIO_DRIVER='dummy')),end='')
        print(subprocess.check_output([str(tool('native-sdl3-events-test'))],text=True,encoding='utf-8'),end='')
        if audio_device:print(subprocess.check_output([str(tool('native-sdl3mixer-device-probe'))],text=True,encoding='utf-8'),end='')

# helix-raylib's own tests, built as the parity harnesses are: from its source, without its application loop
# (tools/test_raylib_parity.py).
RAYLIB_TESTS=('CountTests','EnsureTests','DropTests','AudioStreamTests','RefusalTests','AsyncTests','SkinningTests','RestoreTests','ShaderFileTests','StructTests','TouchTests','SysTests','ModelMergeTests','PbrTests','VirtualGamepadExtraTests','DeviceTests','DebugTests','GuiSkinsTests','TexturesTests','FontTests','ScreenshotTests','SpritesTests','WaitTests','ScreenReadTests','ShaderValueTests','AnimationMaskTests','LightingTests','MaterialsTests','ShadowsTests','ShadowmapsTests','ParticlesTests','TweensTests','RaymathTests','WindowStateTests')
# The tests' shaders (engines/raylib/tests/shaders): each compiled ahead of time as an application's is (CompileShaderFile), into
# build/tests, and embedded in every test as a resource of its file's name.
TEST_SHADERS=[('glow.vs','glow.fs','glow.shader'),('glow.vs','emissive.fs','emissive.shader'),('own_skinning.vs',None,'own_skinning.shader'),('own_lights.vs','own_lights.fs','own_lights.shader'),('own_lights.vs','four_lights.fs','four_lights.shader'),('instanced_lights.vs','own_lights.fs','instanced_lights.shader'),('sway.vs','own_lights.fs','sway.shader'),('own_lights.vs','own_shadows.fs','own_shadows.shader'),('own_lights.vs','own_pbr.fs','own_pbr.shader')]

def named(product):
    """The defines naming a test application, which every application sets: the company and the product."""
    return ['-D','helix-company=helix','-D',f'helix-product={product}']

# What each application in engines/raylib/tests/refused must be refused with, each the start of a refusal's message or a compiler error.
# The refused applications calling Haxe's own Sys and sys package, refused only with -D helix-raylib-portable-sys.
PORTABLE_SYS={'FileCalls','SingleCalls'}
REFUSED={'FileCalls':('sys.io.File.getContent: Use LoadFileText(fileName:String):Null<String> instead.',
    'sys.io.File.saveContent: Use SaveFileText(fileName:String, text:String):Bool instead.','sys.io.File.getBytes: Use LoadFileData(',
    'sys.io.File.saveBytes: Use SaveFileData(','sys.FileSystem.exists: Use FileExists(fileName:String):Bool instead.',
    'sys.FileSystem.readDirectory: Use LoadDirectoryFiles(','sys.io.Process: Unsupported.'),
    'SingleCalls':('SingleCalls.hx:6: characters 2-48 : Single: Unsupported. Use Float instead.','SingleCalls.hx:8: lines 8-10 : Single: Unsupported. Use Float instead.',
    'SingleCalls.hx:13: characters 3-27 : Single: Unsupported. Use Float instead.'),
    'ShaderCalls':('LoadShader: Unsupported. Use LoadCompiledShader(compiledShaderFileName:String):Shader instead. It loads a shader precompiled by the helix.raylib.Raylib.CompileShaderFile(vsFileName:Null<String>, fsFileName:Null<String>, compiledShaderFileName:String) macro',
    'LoadShaderFromMemory: Unsupported. Use LoadCompiledShader(compiledShaderFileName:String):Shader,','or LoadCompiledShaderFromMemory(compiledShaderData:haxe.io.Bytes) for its bytes',
    'ShaderCalls.hx:11:',"CompileShaderFile: A macro that writes the compiled shader to compiledShaderFileName, and doesn't return anything to the application. Load that file with LoadCompiledShader(compiledShaderFileName:String):Shader"),
    'GuessedCalls':('GuessedCalls.hx:9: characters 16-41 : LoadImageFromMemory: Unsupported. Use LoadImageFromMemoryAsync(','GuessedCalls.hx:10: characters 16-37 : LoadShader: Unsupported. Use LoadCompiledShader(',
    'GuessedCalls.hx:11: characters 15-40 : GetMonitorPhysicalWidth: Unsupported. Use GetMonitorWidth(','GuessedCalls.hx:12: characters 3-26 : TextCopy: Unsupported. Assign it instead'),
    'ObjectCasts':('ObjectCasts.hx:11: characters 16-71 : cast: Unsupported from an object to VirtualButtonOptions, a class. Write the object in braces where a VirtualButtonOptions is expected, without cast.',
    'ObjectCasts.hx:12: characters 20-41 : cast: Unsupported from an object to Vector2, a class. Write the object in braces where a Vector2 is expected, without cast.',
    'ObjectCasts.hx:13: characters 21-47 : cast: Unsupported from an object to Image, a class. Create one with new Image().',
    'ObjectCasts.hx:14: lines 14-19 : cast: Unsupported from an object to Color. Write the object in braces where a Color is expected, without cast.',
    'ObjectCasts.hx:20: characters 29-50 : cast: Unsupported from an object to Vector2, a class.'),
    'WaitCalls':("WaitCalls.hx:10: characters 21-45 : LoadFileText: Unsupported in a constructor or a variable's initial value.",
    "WaitCalls.hx:39: characters 11-33 : FileExists: Unsupported in a constructor or a variable's initial value.",
    'WaitCalls.hx:19: characters 19-31 : EndDrawing: Unsupported in a function used as a value.',
    'WaitCalls.hx:20: characters 31-49 : LoadFileData: Unsupported in a function used as a value.',
    'WaitCalls.hx:21: characters 44-74 : SaveFileText: Unsupported in a function used as a value.',
    'WaitCalls.hx:22: characters 21-28 : frame(): Unsupported in a function used as a value. It calls EndDrawing, which waits.',
    'WaitCalls.hx:23: characters 15-20 : frame: Unsupported as a value. It calls EndDrawing, which waits.',
    'WaitCalls.hx:42: lines 42-45 : show(): Unsupported in interface WaitShown.',
    'WaitCalls.hx:61: lines 61-63 : update(): Unsupported as an override of WaitBase.update.',
    'WaitCalls.hx:75: characters 22-33 : tick(): Unsupported in a function used as a value. It calls EndDrawing, which waits.',
    'WaitCalls.hx:84: characters 4-16 : EndDrawing: Unsupported in a function used as a value.',
    'WaitCalls.hx:97: characters 24-31 : start(): Unsupported in a function used as a value. It calls play(), which calls save(), which calls SaveFileText, which waits.')}

def refused(base):
    """Each application in engines/raylib/tests/refused refused for JS and natively (typed alone), each of its refusals in the compiler's
    errors, those of PORTABLE_SYS (Haxe's own calls) with -D helix-raylib-portable-sys and the rest (raylib's calls) without it; FileCalls typed natively without the define, Haxe's own calls; PageSys for JS without it,
    Haxe's error for its Sys call; and AsyncTests typed natively
    with it, with the libraries' own sys.io.File calls in it (the native saves), which aren't refused."""
    for main,messages in REFUSED.items():
        # Haxe's own calls are refused only with the define; helix-raylib's raylib calls are refused with or without it.
        define=['-D','helix-raylib-portable-sys'] if main in PORTABLE_SYS else []
        for target in (['-js',f'build/tests/{main}.js',*define],['-cpp',f'build/tests/{main}-cpp',*define]):
            done=subprocess.run(['haxe',*base,*named(main),'-cp','engines/raylib/tests/refused','-main',main,*target,'--no-output'],
                cwd=ROOT,capture_output=True,text=True,encoding='utf-8')
            missing=[m for m in messages if m not in done.stderr]
            if done.returncode==0 or missing:sys.exit(f'{main} ({target[0]}): built, or refusals missing: {missing}\n{done.stderr}')
        print(f'{main}: {len(messages)} refusals (JS and native{", -D helix-raylib-portable-sys" if define else ", without the define"})',flush=True)
    run(['haxe',*base,*named('FileCalls'),'-cp','engines/raylib/tests/refused','-main','FileCalls','-cpp','build/tests/FileCalls-cpp','--no-output'])
    print('FileCalls: Haxe\'s own natively without the define',flush=True)
    # Without the define a page doesn't have the library's Sys, so Sys is Haxe's error for JS.
    done=subprocess.run(['haxe',*base,*named('PageSys'),'-cp','engines/raylib/tests/refused','-main','PageSys','-js','build/tests/PageSys.js','--no-output'],
        cwd=ROOT,capture_output=True,text=True,encoding='utf-8')
    if done.returncode==0 or 'requires a system platform' not in done.stderr:sys.exit(f'PageSys (-js): built, or not Haxe\'s error\n{done.stderr}')
    print('PageSys: a page without the define doesn\'t have Sys',flush=True)
    run(['haxe',*base,*named('AsyncTests'),'-main','AsyncTests','-cpp','build/tests/AsyncTests-typed','--no-output','-D','helix-raylib-portable-sys'])

# What each application in engines/gyre/tests/refused must be refused with, and where: each place a line and its characters.
GYRE_REFUSED={'NullHandles':("null isn't a ResourceHandle",('10: characters 47-51','17: characters 10-14','20: characters 41-45',
    '21: characters 11-15','22: characters 8-12','23: characters 68-72','25: characters 28-32')),
    'InstanceUniforms':('shaders/crowded.glsl:3: its instance uniforms contain 5 floats',('8: characters 3-52',)),
    'VertexTextures':('shaders/shaken.glsl reads a texture in its vertex function',('7: characters 3-51',)),
    'CubeTextures':("shaders/sky.glsl:2: it declares a samplerCube",('7: characters 3-48',))}

def gyre_refused():
    """Each application in engines/gyre/tests/refused refused for JS and natively (typed alone), at each of its places and nowhere else:
    null where a ResourceHandle is expected, a surface shader whose instance uniforms hold more than four floats,
    one that reads a texture in its vertex function, and one with a texture that isn't a sampler2D."""
    for main,(message,places) in GYRE_REFUSED.items():
        for target in (['-js',f'build/tests/{main}.js'],['-cpp',f'build/tests/{main}-cpp']):
            done=subprocess.run(['haxe','-lib','helix-gyre',*named(main),'-cp','engines/gyre/tests/refused','-main',main,*target,'--no-output'],
                cwd=ROOT,capture_output=True,text=True,encoding='utf-8')
            found=[l for l in done.stderr.splitlines() if message in l]
            missing=[p for p in places if not any(f'{main}.hx:{p} :' in l for l in found)]
            if done.returncode==0 or missing or len(found)!=len(places):sys.exit(f'{main} ({target[0]}): built, or refusals missing or extra: {missing}\n{done.stderr}')
        print(f'{main}: {len(places)} refusals (JS and native)',flush=True)

def raylib_tests(native):
    """helix-raylib's tests on Node, and with native in hxcpp: on graphics of their own, without a window."""
    base=[a for lib in ('helix-log','helix-math','helix-geometry','helix-tweens','helix-formats','helix-platform','helix-services') for a in ('-lib',lib)]
    base+=['-cp','engines/raylib/src','--macro','helix.raylib.internal.Metadata.register()','--macro','helix.raylib.internal.SysCalls.register()','--macro','helix.raylib.internal.ObjectCasts.register()','-cp','engines/raylib/tests','-cp','libs/services/tests']
    def path(name,folder):return 'null' if name is None else json.dumps(f'{folder}/{name}')
    run(['haxe',*base,*[a for vs,fs,out in TEST_SHADERS for a in ('--macro',f'helix.raylib.Raylib.CompileShaderFile({path(vs,"engines/raylib/tests/shaders")}, {path(fs,"engines/raylib/tests/shaders")}, {path(out,"build/tests")})')]])
    extra=[a for _,_,out in TEST_SHADERS for a in ('-resource',f'build/tests/{out}@{out}')]
    refused(base)
    for main in RAYLIB_TESTS:
        run(['haxe',*base,*extra,*named(main),'-main',main,'-js',f'build/tests/{main}.js','-D','js-es=6','-D','helix-raylib-portable-sys'])
        value=result(['node',f'build/tests/{main}.js'])
        if native:
            import native_build,sdl3
            found=sdl3.find()
            run(['haxe',*base,*extra,*named(main),'-main',main,'-cpp',f'build/tests/{main}-cpp','-D','analyzer-optimize','-D',native_build.ARCH,'-D','helix-raylib-portable-sys'],env=native_build.env(found))
            # helix-raylib links SDL3 (its runtime's adapters): on Windows its DLL is placed beside the application, or the application
            # doesn't start.
            native_build.place_runtimes(ROOT/'build/tests'/f'{main}-cpp',found)
            result([str(ROOT/'build/tests'/f'{main}-cpp'/(f'{main}.exe' if sys.platform=='win32' else main))])
        print(f'{main}: {value["checks"]} checks (Node{" and hxcpp" if native else ""})',flush=True)
    if native:asset_hosts(base)

def asset_hosts(base):
    """helix-raylib's asset hosts in hxcpp (engines/raylib/tests/native's AssetHostsTests), over directories of the test's own and a
    server of its own on this machine. Built without -D helix-raylib-portable-sys, as the test writes its files with Haxe's own calls."""
    import native_build,sdl3
    found=sdl3.find()
    run(['haxe',*base,*named('AssetHostsTests'),'-cp','engines/raylib/tests/native','-main','AssetHostsTests','-cpp','build/tests/AssetHostsTests-cpp','-D','analyzer-optimize','-D',native_build.ARCH],env=native_build.env(found))
    native_build.place_runtimes(ROOT/'build/tests/AssetHostsTests-cpp',found)
    value=result([str(ROOT/'build/tests/AssetHostsTests-cpp'/('AssetHostsTests.exe' if sys.platform=='win32' else 'AssetHostsTests'))])
    print(f'AssetHostsTests: {value["checks"]} checks (hxcpp)',flush=True)

def vector_allocation():
    """helix-math's vectors are built in place in hxcpp: the C++ generated for Vector2, Vector3 and Vector4, every member retained,
    defines each one's allocation in its header. hxcpp performs that only while a class's instance methods don't name any other class,
    Math included, and a call to an allocation omitted from its header costs about 2 ns a vector."""
    out=ROOT/'build/tests/vector-allocation-cpp';shutil.rmtree(out,ignore_errors=True)
    names=('Vector2','Vector3','Vector4')
    run(['haxe','-lib','helix-math',*(f'helix.math.{name}' for name in names),'-cpp',out,'-D','no-compilation'])
    for name in names:
        if f'inline static ::hx::ObjectPtr< {name}_obj > __alloc' not in (out/'include/helix/math'/f'{name}.h').read_text(encoding='utf-8'):
            sys.exit(f"helix.math.{name} isn't built in place in hxcpp: one of its instance methods names another class, such as Math. An instance method reaches another class through a static of {name}")
    print(f'Vector allocation: {", ".join(names)} built in place (hxcpp)',flush=True)

def trig(native):
    """helix.math.Trig's bits over fixed inputs: the same hash under the interpreter, in JS (Node) and, with native, in hxcpp. When they
    differ, the parts' hashes indicate where."""
    def lines(args,**kw):return [l for l in subprocess.check_output(args,cwd=ROOT,text=True,encoding='utf-8',**kw).splitlines() if l.startswith('trig ')]
    base=['-lib','helix-math','-cp','libs/math/tests','-main','TrigBits']
    outputs={'interpreter':lines(['haxe',*base,'--interp'])}
    run(['haxe',*base,'-js','build/tests/trigbits.js','-dce','full','-D','analyzer-optimize'])
    outputs['js']=lines(['node','build/tests/trigbits.js'])
    if native:
        from pins import check_hxcpp
        from native_build import ARCH
        check_hxcpp()
        run(['haxe',*base,'-cpp','build/tests/trigbits-cpp','-dce','full','-D','analyzer-optimize','-D',ARCH],env={**os.environ,'HAXELIB_PATH':str(ROOT/'build/haxelib')})
        outputs['hxcpp']=lines([str(ROOT/'build/tests/trigbits-cpp'/('TrigBits.exe' if sys.platform=='win32' else 'TrigBits'))])
    hashes={target:out[0] for target,out in outputs.items()}
    if len(set(hashes.values()))!=1:
        for parts in zip(*outputs.values()):
            if len(set(parts))!=1:print('differs: '+'  '.join(f'{target}: {part}' for target,part in zip(outputs,parts)))
        sys.exit(f'helix.math.Trig differs between targets: {hashes}')
    print(f'Trig bits: the same on {", ".join(hashes)}: {next(iter(hashes.values()))}',flush=True)
    standard_trig(native)

def jolt_tests(native):
    """helix-jolt's tests (libs/jolt/tests' JoltTests) on Node, over the library's jolt.wasm, and with native in hxcpp, Jolt compiled into
    the application; the digests of the scene's state at each stage the same on both, as the same steps produce the same bits."""
    args=['haxe','-lib','helix-jolt','-cp','libs/jolt/tests','-main','JoltTests',*named('JoltTests')]
    run(args+['-js','build/tests/JoltTests.js','-dce','full'])
    value=result(['node','build/tests/JoltTests.js'])
    if native:
        from native_build import ARCH
        run(args+['-cpp','build/tests/JoltTests-cpp','-dce','full','-D','analyzer-optimize','-D',ARCH])
        native_value=result([str(ROOT/'build/tests/JoltTests-cpp'/('JoltTests.exe' if sys.platform=='win32' else 'JoltTests'))])
        if native_value['digest']!=value['digest']:
            sys.exit(f'helix-jolt differs between targets: Node {value["digest"]}, hxcpp {native_value["digest"]}')
    print(f'JoltTests: {value["checks"]} checks (Node{" and hxcpp" if native else ""}), digests {value["digest"]}',flush=True)

def box2d_tests(native):
    """helix-box2d's tests (libs/box2d/tests' Box2dTests) on Node, over the library's box2d.wasm, and with native in hxcpp, Box2D compiled into
    the application; the digests of the scene's state at each stage the same on both, as the same steps produce the same bits."""
    args=['haxe','-lib','helix-box2d','-cp','libs/box2d/tests','-main','Box2dTests',*named('Box2dTests')]
    run(args+['-js','build/tests/Box2dTests.js','-dce','full'])
    value=result(['node','build/tests/Box2dTests.js'])
    if native:
        from native_build import ARCH
        run(args+['-cpp','build/tests/Box2dTests-cpp','-dce','full','-D','analyzer-optimize','-D',ARCH])
        native_value=result([str(ROOT/'build/tests/Box2dTests-cpp'/('Box2dTests.exe' if sys.platform=='win32' else 'Box2dTests'))])
        if native_value['digest']!=value['digest']:
            sys.exit(f'helix-box2d differs between targets: Node {value["digest"]}, hxcpp {native_value["digest"]}')
    print(f'Box2dTests: {value["checks"]} checks (Node{" and hxcpp" if native else ""}), digests {value["digest"]}',flush=True)

def recast_tests(native):
    """helix-recast's tests (libs/recast/tests' RecastTests) on Node, over the library's recast.wasm, and with native in hxcpp, Recast compiled
    into the application; the digest of many paths' corners the same on both."""
    args=['haxe','-lib','helix-recast','-cp','libs/recast/tests','-main','RecastTests',*named('RecastTests')]
    run(args+['-js','build/tests/RecastTests.js','-dce','full'])
    value=result(['node','build/tests/RecastTests.js'])
    if native:
        from native_build import ARCH
        run(args+['-cpp','build/tests/RecastTests-cpp','-dce','full','-D','analyzer-optimize','-D',ARCH])
        native_value=result([str(ROOT/'build/tests/RecastTests-cpp'/('RecastTests.exe' if sys.platform=='win32' else 'RecastTests'))])
        if native_value['digest']!=value['digest']:
            sys.exit(f'helix-recast differs between targets: Node {value["digest"]}, hxcpp {native_value["digest"]}')
    print(f'RecastTests: {value["checks"]} checks (Node{" and hxcpp" if native else ""}), digests {value["digest"]}',flush=True)

def navigation_tests(native):
    """Gyre's navigation meshes (engines/gyre/tests' NavigationMeshTests) on Node, over helix-recast's recast.wasm, and with native in hxcpp:
    apart from Gyre's other tests, as helix-recast doesn't execute on the interpreter."""
    main='NavigationMeshTests'
    args=['haxe','-lib','helix-gyre','-cp','engines/gyre/tests',*TEST_PATHS['helix-gyre'],'-main',main,*named(main)]
    run(args+['-js',f'build/tests/{main}.js','-dce','full'])
    value=result(['node',f'build/tests/{main}.js'])
    if native:
        import native_build,sdl3
        found=sdl3.find()
        run(args+['-cpp',f'build/tests/{main}-cpp','-dce','full','-D','analyzer-optimize','-D',native_build.ARCH],env=native_build.env(found))
        native_build.place_runtimes(ROOT/'build/tests'/f'{main}-cpp',found)
        result([str(ROOT/'build/tests'/f'{main}-cpp'/(f'{main}.exe' if sys.platform=='win32' else main))])
    print(f'{main}: {value["checks"]} checks (Node{" and hxcpp" if native else ""})',flush=True)

def standard_trig(native):
    """-D helix-math-standard-trig: listed by the compiler for a build on helix-math, and with it Trig's functions the standard library's
    (StandardTrigTests) under the interpreter, in JS (Node) and, with native, in hxcpp."""
    listed=subprocess.check_output(['haxe','-lib','helix-math','--help-user-defines'],cwd=ROOT,text=True,encoding='utf-8')
    if 'helix-math-standard-trig' not in listed:sys.exit(f"haxe --help-user-defines doesn't list helix-math-standard-trig for -lib helix-math:\n{listed}")
    args=['haxe','-lib','helix-math','-cp','libs/math/tests','-main','StandardTrigTests','-D','helix-math-standard-trig']
    value=result(args+['--interp'])
    run(args+['-js','build/tests/StandardTrigTests.js','-dce','full'])
    result(['node','build/tests/StandardTrigTests.js'])
    if native:
        from native_build import ARCH
        run(args+['-cpp','build/tests/StandardTrigTests-cpp','-dce','full','-D','analyzer-optimize','-D',ARCH])
        result([str(ROOT/'build/tests/StandardTrigTests-cpp'/('StandardTrigTests.exe' if sys.platform=='win32' else 'StandardTrigTests'))])
    print(f'StandardTrigTests: {value["checks"]} checks with -D helix-math-standard-trig (interpreter, Node{" and hxcpp" if native else ""})',flush=True)

def main():
    p=argparse.ArgumentParser(description=__doc__);sub=p.add_subparsers(dest='command',required=True,metavar='command')
    tests=sub.add_parser('test',help="Run the tools' checks, and the tests of the libraries a change can affect (or those named, or --all); --native adds the libraries' tests in hxcpp and the platform's C tests")
    tests.add_argument('libraries',nargs='*',metavar='library',help='a library or engine (helix-services, or services), tested with every library depending on it; without any, those the changes against main belong to')
    tests.add_argument('--all',action='store_true',help='test every library, whatever changed (CI)')
    tests.add_argument('--dry-run',action='store_true',help='print the selection, its reasons and the tools\' checks, without running anything')
    tests.add_argument('--native',action='store_true');tests.add_argument('--audio-device',action='store_true',help='with --native, probe the audio device too (doesn\'t produce any sound; follows helix-platform)')
    a=p.parse_args()
    if a.audio_device and not a.native:p.error('--audio-device requires --native')
    if a.all and a.libraries:p.error('--all selects every library: name libraries or pass --all, not both')
    selected,reasons=select(a.libraries,a.all)
    print('helix.py test: '+(', '.join(selected) if selected else 'the tools\' checks alone, not any library'),*reasons,sep='\n',flush=True)
    print('The tools\' checks:',*('  '+' '.join(c[1:]) for c in checks(selected)),sep='\n',flush=True)
    if not a.dry_run:test(a.native,a.audio_device,selected)

if __name__=='__main__':main()
