# Performance

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/Performance.hx`](../src/helix/gyre/Performance.hx), `import helix.gyre.Performance;`

Represents what the last frame cost: the milliseconds spent on each part of it and the counts of what it did, read from `Application.performance` at any time, to display on a HUD or to discover what a slow frame spends its time on. Each frame's figures replace the last's. A time's name ends in `Time` and is in milliseconds; the rest are counts.

The times are measured on the CPU: `drawTime` is the commands' recording, not the GPU's work, which appears in `presentTime` when the GPU is behind. `computeAverage` averages the last frames, so a figure on a HUD doesn't change every frame.

```haxe
var p = app.performance.computeAverage(60, average);
label.text = '${p.frameTime} ms: physics ${p.physicsTime}, draw ${p.drawTime}, ${p.drawCount} draws';
```

```haxe
function new()
static inline var HISTORY:Int
var frameTime(default, null):Float
var updateTime(default, null):Float
var physicsTime(default, null):Float
var animationTime(default, null):Float
var skinningTime(default, null):Float
var drawTime(default, null):Float
var presentTime(default, null):Float
var physicsStepCount(default, null):Int
var drawCount(default, null):Int
var shadowDrawCount(default, null):Int
var instanceCount(default, null):Int
var triangleCount(default, null):Int
var bodyCount(default, null):Int
var colliderCount(default, null):Int
var colliderTestCount(default, null):Int
var triangleTestCount(default, null):Int
var skinnedModelCount(default, null):Int
var boneCount(default, null):Int
function computeAverage(frameCount:Int, ?out:Performance):Performance
```

- `new`: Creates a set of figures, all 0, for `computeAverage` to write to.
- `HISTORY`: The most frames `computeAverage` averages.
- `frameTime`: Gets the milliseconds spent on the frame's work, from reading the input to presenting the frame. The time between frames, which also contains the wait for the next, is `Application.fps`'s.
- `updateTime`: Gets the milliseconds spent in the application's code: the scene's `update` and `fixedUpdate`, and the tweens.
- `physicsTime`: Gets the milliseconds spent on the fixed steps' collision: the bodies moved and pushed, the touches detected and reported.
- `animationTime`: Gets the milliseconds spent on the skinned models' animations: their layers sampled and blended, and their bones placed.
- `skinningTime`: Gets the milliseconds spent on the skinned models' skins: each bone's matrix for the GPU computed from its pose.
- `drawTime`: Gets the milliseconds spent drawing on the CPU: the layers culled, sorted and their commands recorded, the skins apart (`skinningTime`).
- `presentTime`: Gets the milliseconds spent ending and presenting the frame: the GPU's work appears here when the CPU waits on it, and the display's when presenting waits for it (vsync).
- `physicsStepCount`: Gets the number of fixed steps the frame executed: 0, 1, or more after a slow frame.
- `drawCount`: Gets the number of draws submitted to the GPU, the shadows' included.
- `shadowDrawCount`: Gets the number of the draws that drew shadow maps.
- `instanceCount`: Gets the number of instances drawn, over every draw: a draw of 200 models is 200.
- `triangleCount`: Gets the number of triangles drawn, over every draw and instance.
- `bodyCount`: Gets the number of bodies moved in a step, 2D and 3D, averaged over the frame's steps; the last frame with steps' while a frame doesn't have any.
- `colliderCount`: Gets the number of colliders in the stepped layers, bodies included, averaged as `bodyCount`.
- `colliderTestCount`: Gets the number of colliders the layers' grids found near a body's path, a cast or a query, each then tested: the work of the broad phase passed to the shapes'.
- `triangleTestCount`: Gets the number of mesh colliders' triangles found near a body's path, a cast or a query, each then tested. A body reuses those it found while it stays near them and the solids don't change, and they aren't counted again.
- `skinnedModelCount`: Gets the number of skinned models whose skins were computed.
- `boneCount`: Gets the number of bones computed for the skins, over every skinned model.
- `computeAverage`: Writes the averages of the last frames' figures, each count rounded.
  - `frameCount`: How many of the last frames to average, from 1 to `HISTORY`; fewer while the application hasn't drawn that many.
  - `out`: The figures to write to; new ones when omitted.
  - returns: The averages: `out` when provided.
