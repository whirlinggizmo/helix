# Wardens on Gyre's draft (2026-12-05)

Whether agents can build Wardens against Gyre's draft from its types and doc comments alone. Three fresh Sonnet agents, each a
`claude -p` in a directory of its own outside any repository, in the blind trials' sandbox (`run_entrant.py --engine gyre`), at
`a1008916`. Each was given Wardens' spec and assets, the gyre brief, Gyre's README and sources, and the API references of
helix-services (with its llms.txt), helix-tweens, helix-math, helix-geometry and helix-platform. The program is compiled for
JavaScript and not run, so it isn't graded against the spec's items: what the trial reads is where an entrant found no call, guessed,
or would change the API (each entrant's NOTES.md).

| Entrant | Cost | Time | Turns | Lines | Compile errors |
|---|---:|---:|---:|---:|---:|
| sonnet-1 | $1.06 | 4.2 min | 17 | 1,161 | 0 |
| sonnet-2 | $0.99 | 4.3 min | 19 | 1,324 | 0 |
| sonnet-3 | $1.13 | 4.2 min | 18 | 1,246 | 0 |

Every program compiled at its first build and the draft's sources were left unchanged. Each loaded with `loadModelData` and
`loadAnimationData`, added the animations with `addAnimations`, posed its parts with `bindSkeleton`, and used `compileSurface`,
`ParticleEmitter3d`, `UiStick` and the services' saves.

Found by all three:

- **A pause can't keep the music.** `Application.suspended` stops every suspendable voice, and `Voice` doesn't have the
  `suspendable` flag the docs refer to (open point 5). Each froze its world by hand: its own flag, the layers' speed or `pause`, the
  emitter paused. Two asked for a subtree to be paused (`Node3d.paused`).
- **A value per node in a surface shader.** The hit flash and each spawn warning required a material of their own, copied by hand
  without `Material3d.clone`, losing any authored map `Material3d` doesn't expose.
- **A rigid weapon in a skinned hand.** Nothing states how a weapon file's unskinned mesh is placed. Each used `createBoneNode` and
  the bone's inverse bind matrix from `ModelData`. All asked for a documented attachment.
- **Focus on the touch buttons.** The arrow keys might focus the pause button during play and Space press it.
- **`UiSkin.cellPadding`:** whether it applies to every state or the short one alone.

Found by two: a model that is a skeleton alone, for modular parts (both bound four parts to a hidden head); a call that moves a
node without interpolation, for pooled nodes; UI anchors that stretch to the parent; a new emitter's state; whether `saves` is loaded
before the first scene. By one: a layer's animation length, moving a playing animation to another layer, a minimum framed width for
the camera, which way models face, and the `Model3d` example's bone "Spine", which this skeleton doesn't have (`Abdomen`).

Not answered: whether any program works, as nothing ran.

## Round 2, at 56817a0e

The draft was changed for round 1's five agreed findings: `Application.suspendedAudio` and `Scene.uiTweens`, a value per model
(`Model3d.setFloat` and its kin) and `Material3d.clone`, `bindSkeleton` for a weapon file's mesh under a bone, `UiButton.focusable`,
and the example's bone `Abdomen`.

| Entrant | Cost | Time | Turns | Lines | Compile errors |
|---|---:|---:|---:|---:|---:|
| round2-1 | $0.83 | 3.4 min | 18 | 1,239 | 0 |
| round2-2 | $0.99 | 3.8 min | 22 | 1,320 | 0 |
| round2-3 | $0.91 | 3.6 min | 18 | 1,292 | 0 |

Each paused with `suspended` and its effects in `suspendedAudio`, flashed with `setFloat`, bound its weapon with `bindSkeleton`, and
kept its touch buttons out of the focus. None raised round 1's findings again.

Found by all three: a surface shader can't be given to a file's material (`clone` keeps its shader), so the flash's materials were
built by hand, losing the maps `Material3d` doesn't expose; a model that is a skeleton alone (five of six over both rounds); UI anchors
that stretch to the parent; `cellPadding` for each state; who loads and polls `saves`. Found by two: moving a node without
interpolation; a focused look for a button without a four-state skin; `compileSurface` declared as a function, not a macro, so its
files weren't checked; whether `tint` and model values reach bound models. By one: moving a playing animation to another layer,
the emitter's initial state, a resize callback.

## Round 3, at 13133a5e

The draft was changed for round 2's five findings: `Material3d.clone(?shader)`, `Model3d.data` of the same skeleton retaining the
pose and the bound models, `UiNode.stretch` (`UiStretch`), `UiSkin.cellPaddings`, and the saves loaded before the first scene.

| Entrant | Cost | Time | Turns | Lines | Compile errors |
|---|---:|---:|---:|---:|---:|
| round3-1 | $1.06 | 3.7 min | 21 | 1,267 | 0 |
| round3-2 | $0.87 | 3.5 min | 18 | 1,284 | 0 |
| round3-3 | $0.92 | 3.6 min | 21 | 1,313 | 0 |

Each used `clone` with the flash shader, swapped a part through `data`, stretched its shade and bars, and gave its pressed state
`cellPaddings`. None hid a head to own the skeleton, and none raised round 2's findings again.

Found by all three: a call that places a node without interpolation, and what is interpolated; a new emitter's state; a call that
moves a playing animation to another layer, written by hand each time (`play` and `time` copied). Found by two: `tint` and
`setFloat` covering a character's bound models; what `lit = false` does with a surface shader; a draw order for `Sprite3d`, for a
health bar over a head; a modal UI node. All three noted that `compileSurface` didn't check the shaders, as the draft is externs.

## Round 4, at 8b168e03

The draft was changed for round 3's three findings: interpolation stated with `Node3d.resetInterpolation`, a new emitter `Playing`
with bursts in every state, and `AnimationLayer3d.setBone`.

| Entrant | Cost | Time | Turns | Lines | Compile errors |
|---|---:|---:|---:|---:|---:|
| round4-1 | $0.91 | 3.7 min | 18 | 1,269 | 0 |
| round4-2 | $1.01 | 3.6 min | 22 | 1,253 | 0 |
| round4-3 | $0.94 | 3.6 min | 16 | 1,226 | 0 |

Each placed its pooled nodes with `resetInterpolation`, moved its attack between layers with `setBone`, and burst a new emitter.
None raised round 3's findings again.

What remains is spread: a health bar in the world, or a draw order for `Sprite3d` (all three); a shader, `tint` and values set on a
model's every part and bound model in one call (two, and two in round 3); a modal UI node (two); what `lit = false` does with a
surface shader (two); pooling nodes (two); an animation played once that stops its layer or returns to the one before (two). The
trials of the draft stop here: the next findings require Gyre to be built and run.

## Round 5, at cebf3c0e: handles

After round 4 the draft's resources became handles: `Resources` is Gyre's own registry and returns a `ResourceHandle<T>`, valid at
once, with the properties `ready`, `failed` and `resource`. A property that refers to a resource is named as a handle
(`modelDataHandle`, `imageHandle`, `fontHandle`, `meshHandle`, `textureHandle`), a resource created in code is retained by
`createMesh3d` and its kin, and a sound is played from its handle (`Application.playAudio`, `playAudioStream`).

| Entrant | Cost | Time | Turns | Lines | Compile errors |
|---|---:|---:|---:|---:|---:|
| round5-1 | $1.01 | 3.4 min | 18 | 1,239 | 0 |
| round5-2 | $0.97 | 3.7 min | 20 | 1,249 | 0 |
| round5-3 | $0.90 | 3.2 min | 18 | 1,061 | 0 |

Each worked with handles alone: none read `resource`, `ready` or `failed`. Each held its generated meshes with `createMesh3d`,
assigned `imageHandle` and `modelDataHandle`, and played its sounds with `playAudio` and `playAudioStream`. None wrote a guess about
a handle. Two asked whether a bound model stays bound when its own `modelDataHandle` is set (the doc states the owner's case), and
two whether a model's parts exist at once for data that is ready.

## Round 6, at 92aa7a4b: a sound played by an object

`AudioPlayer` replaced `Application.playAudio` and `playAudioStream`: an object assigned a sound's handle, with its group, volume,
pitch, pan and loop, and `play`, `pause`, `resume` and `stop`.

| Entrant | Cost | Time | Turns | Lines | Compile errors |
|---|---:|---:|---:|---:|---:|
| round6-1 | $1.53 | 3.8 min | 20 | 1,291 | 0 |
| round6-2 | $1.42 | 4.5 min | 22 | 1,276 | 0 |
| round6-3 | $1.17 | 3.4 min | 19 | 1,225 | 0 |

Each played its effects with `new AudioPlayer` and its music with `AudioPlayer.fromStream`, and none opened a handle or called the
services' `audio.play`. One was unsure whether a player's `volume` applies to a voice already playing, and one whether a player is
disposed in `Scene.exit`. Both are now stated in `AudioPlayer`'s doc comments.

## Round 7, at fa471a0c: Gyre's llms.txt

Gyre's one-page `llms.txt` (7 KB) was handed to each entrant, and the brief started there. The draft was otherwise round 6's.

| Entrant | Cost | Time | Turns | Lines | Characters read | Output tokens | Compile errors |
|---|---:|---:|---:|---:|---:|---:|---:|
| round7-1 | $1.34 | 6.9 min | 23 | 1,606 | 257k | 60k | 0 |
| round7-2 | $1.37 | 7.0 min | 23 | 1,522 | 177k | 60k | 0 |
| round7-3 | $1.25 | 6.3 min | 25 | 1,536 | 247k | 55k | 0 |

Against round 6 (the draft's sources and README alone): about 40% less was read (227k characters against 387k a run), and each
entrant still opened 4 to 10 of the draft's sources. The cost was the same ($1.32 against $1.37 a run), as the output rose by
about 60% (58k tokens against 36k), the programs by about 23% (1,555 lines against 1,264), and the time from about 4 to about 7
minutes. Three runs a round don't show whether the longer programs are a result of the page.

## Round 8, at ba558e76: the built engine

Gyre is built now, with arcade collision, picking and the pointer, so the entrants built against the engine and ran it. Each built
natively against the checkout's helix-gyre (`run_entrant.py --engine gyre`) and ran its program on the private display, 1280 x 720,
with `run.py` pressing keys, clicking and taking screenshots. It was given Gyre's README, llms.txt and API reference, and the
libraries' API references as before. The brief asked it to build and run as it went, with 3 hours, as helix-raylib's native brief
does. One trial ran at a time. Each program was shot by `take_screenshots.py` and graded blind by a fresh Sonnet from its code and
shots, without its notes, against `grading.md`'s 37 items.

| Entrant | Cost | Time | Turns | Lines | Characters read | Output tokens | Builds | Runs | Compile errors | Runtime errors | Items met |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| round8-1 | $2.49 | 14.9 min | 65 | 1,486 | 228k | 66k | 7 | 15 | 0 | 2 | 36 |
| round8-2 | $3.16 | 22.7 min | 80 | 1,522 | 144k | 84k | 19 | 23 | 1 | 0 | 36 |
| round8-3 | $2.63 | 22.3 min | 80 | 1,503 | 143k | 77k | 21 | 29 | 3 | 0 | 36 |

Each met 36 of the 37 items, and none crashed. The one item each missed is the 0.2 second blend: each played its attacks, hits and
deaths at 0.05 to 0.15 seconds. Each stopped well inside its budget and said the spec was met. The cost is about twice a draft
round's ($2.76 against $1.32 a run), and the time three to four times. Every program drew 11 or 12 frames a second at 200 enemies on
the display's software renderer, so speed wasn't judged.

The runtime errors were round8-1's. It read `saves` in `main` before `run`, and the saves refused it. It kept handles in statics
across scenes, and the registry refused a released handle after Restart. Both messages named the cause, and it fixed both.

What each used:

- **Collision.** None used `Body3d` or `Collider3d`. Each clamped the warden and the enemies to the arena and pushed the enemies apart
  with its own pass. round8-2 cited the README's "Wardens is played without it". round8-3 found that `pushable` requires colliders and
  judged it unfit for 200.
- **Picking.** None used `pick` or `pickRay`, as the spec has no use for them. round8-1 set `pickable = false` on its ground and ring.
- **Pause.** Each paused with `Scene.paused` and kept its music with `processMode = Always`. None wrote a guess about it.
- **Posing.** Each bound the four parts and the weapon files with `bindSkeleton`, ran its attack on `createLayer("Abdomen")`, and moved
  it to the whole body with `setBone(null)` while standing. Each swapped gear through `modelDataHandle`, and round8-2 saw the part
  change without a jump, on the skeleton's owner too.

Found by all three:

- **A health bar in the world.** Each drew two `Sprite3d` squares, the fill anchored at its left and its `width` set.
- **A per-model value breaks the instancing.** `setFloat` on a model draws it apart, so each flashed its enemies by swapping the
  parts' `materialHandle` to a `cloneMaterial3d` with the flash shader for 0.1 seconds.
- **A modal UI node.** Each covered the view with a shade and hid what was under it by hand.
- **Pooling nodes.** Each pooled its enemies, gems and bullets by hand, with `resetInterpolation` on reuse.
- **A whole-body layer.** `createLayer` requires a bone, so each created one at `Abdomen` and called `setBone(null)`. Two asked for
  `createLayer(null)`, and one for `setBone`'s doc to state that null is allowed.

Found by two: a focused state for a button's text color (`UiButton` with a light focused cell). By one: `Model3d.boneNames`, a way
to read the engine's draw counts, a first touch that steers the stick it shows, a `findChild` typed for UI, a message for saves read
before `run`, and asking whether an edge is in view.

In Gyre itself: every run prints a sokol warning that a texture sampler isn't found in a program (`surfaceTexture`, and in round8-3's
runs `instanceTint`). Two entrants noted it and left it. Nothing else misbehaved.

The harness: round8-3 held a key down without releasing it, and its next runs walked by themselves, as the private display lasts the
session. `run.py` now releases each held key at a run's end.
