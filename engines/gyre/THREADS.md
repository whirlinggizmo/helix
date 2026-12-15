# Gyre on several cores: a proposal

A proposal, not built. It states how Gyre could spread a frame's work over several cores, natively and in a page, what each way costs,
and the order to try them. ARPG.md's M3 (the horde) is what it serves. Nothing here is built before it is agreed, and the platform's
part is a proposal of its own (PLATFORM.md).

## 1. Where a frame's time goes

With 600 monsters in the crowd tool's page, a fixed step's collision costs 14.1 ms, and the drawing about 6 ms, on one core. At 60
frames a second a step's collision must reach about 8 ms. Sections 2 and 3 split the work by what it reads and writes, because that
decides what can run at once.

| Work | Reads | Writes | Runs at once? |
| --- | --- | --- | --- |
| Posing the models (sampling clips, placing bones) | its model's clips | its model's pose | Yes: each model is its own |
| The skins (each bone's matrix for the GPU) | its model's pose | its model's matrices | Yes |
| Culling and sorting the draws | every node's place | the draw list | Yes, split by node |
| Recording the draws | the draw list | the GPU's commands | No: one GPU context |
| A body's move | every collider near it | its own place, and bodies it pushes | No, as written now |
| Touches, after the moves | every collider's place | each body's list | Yes: nothing moves then |

A body's move is the expensive part, and it can't run beside another's as written: each body pushes the bodies in its way, so the
second body's move reads where the first left it. The determinism hashes lock that order.

## 2. Natively

hxcpp has threads (`sys.thread`), which share the program's objects. A pool of workers (the cores less one, at most 8) runs a phase's
work split in parts, and the main thread waits for the phase to end. The posing, the skins, the culling and the touches go first. Each
part writes only its own outputs, so the results are the same on any number of cores, and the same as one core's.

Costs:

- hxcpp's garbage collector stops every thread to collect. A part that allocates makes every worker wait, so a part's code doesn't
  allocate (Gyre's per-frame code already doesn't).
- A thread that calls into the game's code is a hazard: an application's `update` and `fixedUpdate` always run on the main thread.
- Each phase's start and end cost a few microseconds. A phase of little work stays on the main thread.

## 3. In a page

A page's workers each have their own heap. They can't read the game's objects, only messages and memory shared with them. That leaves
four ways:

- **A. Shared memory.** Workers read and write a `SharedArrayBuffer`. A browser allows one only on a cross-origin isolated page: its
  server sends `Cross-Origin-Opener-Policy: same-origin` and `Cross-Origin-Embedder-Policy: require-corp`. GitHub Pages can't send
  them, so a page there needs a service worker shim that adds them (coi-serviceworker), and an isolated page can't load another
  site's files without their consent. Only work whose data lives in flat typed arrays can be shared: the poses and the skins already
  do, the colliders don't. The workers run the same JavaScript, started in a worker mode.
- **B. A worker that owns the simulation.** The whole fixed step (the game's `fixedUpdate` and the collision) runs in a worker, and
  the main thread draws what it last received. It needs no isolation: each step's places and poses are sent as transferred arrays. But
  a game's nodes would live in two heaps, the drawing would be a step behind, and every reply the game reads now (a body's touches, a
  `findColliders`) would cross between them. Its cost falls on every application.
- **D. Work transferred.** A typed array's buffer is transferred to a worker with `postMessage`, which moves it rather than copying
  it and needs no isolation. The worker does its part and transfers it back. While it's away the main thread can't read it, so it's
  double buffered. The main thread can't wait for a message, so a result is read a frame later at the soonest: the work is
  pipelined. That suits work whose result can be a frame late or is asked for and delivered later: the poses and skins drawn (but not
  bones a game reads, such as a hit shape on a weapon), path queries on the nav mesh, and building nav tiles or preparing a loaded area.
  It doesn't suit a fixed step's moves, which the game reads during the step. Like A, only flat typed arrays can be sent, and the
  constant data (the clips, the nav mesh) is sent once.
- **C. One thread, faster.** The page stays on one core, and the work costs less: the collision's algorithms (what has been done so
  far), and the hot loops in WebAssembly (section 5).

Without isolation, a page still has D: other cores for work that can be a frame late. Work read during a step stays on one core.

## 4. The crowd's moves

The moves can be made to run at once if a monster stops pushing monsters during its move:

1. Each body moves against the level and the solids alone, all at once, each from the step's start.
2. Then the bodies that overlap are separated, pairs found from the moved places, each pair's push computed from them, and all the
   pushes applied after. Each body's result depends only on the step's start, so it's the same on any number of cores.

The cost is a change of behaviour: the hashes change, and a crowd shoves as a crowd rather than as a queue. It also suits a crowd better
on one core: a separation pass is cheaper than a push inside a sweep, which is most of the 14.1 ms. The hero and other bodies that must
not be pushed through walls keep the present move. So this is worth trying first on one core, measured, before any thread.

## 5. WebAssembly kernels

Haxe compiled to WebAssembly through hxcpp and Emscripten carries hxcpp's runtime and garbage collector, megabytes for a page. Gyre
instead keeps its code in JavaScript and moves only its hot loops to WebAssembly, as kernels:

- **A kernel is C over flat arrays:** no objects, no allocation, no libc. The moves against a mesh's triangles, the separation, the
  posing and the skins are candidates.
- **In a page,** it's compiled by clang for wasm32 alone, without Emscripten, and Gyre's JavaScript calls it on arrays in its memory.
  The `.wasm` is generated and committed, as the shaders are, so a page's build doesn't require clang.
- **Natively,** the same C is compiled into the hxcpp build, as the vendored C is. One source serves both targets.
- **Determinism:** compiled with `-ffp-contract=off` natively, so a multiply and an add aren't fused where WebAssembly can't fuse
  them, and the hashes stay the same on every target.
- **With workers,** each worker instantiates the module with a memory of its own (D copies the arrays into it, as a module's memory
  can't be transferred), or every worker shares one memory on an isolated page (A).

A kernel's calls must be few: a body's whole move is one call, not each triangle's test, so a kernel is cut along the work, not along
Gyre's present classes.

**Measured:** Gyre's capsule against a mesh's triangles (`WorldTriangle3d.sweep` with its faces, edges and ends) ported to C, against
Gyre's JavaScript, on Node 24's V8 on the desk machine: the crowd's 600 capsules each swept against the level's triangles near them
(5979 tests, 598 meeting the ground), in one call.

| | JavaScript (Gyre's) | WebAssembly (the C port) |
| --- | --- | --- |
| 600 capsules | 1.59 ms | 0.89 ms |
| 300 capsules | 0.79 ms | 0.43 ms |
| Size | | 8.1 KB, 3.3 KB gzip |

Every result (when and where each capsule met the level, and the normal) was the same to the bit in both. Compiling with SIMD
(`-msimd128`) gained nothing: clang didn't vectorize the scalar code, so SIMD needs code written for it. The test is one part of a
step's collision, so the 1.8 times is the gain on the work moved, not on the step.

**Measured on several cores:** the same kernel built for a shared memory (`-matomics -mbulk-memory`, the memory imported and shared),
each thread's working state its own, the triangles' faces built once before. In a cross-origin isolated page in headless Chromium,
the main thread takes one slice of the bodies and each worker another, all on the module's one `SharedArrayBuffer`. The main thread
wakes them (`Atomics.notify`) and spins until each has counted itself done. Medians of three runs:

| Threads | 600 capsules | 300 capsules | Waking and waiting alone |
| --- | --- | --- | --- |
| JavaScript, 1 | 1.50 ms | 0.72 ms | |
| WebAssembly, 1 | 0.95 ms | 0.44 ms | |
| 2 | 0.44 ms | 0.18 ms | 0.001 ms |
| 4 | 0.19 ms | 0.065 ms | 0.006 ms |
| 8 | 0.069 ms | 0.034 ms | 0.010 ms |
| 16 | 0.043 ms | 0.022 ms | 0.020 ms |

Every thread count's results were the same to the bit as Gyre's JavaScript. Two cautions: the steps ran back to back, so the workers
were awake and their caches warm (more than the cores' count explains), where a game's workers sleep between steps and take longer
to wake; and the machine's 8 fast cores are joined by 16 slower ones past 8 threads.

## 6. The order proposed

1. **The crowd's separation (section 4), on one core.** Measured against the present 14.1 ms at 600. It needs a body option
   (pushing by separation rather than during the move), agreed as members and doc comments first.
2. **A native worker pool** for the posing, the skins, the culling and the touches, and the moves once step 1 makes them independent.
   Measured at 300 and 600. The pool is a platform proposal of its own: threads natively, and in a page workers or none.
3. **The page:**
   - D on any page, for the work that can be a frame late: path queries and nav tiles first (M2, M6), then the poses and skins drawn.
   - Where the page is cross-origin isolated (its own server, itch.io's option, or the shim), A as well: the kernels' memory shared by
     the workers, for the separated moves and the poses and skins within the frame. A page that isn't isolated still runs, on D and
     one core.
   - C throughout: the algorithms, and the kernels (section 5) where they measure faster.
   - B isn't proposed: it changes every application's code for a gain A or C gives without that.

Agreed: section 4's change of behaviour, the WebAssembly kernels, and shared memory where the page is isolated.

## 7. Questions

1. The kernels as a library of their own (tasks over flat arrays: sweeps, separation, skins, paths), its worker pool and loader
   included, for any engine to call: its name and its place in the layers.
