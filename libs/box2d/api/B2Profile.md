# B2Profile

[Back to the library](README.md)

*class* in [`libs/box2d/src/helix/box2d/B2Profile.hx`](../src/helix/box2d/B2Profile.hx), `import helix.box2d.B2Profile;`

The time each part of the last world step used, in milliseconds. `b2World_GetProfile` returns one that Box2D populates.

```haxe
function new()
var step:Float
var pairs:Float
var collide:Float
var solve:Float
var solverSetup:Float
var constraints:Float
var prepareConstraints:Float
var integrateVelocities:Float
var warmStart:Float
var solveImpulses:Float
var integratePositions:Float
var relaxImpulses:Float
var restitution:Float
var storeImpulses:Float
var splitIslands:Float
var transforms:Float
var sensorHits:Float
var jointEvents:Float
var hitEvents:Float
var refit:Float
var bullets:Float
var sleepIslands:Float
var sensors:Float
```

- `new`: Creates one, its fields zero.
- `step`: Milliseconds spent: the whole step.
- `pairs`: Milliseconds spent: updating the broad-phase pairs, which detects new contacts.
- `collide`: Milliseconds spent: updating contacts, the narrow phase.
- `solve`: Milliseconds spent: the solver stage, all of the constraint solving and integration.
- `solverSetup`: Milliseconds spent: preparing the solver's data for the step.
- `constraints`: Milliseconds spent: solving the constraints, in all its stages.
- `prepareConstraints`: Milliseconds spent: preparing the contact and joint constraints.
- `integrateVelocities`: Milliseconds spent: integrating velocities from forces and gravity.
- `warmStart`: Milliseconds spent: warm starting the constraints with the last step's impulses.
- `solveImpulses`: Milliseconds spent: solving the constraints' impulses.
- `integratePositions`: Milliseconds spent: integrating positions from velocities.
- `relaxImpulses`: Milliseconds spent: relaxing the constraints' impulses.
- `restitution`: Milliseconds spent: applying restitution.
- `storeImpulses`: Milliseconds spent: storing impulses to warm start the next step.
- `splitIslands`: Milliseconds spent: splitting islands that aren't connected any longer.
- `transforms`: Milliseconds spent: updating the transforms and broad-phase boxes of bodies that moved.
- `sensorHits`: Milliseconds spent: detecting sensor overlaps for moving shapes.
- `jointEvents`: Milliseconds spent: reporting joint events.
- `hitEvents`: Milliseconds spent: reporting contact hit events.
- `refit`: Milliseconds spent: refitting the broad-phase trees.
- `bullets`: Milliseconds spent: continuous collision for bullet bodies.
- `sleepIslands`: Milliseconds spent: putting islands to sleep.
- `sensors`: Milliseconds spent: updating sensor events.
