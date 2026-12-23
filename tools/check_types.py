"""Type-check every Haxe entry point of every library on the targets it supports, without building anything (haxe --no-output).

For refactors: an API change is done when this passes, then the checks that run code. It doesn't compile C++. It
checks each library's tests on the interpreter. The platform's examples and its graphics, audio, window and HTTP tests are checked
with the library alone, as their own hxml files build them, and Gyre's examples as theirs build them, for the browser and (unless
--web) natively. The size ladders' rungs are checked for the browser. The adapter rule and the layers are checked first."""
import os
from pathlib import Path
import subprocess
import sys

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'tools'))
import pins  # noqa: E402
pins.use_haxelib()

def targets(web=False):
    """(label, haxe arguments) for each entry point and target; with web, the browser's alone."""
    found=[]
    for main in ('PlatformTests','ShaderCompilerTests'):found.append((f'platform {main}',['-lib','helix-platform','-cp','libs/platform/tests','-main',main,'--interp']))
    found.append(('log LogTests',['-lib','helix-log','-cp','libs/log/tests','-main','LogTests','--interp']))
    for main in ('TrigTests','RandomTests','CurveTests','VectorTests','TrigBits'):found.append((f'math {main}',['-lib','helix-math','-cp','libs/math/tests','-main',main,'--interp']))
    found.append(('math StandardTrigTests',['-lib','helix-math','-cp','libs/math/tests','-main','StandardTrigTests','-D','helix-math-standard-trig','--interp']))
    found.append(('geometry AabbTests',['-lib','helix-geometry','-cp','libs/geometry/tests','-main','AabbTests','--interp']))
    for main in ('TweenTests','TweenSequenceTests'):found.append((f'tweens {main}',['-lib','helix-tweens','-cp','libs/tweens/tests','-main',main,'--interp']))
    for main in ('GltfTests','ObjTests','BmFontTests','TrueTypeTests','TiledTests'):found.append((f'formats {main}',['-lib','helix-formats','-cp','libs/formats/tests','-main',main,'--interp']))
    # Each platform example and the graphics, audio, window and HTTP tests, with the library alone, on both targets (their own hxml files build them:
    # tools/test_platform.py).
    for directory,main in [(p.parent,'Main') for p in sorted((ROOT/'libs/platform/examples').glob('*/Main.hx'))]+[(ROOT/'libs/platform/tests/graphics','GraphicsTests'),(ROOT/'libs/platform/tests/audio','AudioTests'),(ROOT/'libs/platform/tests/window','WindowTests'),(ROOT/'libs/platform/tests/http','HttpTests')]:
        name=f'platform example {directory.name}' if main=='Main' else f'platform {directory.name} tests'
        found.append((f'{name} js',['-lib','helix-platform','-cp',str(directory.relative_to(ROOT)),'-main',main,'-js','build/check_types.js']))
        if not web:found.append((f'{name} cpp',['-lib','helix-platform','-cp',str(directory.relative_to(ROOT)),'-main',main,'-cpp','build/check_types-cpp']))
    # helix-render whole, on both targets; its tests on the interpreter; its examples as their own hxml files build them.
    found.append(('render js',['-lib','helix-render','--macro',"include('helix.render')",'-js','build/check_types.js']))
    if not web:found.append(('render cpp',['-lib','helix-render','--macro',"include('helix.render')",'-cpp','build/check_types-cpp']))
    for main in sorted(p.stem for p in (ROOT/'libs/render/tests').glob('*Tests.hx')):found.append((f'render {main}',['-lib','helix-render','-cp','libs/render/tests','-main',main,'--interp']))
    found.append(('render pixel tests js',['-lib','helix-render','-cp','libs/render/tests/pixels','-main','PixelTests','-js','build/check_types.js']))
    if not web:found.append(('render pixel tests cpp',['-lib','helix-render','-cp','libs/render/tests/pixels','-main','PixelTests','-cpp','build/check_types-cpp']))
    for directory in sorted(p.parent for p in (ROOT/'libs/render/examples').glob('*/Main.hx')):
        found.append((f'render example {directory.name} js',['-lib','helix-render','-cp',str(directory.relative_to(ROOT)),'-cp','libs/render/examples','-main','Main','-js','build/check_types.js']))
        if not web:found.append((f'render example {directory.name} cpp',['-lib','helix-render','-cp',str(directory.relative_to(ROOT)),'-cp','libs/render/examples','-main','Main','-cpp','build/check_types-cpp']))
    # helix-jolt whole, its tests and its examples, on both targets.
    found.append(('jolt js',['-lib','helix-jolt','--macro',"include('helix.jolt')",'-js','build/check_types.js']))
    if not web:found.append(('jolt cpp',['-lib','helix-jolt','--macro',"include('helix.jolt')",'-cpp','build/check_types-cpp']))
    for directory,main in [(p.parent,'Main') for p in sorted((ROOT/'libs/jolt/examples').glob('*/Main.hx'))]+[(ROOT/'libs/jolt/tests','JoltTests')]:
        name=f'jolt example {directory.name}' if main=='Main' else 'jolt tests'
        found.append((f'{name} js',['-lib','helix-jolt','-cp',str(directory.relative_to(ROOT)),'-main',main,'-js','build/check_types.js']))
        if not web:found.append((f'{name} cpp',['-lib','helix-jolt','-cp',str(directory.relative_to(ROOT)),'-main',main,'-cpp','build/check_types-cpp']))
    # helix-box2d whole, its tests and its examples, on both targets.
    found.append(('box2d js',['-lib','helix-box2d','--macro',"include('helix.box2d')",'-js','build/check_types.js']))
    if not web:found.append(('box2d cpp',['-lib','helix-box2d','--macro',"include('helix.box2d')",'-cpp','build/check_types-cpp']))
    for directory,main in [(p.parent,'Main') for p in sorted((ROOT/'libs/box2d/examples').glob('*/Main.hx'))]+[(ROOT/'libs/box2d/tests','Box2dTests')]:
        name=f'box2d example {directory.name}' if main=='Main' else 'box2d tests'
        found.append((f'{name} js',['-lib','helix-box2d','-cp',str(directory.relative_to(ROOT)),'-main',main,'-js','build/check_types.js']))
        if not web:found.append((f'{name} cpp',['-lib','helix-box2d','-cp',str(directory.relative_to(ROOT)),'-main',main,'-cpp','build/check_types-cpp']))
    # helix-recast whole, its tests and its examples, on both targets.
    found.append(('recast js',['-lib','helix-recast','--macro',"include('helix.recast')",'-js','build/check_types.js']))
    if not web:found.append(('recast cpp',['-lib','helix-recast','--macro',"include('helix.recast')",'-cpp','build/check_types-cpp']))
    for directory,main in [(p.parent,'Main') for p in sorted((ROOT/'libs/recast/examples').glob('*/Main.hx'))]+[(ROOT/'libs/recast/tests','RecastTests')]:
        name=f'recast example {directory.name}' if main=='Main' else 'recast tests'
        found.append((f'{name} js',['-lib','helix-recast','-cp',str(directory.relative_to(ROOT)),'-main',main,'-js','build/check_types.js']))
        if not web:found.append((f'{name} cpp',['-lib','helix-recast','-cp',str(directory.relative_to(ROOT)),'-main',main,'-cpp','build/check_types-cpp']))
    # helix-raylib whole, on both targets: its modules, internals and extras, which the entry points above don't reach.
    found.append(('raylib js',['-lib','helix-raylib','--macro',"include('helix.raylib')",'-js','build/check_types.js']))
    if not web:found.append(('raylib cpp',['-lib','helix-raylib','--macro',"include('helix.raylib')",'-cpp','build/check_types-cpp']))
    # Gyre whole, on both targets, and its tests on the interpreter over the services' fakes, but for the navigation meshes', as helix-recast
    # doesn't execute there.
    found.append(('gyre js',['-lib','helix-gyre','--macro',"include('helix.gyre')",'-js','build/check_types.js']))
    if not web:found.append(('gyre cpp',['-lib','helix-gyre','--macro',"include('helix.gyre')",'-cpp','build/check_types-cpp']))
    for main in sorted(p.stem for p in (ROOT/'engines/gyre/tests').glob('*Tests.hx')):found.append((f'gyre {main}',['-lib','helix-gyre','-cp','engines/gyre/tests','-cp','libs/services/tests','-main',main,*(['-js','build/check_types.js'] if main=='NavigationMeshTests' else ['--interp'])]))
    # Gyre's examples, on both targets, as their own hxml files build them, without the files those copy beside the output.
    for directory in sorted(p.parent for p in (ROOT/'engines/gyre/examples').glob('*/Main.hx')):
        found.append((f'gyre example {directory.name} js',['-lib','helix-gyre','-cp',str(directory.relative_to(ROOT)),'-main','Main','-js','build/check_types.js']))
        if not web:found.append((f'gyre example {directory.name} cpp',['-lib','helix-gyre','-cp',str(directory.relative_to(ROOT)),'-main','Main','-cpp','build/check_types-cpp']))
    # The size ladder's rungs, the browser's (tools/gen_sizes.py builds them so).
    for library in ('platform','services','render'):
        for rung in sorted((ROOT/'libs'/library/'tests/sizes').glob('*/Main.hx')):
            found.append((f'{library} size {rung.parent.name}',['-lib',f'helix-{library}','-cp',str(rung.parent.relative_to(ROOT)),'-main','Main','-js','build/check_types.js']))
    for rung in sorted((ROOT/'engines/gyre/tests/sizes').glob('*/Main.hx')):
        found.append((f'gyre size {rung.parent.name}',['-lib','helix-gyre','-cp',str(rung.parent.relative_to(ROOT)),'-main','Main','-js','build/check_types.js']))
    return found

def main():
    import argparse
    parser=argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--web',action='store_true',help="the browser's alone, without the native target")
    parser.add_argument('--no-output',action='store_true',help='accepted for the habit: it never builds anything (haxe --no-output)')
    web=parser.parse_args().web
    # The adapter rule and the layers, checked first.
    failures=subprocess.run([sys.executable,'tools/check_adapters.py'],cwd=ROOT).returncode!=0
    failures+=subprocess.run([sys.executable,'tools/check_layers.py'],cwd=ROOT).returncode!=0
    for label,args in targets(web):
        # Every application names its company and product (ApplicationName); the label names the product.
        named=['-D','helix-company=helix','-D','helix-product='+'-'.join(label.split())]
        result=subprocess.run(['haxe',*args,*named,'--no-output'],cwd=ROOT,capture_output=True,text=True,encoding='utf-8')
        ok=result.returncode==0
        print(('ok   ' if ok else 'FAIL ')+label,flush=True)
        if not ok:failures+=1;print('     '+result.stderr.strip().replace('\n','\n     ')[:4000])
    sys.exit(1 if failures else 0)

if __name__=='__main__':main()
