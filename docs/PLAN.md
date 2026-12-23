# The plan

helix is several haxelibs in one repository, built from the bottom up: the libraries, which don't reference any consumer, and the engines
over them, which may own the loop and maintain statics.

## Layers

```
libs/                the libraries
  math/              points, bounds, transforms, curves, deterministic trig   depends on nothing
  geometry/          cameras, rays, meshes, tests on shapes                   depends on math
  tweens/            values along easing curves over time, and sequences      depends on math
  log/               levels and tags, to the console or stdio                 depends on nothing
  jolt/              Jolt Physics with JoltPhysics.js's API, through a C ABI   depends on math
  box2d/             Box2D 3.2 under its C names, through a C ABI             depends on math
  recast/            paths around a level's walls, by Recast and Detour       depends on math
  formats/           file formats read into plain data: glTF, BMFont, fonts   depends on math
  platform/          the hardware and the OS as interfaces and adapters        depends on math, formats
  services/          what an application needs over the platform that isn't drawing
  render/            drawing: 2D and 3D batches, materials, lights, post-processing, over the services (DECISIONS 35)
  ...                later scene and UI
engines/             the engines, each an API an application is written in
  raylib/            helix-raylib: raylib's API over the services (DECISIONS 16)
  ...                later Gyre, what helix-legacy's engine becomes, and a three.js-style one
```

A library imports only the libraries below it that it's built on, and a library never reaches an engine (`tools/check_layers.py`);
an engine's tests execute on every change to a library it's built on (`helix.py test`), so a library's change that breaks an engine is detected in
the same commit. A library is split out only where someone could use it without what it's built on: assets, input, audio and time
require each other, so they're one library, services, with a package each. Each becomes a repository of its own, an engine pinning a
library's version, once the platform has remained stable through a second consumer and is versioned.

## A library

- A haxelib with a README beside its `haxelib.json`: what it is, what it depends on and how to add it to a build.
- Self-sufficient: its tests, examples and size ladder (`libs/<library>/tests/sizes/`) build with it and the libraries below, its C
  vendored in it. Its examples build from hxml files beside them with Haxe alone, each presenting one thing.
- Platform and services: an application constructs what it uses from them, and calls each thing's `poll` from its own loop. They don't
  execute a loop.
- The layers above: they may own the loop, and build a feature when its API is first touched where the API they match requires it. A
  game on them includes what it uses (DECISIONS 15).

## platform versus services

**platform** is the hardware and the OS: one interface per device, one adapter per API, without policy (queues, caches, buses, frame
order or an idea of an asset). **services** is the policy an application requires over it that another engine on the same platform would
take as it is: assets (manifests, cache modes, fetching a file when it's missing or stale), saves, audio buses and fades, input state and
actions, a game clock and timers, config. If it must exist for anything to draw or be heard at all, it's platform. If it's a policy, it's
services. If it's how one application executes (its loop, its order), it's that application's.

## The method

1. **The API,** its types and members with their doc comments without an implementation, agreed with the user; its doc comments are the
   spec, and a trial on its reference precedes any code.
2. **The library,** with its README, tests, examples and ladder from the first commit.
3. **A trial:** a fresh agent on the libraries alone writes a small application; what it guessed wrong is what changes.
