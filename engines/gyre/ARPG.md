# Gyre's yardstick: an action RPG

Gyre is judged by one game: a 3D action RPG in the style of Path of Exile 2, seen from above, with a hero fighting crowds of
monsters through dark dungeons. The game, its seven playable milestones, their bars, the targets, the frame's budget and how a run is
measured are the ARPG suite's, in its own repository: [whirlinggizmo/experiments-arpg](https://github.com/whirlinggizmo/experiments-arpg)
(docs/SPEC.md and docs/MEASUREMENTS.md, at e5b6234). Engines are compared on it. This file states what Gyre has for each milestone,
what it still needs, and the order Gyre builds them in.

Each milestone's new API is written as members and doc comments and agreed before its code, as the renderer's was (RENDERER.md). A
change to the renderer or the platform is written as a proposal first. Spreading the work over several cores is THREADS.md's.

## M1. One room, one hero

Has: the level's mesh collision, `Body3d` with steps and slopes, `SceneLayer3d.pickRay` for the cursor's place on the ground, the camera, and
animation layers with bone masks and crossfades (`AnimationLayer3d`), so an attack plays on the upper body while the legs walk.

Needs: a 2D blend space (the walk clips blended by the angle between moving and facing, and by speed), animation events (a named time
in a clip), and the suite's character with directional walk clips.

## M2. A pack fight

Has: `SceneLayer3d.findColliders` for an attack's shape, and `ParticleEmitter3d`'s bursts.

Has too: `NavigationMesh3d`, built from the level's colliders, and the paths found on it; and `NavigationAgent3d`, which moves a monster
along its path around the others.

Needs: square particles for the death burst. The steps of an attack and each monster's states are the application's own code, over
`AnimationLayer3d` and the data the suite gives.

## M3. The horde

Has: the crowd tool (tools/run_crowd.py), and its collision step at 600 monsters reduced from 21.3 to 14.1 ms on the page.

Needs: several skinned parts driven by one skeleton and one animation state, with parts and wearables swapped at runtime; the
crowd's monsters separated after their moves rather than pushed during them; and the collision, the posing and the skins on several
cores where the target allows (THREADS.md).

## M4. It looks like a dungeon

Has: directional, point and spot lights, a surface lit by every light that reaches it (clustered forward lighting), up to 16 casting shadows in a layer, a model's as its meshes', a blob or none; lights that leave some models out; the graphics settings
(`GraphicsSettings`: the resolution's scale, the antialiasing, the shadow map's size and filter, how decals are drawn); decals (`Decal3d`);
particles, dots or a sheet's pictures, lit or not (`ParticleEmitter3d`); metallic-roughness textures, normal maps and occlusion; `Trail3d`; and bloom and color grading (`SceneLayer3d.bloomStrength`, `contrast`,
`saturation`, `colorFilter`, `exposure`).

## M5. Loot and UI

Has: outlines (`Model3d.outlineColor`); the UI's labels, images, panels and bars (`UiLabel`, `UiImage`, `UiPanel`, `UiBar`), and `Text2d`; an item's or
the hero's model in the UI (`UiModel3d`).

Needs: labels placed at a 3D place on the screen and kept apart, and an inventory grid with drag and drop.

## M6. A level, not a room

Has: `Resources` loading in the background per scene, and the services' saves (helix.services.saves).

Needs: areas loaded while the player walks, nav tiles joined as they load, and the game's state written to a save and read back.

## M7. Players together

Has: fixed steps and collision deterministic across targets, which serve prediction and replays.

Needs: networking as its own library, an authoritative server, replication, and prediction with correction.

## The order

The milestones are built in their order. Animation and the nav mesh come before the lighting, because M1 and M2 can't be played
without them. M3's measuring continues alongside M1 and M2, as the crowd's numbers are already being reduced.
