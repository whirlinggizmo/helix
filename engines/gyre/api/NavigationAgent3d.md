# NavigationAgent3d

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/NavigationAgent3d.hx`](../src/helix/gyre/NavigationAgent3d.hx), `import helix.gyre.NavigationAgent3d;`
Types of other libraries it names: [`import helix.math.Vector3;`](../../../libs/math/api/Vector3.md), [`import helix.recast.NavigationPath3d;`](../../../libs/recast/api/NavigationPath3d.md).


Moves a body to a place along a path, around the level's walls and the other agents: one of a pack chasing the hero.

```haxe
var agent = new NavigationAgent3d(navigation, monster);
agent.speed = 3;
agent.arriveDistance = 1.8;
agent.onArrive = () -> monster.attack();

// In the scene's fixedUpdate, a few times a second:
agent.goTo(hero.transform.position);
```

While it moves, it sets the x and z of its body's velocity in each fixed step, after `Scene.fixedUpdate`. The body then moves as any other, so walls stop it and steps are climbed. It doesn't turn the body. While it doesn't move, the velocity is the application's.

Agents of one navigation mesh go around each other. One that isn't moving is avoided too, so the hero has an agent although the player moves it. An agent whose body is disabled (`Collider3d.enabled`), such as a dead monster's, isn't in the way. Agents may still touch where there isn't room: set `Body3d.pushable` for them to part. An agent the others leave without a way on stands for a second or two, still `moving`, and then tries again. It is disposed with its body.

```haxe
function new(navigation:NavigationMesh3d, body:Body3d)
var speed(default, set):Float
var arriveDistance(default, set):Float
var avoidsAgents:Bool
var onArrive:Null<() -> Void>
var moving(default, null):Bool
final path:NavigationPath3d
function goTo(place:Vector3):Bool
function stop():Void
```

- `new`: Creates an agent that isn't moving.
  - `navigation`: The navigation mesh its paths are found on, built for a body of this one's size.
  - `body`: The body it moves.
- `speed`: Gets or sets the speed it moves at, in world units a second, 0 or more, clamped. 4 by default. It eases into it over a fraction of a second, and is slower only while it steers around others or stands.
- `arriveDistance`: Gets or sets how near its path's end the agent arrives, in world units along the path, 0 or more, clamped. 0.1 by default. For a pack, it is the distance they attack from, as they can't all stand at one place.
- `avoidsAgents`: Gets or sets a value indicating whether it steers around the other agents. True by default. When false, it follows its path alone, and the others still go around it.
- `onArrive`: Gets or sets the function called when it arrives, once for each `goTo`: at the place, or at the reachable place nearest it (`path.isPartial`). It is called in the fixed step, once the agent has stopped. It isn't called after `stop`. Null by default.
- `moving`: Gets a value indicating whether it moves toward its place. False once it arrives, after `stop`, and until the first `goTo`.
- `path`: Gets the path it follows, without corners until the first `goTo` computes one. It isn't to be written to.
- `goTo`: Computes a path to a place and moves along it, in place of the last. The path is found during the call, so for a place that moves, call it a few times a second, not each step, and at different steps for different agents.
  - `place`: The place, in world units, moved to the nearest ground as `NavigationMesh3d.findPath` does.
  - returns: True when a path was found. False before the navigation mesh is built, or when the body isn't near the ground: it then continues as it was.
- `stop`: Stops it, with the body's velocity across the ground set to 0. The velocity is the application's from then on.
