# Actions

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/input/Actions.hx`](../src/helix/services/input/Actions.hx), `import helix.services.input.Actions;`
Types of other libraries it names: [`import helix.math.Vector2;`](../../math/api/Vector2.md).


Provides actions, which are names the game reads, such as "jump" or "left", each bound to keys, mouse buttons, gamepads and tilt.

Any of an action's bindings works it. Actions reads the devices it was created over, so it is current once they are polled. It doesn't have a `poll` of its own. A binding to a device it wasn't provided, or a name without bindings, reads as not down, with a value of 0.

```haxe
var keyboard = new Keyboard(events, keyboardAdapter), gamepads = new Gamepads(events, gamepadsAdapter);
var actions = new Actions([keyboard, gamepads]);
actions.bind("jump", Keyboard(Space), Gamepad(0, South));
actions.bind("left", Keyboard(Left), Keyboard(A), Axis(0, LeftX, Negative));
actions.bind("right", Keyboard(Right), Keyboard(D), Axis(0, LeftX, Positive));
actions.bind("up", Keyboard(Up), Keyboard(W), Axis(0, LeftY, Negative));
actions.bind("down", Keyboard(Down), Keyboard(S), Axis(0, LeftY, Positive));
var move = new Vector2();
// each frame:
if (actions.isPressed("jump")) jump();
actions.computeVector("left", "right", "up", "down", move);
x += speed * move.x * time.delta;
y += speed * move.y * time.delta;
```

```haxe
function new(devices:Array<IActionDevice>)
function bind(name:String, ...bindings:Binding):Bool
function unbind(name:String, ...bindings:Binding):Bool
function unbindAll():Void
function getBindings(name:String, ?out:Array<Binding>):Array<Binding>
function isDown(name:String):Bool
function isPressed(name:String):Bool
function isReleased(name:String):Bool
function getValue(name:String):Float
function getAxis(negative:String, positive:String):Float
function computeVector(left:String, right:String, up:String, down:String, ?out:Vector2):Vector2
```

- `new`: Creates actions without bindings, over the devices the game created.
  - `devices`: The devices its bindings are read from: any of `Keyboard`, `Mouse`, `Gamepads` and `Tilt`.
- `bind`: Binds a name to keys, buttons or sticks, in addition to its existing bindings.
  - `name`: The action's name.
  - `bindings`: One or more bindings that work the action.
  - returns: False when the name was already bound to every one of them. Any new ones are bound either way.

  An existing array is passed as `...bindings`.
- `unbind`: Removes bindings from a name.
  - `name`: The action's name.
  - `bindings`: One or more bindings that don't work the action any longer.
  - returns: False when the name wasn't bound to any of them. Any it was bound to are removed either way.

  `unbind(name, ...getBindings(name))` removes every binding of one name.
- `unbindAll`: Removes every binding from every name, as before anything was bound.
- `getBindings`: Returns a name's bindings.
  - `name`: The action's name.
  - `out`: Optional. The array written to. It is emptied first. Created when omitted.
  - returns: A copy of its bindings, in the order they were bound, or an empty array for a name without bindings.
- `isDown`: Returns whether an action is down, which is when any of its bindings is down.
  - `name`: The action's name.
  - returns: True while any of its bindings is down.
- `isPressed`: Returns whether an action began this frame, which is when one of its bindings was pressed while all of them were up before.
  - `name`: The action's name.
  - returns: True for that frame alone, once per press.
- `isReleased`: Returns whether an action ended this frame, which is when the last of its bindings that was down was released.
  - `name`: The action's name.
  - returns: True for that frame alone.
- `getValue`: Returns how far an action is worked.
  - `name`: The action's name.
  - returns: The largest value among its bindings, 0 to 1.

  A key or button that is down is 1. A stick or trigger is its distance past the dead zone.
- `getAxis`: Returns one axis formed from two actions, such as "left" and "right".
  - `negative`: The action toward -1.
  - `positive`: The action toward 1.
  - returns: The positive action's value less the negative's, -1 to 1.

  Two axes read this way produce a diagonal longer than either axis. For movement in two directions, use `computeVector`.
- `computeVector`: Returns a direction formed from four actions, with its length clamped to at most 1.
  - `left`: The action toward -x.
  - `right`: The action toward +x.
  - `up`: The action toward -y.
  - `down`: The action toward +y.
  - `out`: Optional. The vector to populate. A new vector is created when omitted.
  - returns: The direction. Its x is `getAxis(left, right)` and its y is `getAxis(up, down)`, scaled down when longer than 1.

  A diagonal isn't faster than a straight line, and a stick pushed partway stays partway.
