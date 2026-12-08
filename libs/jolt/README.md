# helix-jolt

[Jolt Physics](https://github.com/jrouwe/JoltPhysics) 5.7 for Haxe, with the API of [JoltPhysics.js](https://github.com/jrouwe/JoltPhysics.js),
Jolt's own JavaScript binding: the same classes, members and constants, in Jolt's C++ names. Natively Jolt is compiled into the
application by hxcpp; in a page it executes as a WebAssembly module (`jolt.wasm`) the library ships, so the two targets don't require a
C++ toolchain beyond hxcpp's.

It depends on helix-math: `Vec3`, `Quat` and `Mat44` wrap helix-math's `Vector3`, `Quaternion` and `Matrix4`, and pass as them without
a copy, so a body's transform passes straight to helix-raylib's `DrawMeshInstanced`.

```hxml
-lib helix-jolt
--macro helix.jolt.Jolt.copyWasm("web")
```

```haxe
import helix.jolt.*;
import helix.jolt.Jolt.*; // Jolt's constants, such as EMotionType_Dynamic
```

It contains rigid bodies, the layers, the common shapes, ray, point, shape and swept-shape queries, contact events and the common
constraints. `Jolt`'s doc describes how the module loads and what is freed how, and each extra's doc names it as one.

The module is single precision, single threaded and cross-platform deterministic: the same steps from the same state produce the same
bits natively and in a page.

[llms.txt](llms.txt) is a one-page summary for agents: a world, the types, the rules agents get wrong, and the names other engines use mapped to
JoltPhysics.js's names.

## Building it

`python3 tools/gen_jolt.py` in the checkout vendors Jolt from the pinned release, writes hxcpp's list of its sources
(`vendor/jolt/files.xml`), and builds `wasm/jolt.wasm` with Emscripten. An application's native build compiles Jolt with it, so an
application doesn't require anything but hxcpp. Its tests execute the same scene in Node and natively, and compare the two:
`python3 helix.py test --native`.

## Third-party code

- [Jolt Physics](https://github.com/jrouwe/JoltPhysics) 5.7.0, by Jorrit Rouwe: `vendor/jolt/Jolt`, unchanged, and in `wasm/jolt.wasm`.
  MIT, `vendor/jolt/LICENSE`.
