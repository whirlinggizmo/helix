# helix.services.input

[Back to the library](README.md)

## Actions

*class* in [`libs/services/src/helix/services/input/Actions.hx`](../src/helix/services/input/Actions.hx), `import helix.services.input.Actions;`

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
function getBindings(name:String):Array<Binding>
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

## AxisDirection

*enum* in [`libs/services/src/helix/services/input/AxisDirection.hx`](../src/helix/services/input/AxisDirection.hx), `import helix.services.input.AxisDirection;`

Specifies which side of a stick's axis a binding reads (`Binding.Axis`). A trigger reads as `Positive`.

- `Negative`: Left on an X axis, up on a Y axis.
- `Positive`: Right on an X axis, down on a Y axis, or a trigger pulled.

## Binding

*enum* in [`libs/services/src/helix/services/input/Binding.hx`](../src/helix/services/input/Binding.hx), `import helix.services.input.Binding;`

Specifies what an action is bound to (`Actions.bind`).

- `Keyboard(key:Key)`: A key.
- `Mouse(button:MouseButton)`: A mouse button.
- `Gamepad(slot:Int, button:GamepadButton)`: A gamepad's button, by the gamepad's slot, 0 to 3.
- `Axis(slot:Int, axis:GamepadAxis, direction:AxisDirection)`: One side of a gamepad's stick axis or trigger, by the gamepad's slot, 0 to 3.
  The binding is down while the axis is past the dead zone on that side, and its value is how far past.
- `Tilt(axis:TiltAxis, direction:AxisDirection)`: One side of the device's tilt (`Tilt.getAxis`): down while it's tilted that way, its value how far.

## Gamepads

*class* in [`libs/services/src/helix/services/input/Gamepads.hx`](../src/helix/services/input/Gamepads.hx), `import helix.services.input.Gamepads;`, implements `IActionDevice`, `IPollable`

Provides the gamepads as state, in slots 0 to 3: which buttons are down, or were pressed or released this frame, and where each stick and trigger is, past a dead zone.

The application constructs one over its `IEvents` and its `IGamepads`, and calls `poll` once a frame, as `Keyboard` is. A gamepad's axes are read once a poll, so they remain unchanged for the frame. A button's state is read each poll too: a button a `VirtualGamepad` presses is pressed and released as a physical one is. A gamepad that disconnects releases its buttons.

```haxe
var gamepads = new Gamepads(events, gamepadsAdapter);
// each frame:
gamepads.poll();
if (gamepads.isButtonPressed(0, South)) jump();
var x = gamepads.getAxis(0, LeftX);
```

```haxe
function new(events:IEvents, gamepads:IGamepads)
function poll():Void
function isConnected(slot:Int):Bool
function getName(slot:Int):String
function isButtonDown(slot:Int, button:GamepadButton):Bool
function isButtonPressed(slot:Int, button:GamepadButton):Bool
function isButtonReleased(slot:Int, button:GamepadButton):Bool
function getAxis(slot:Int, axis:GamepadAxis):Float
var deadZone(default, set):Float
```

- `new`: Creates the gamepads over the platform's events and gamepads, with every button up.
  - `events`: The platform's events, whose last `poll` this one reads.
  - `gamepads`: The platform's gamepads, whose buttons those events report and whose sticks and triggers are read.
- `poll`: Reads the events the last `IEvents.poll` delivered, and every gamepad's axes and buttons. Call it once a frame.
- `isConnected`: Returns whether a gamepad is in a slot.
  - `slot`: The slot, 0 to 3.
  - returns: True when one is connected there.
- `getName`: Returns a gamepad's name, as its maker names it.
  - `slot`: The slot, 0 to 3.
  - returns: The name, or "" for an empty slot.
- `isButtonDown`: Returns whether a button is down.
  - `slot`: The gamepad's slot, 0 to 3.
  - `button`: The button.
  - returns: True from the frame it was pressed until the frame it was released. False for an empty slot.
- `isButtonPressed`: Returns whether a button was pressed this frame.
  - `slot`: The gamepad's slot, 0 to 3.
  - `button`: The button.
  - returns: True for that frame alone.
- `isButtonReleased`: Returns whether a button was released this frame.
  - `slot`: The gamepad's slot, 0 to 3.
  - `button`: The button.
  - returns: True for that frame alone.
- `getAxis`: Returns where a stick's axis or a trigger is, past the dead zone.
  - `slot`: The gamepad's slot, 0 to 3.
  - `axis`: The stick's axis or the trigger.
  - returns: A stick's axis -1 to 1, right and down positive; a trigger 0 to 1. 0 inside `deadZone`, and beyond it scaled so it still reaches 1. 0 for an empty slot or one past 3.

  A stick's dead zone is a circle, so a diagonal push isn't cut off where one axis alone would be.
- `deadZone`: Gets or sets how far a stick or trigger moves before it counts, 0 to 1. Clamped to that range. Defaults to 0.2.
  The default is large enough that a worn stick resting off center stays inside it. A dead zone past 0.95 acts as 0.95, so the stick retains some travel.

## Gesture

*abstract* in [`libs/services/src/helix/services/input/Gesture.hx`](../src/helix/services/input/Gesture.hx), `import helix.services.input.Gesture;`

Specifies a gesture `Gestures` detects, as a flag: flags are or'd together to specify which gestures are detected (`Gestures.enabled`).

- `Gesture.None`: The absence of a gesture.
- `Gesture.Tap`: A finger, or a mouse button, was pressed. It lasts a frame, then is a hold.
- `Gesture.DoubleTap`: A second tap soon after the first and near it. It lasts a frame, then is a hold.
- `Gesture.Hold`: A finger or button that remains down.
- `Gesture.Drag`: A finger or button pressed for a moment and then moved.
- `Gesture.SwipeRight`: A quick move to the right as the finger lifted. It lasts a frame.
- `Gesture.SwipeLeft`: A quick move to the left as the finger lifted. It lasts a frame.
- `Gesture.SwipeUp`: A quick move up as the finger lifted. It lasts a frame.
- `Gesture.SwipeDown`: A quick move down as the finger lifted. It lasts a frame.
- `Gesture.PinchIn`: Two fingers moving together.
- `Gesture.PinchOut`: Two fingers moving apart.
- `Gesture.All`: Every gesture.

## Gestures

*class* in [`libs/services/src/helix/services/input/Gestures.hx`](../src/helix/services/input/Gestures.hx), `import helix.services.input.Gestures;`, implements `IPollable`

Provides gestures from the mouse and the fingers on the screen: a tap, a double tap, a hold, a drag, a swipe each way and a pinch in or out, as raylib's gestures (rgestures.h) detect them, from the frame's events in the order they arrived. Every mouse button counts as one finger. Positions and distances are fractions of the window, 0 to 1 across it.

The application constructs one over its `IEvents`, `IWindow` and `ISystem`, and calls `poll` once a frame. The mouse's and touch's events arrive only while their adapters exist, so the application constructs those too.

```haxe
var gestures = new Gestures(events, window, system);
// each frame:
gestures.poll();
if (gestures.isDetected(Tap)) select();
```

```haxe
function new(events:IEvents, window:IWindow, system:ISystem)
var enabled:Gesture
var current(get, never):Gesture
function isDetected(gesture:Gesture):Bool
var holdDuration(get, never):Float
var dragX(default, null):Float
var dragY(default, null):Float
var dragAngle(default, null):Float
var pinchX(default, null):Float
var pinchY(default, null):Float
var pinchAngle(default, null):Float
function poll():Void
```

- `new`: Creates the gestures, before any is detected.
  - `events`: The platform's events, whose last `poll` this one reads.
  - `window`: The window, whose framebuffer's size positions are fractions of.
  - `system`: The system, whose clock times hold gestures, double taps and swipes.
- `enabled`: Gets or sets the gestures detected, as flags or'd together. Defaults to `All`.
- `current`: Gets the gesture detected now, or `None`: one that isn't enabled isn't.
- `isDetected`: Returns whether a gesture is the one detected now.
  - `gesture`: The gesture.
  - returns: True while it is, and it is enabled.
- `holdDuration`: Gets how long the hold has lasted, in seconds: 0 when the gesture isn't a hold.
- `dragX`: Gets the drag across, from where the finger landed to where it is, in fractions of the window's width.
- `dragY`: Gets the drag down, in fractions of the window's height.
- `dragAngle`: Gets the last swipe's angle, in degrees counterclockwise from right.
- `pinchX`: Gets the pinch across, from the first finger to the second, in fractions of the window's width.
- `pinchY`: Gets the pinch down, in fractions of the window's height.
- `pinchAngle`: Gets the pinch's angle, in degrees counterclockwise from right.
- `poll`: Steps the gestures to the new frame, then reads the events the last `IEvents.poll` delivered. Call it once a frame.

## IActionDevice

*interface* in [`libs/services/src/helix/services/input/IActionDevice.hx`](../src/helix/services/input/IActionDevice.hx), `import helix.services.input.IActionDevice;`

Defines a device `Actions` reads its bindings from: `Keyboard`, `Mouse`, `Gamepads` and `Tilt` each read their own kind of binding.

A game passes its devices to `Actions` and never calls these itself.

## Keyboard

*class* in [`libs/services/src/helix/services/input/Keyboard.hx`](../src/helix/services/input/Keyboard.hx), `import helix.services.input.Keyboard;`, implements `IActionDevice`, `IPollable`

Provides the keyboard as state: what is down, what was pressed or released this frame, which keys the OS repeated, and the text typed.

The application constructs one over its `IEvents` and its `IKeyboard`, and calls `poll` once a frame. The state then remains unchanged until the next poll. `poll` reads the events the last `IEvents.poll` delivered, so the two may be polled in either order. When the keyboard is polled first, it is a frame behind. "Pressed" is true for the frame a key is pressed, once per press however long it remains down.

```haxe
var keyboard = new Keyboard(events, keyboardAdapter);
// each frame:
keyboard.poll();
if (keyboard.isKeyPressed(Space)) jump();
```

```haxe
function new(events:IEvents, keyboard:IKeyboard)
final pressedKeys:Array<Key>
var text(default, null):String
var textInput(get, set):Bool
function poll():Void
function isKeyDown(key:Key):Bool
function isKeyPressed(key:Key):Bool
function isKeyReleased(key:Key):Bool
function isKeyRepeated(key:Key):Bool
```

- `new`: Creates the keyboard over the platform's events and keyboard, with every key up.
  - `events`: The platform's events, whose last `poll` this one reads.
  - `keyboard`: The platform's keyboard, whose keys those events report.
- `pressedKeys`: Gets the keys that were pressed this frame, in the order they were pressed; a key the OS repeats isn't among them again. The array is reused by the next poll.
- `text`: Gets the text typed this frame, in the order it was, while `textInput` is on; "" otherwise.
- `textInput`: Gets or sets whether typed text arrives in `text`. A phone displays its keyboard while it is on. Defaults to false.
- `poll`: Reads the events the last `IEvents.poll` delivered. Call it once a frame. When the window loses focus, every key that is down is released.
- `isKeyDown`: Returns whether a key is down.
  - `key`: The key.
  - returns: True from the frame it was pressed until the frame it was released.
- `isKeyPressed`: Returns whether a key was pressed this frame.
  - `key`: The key.
  - returns: True for that frame alone. A key the OS repeats while it is down isn't pressed again.
- `isKeyReleased`: Returns whether a key was released this frame.
  - `key`: The key.
  - returns: True for that frame alone.
- `isKeyRepeated`: Returns whether the OS repeated a key that is down this frame, as it does after a moment, at its own rate.
  - `key`: The key.
  - returns: True for the frames it repeated.

## Mouse

*class* in [`libs/services/src/helix/services/input/Mouse.hx`](../src/helix/services/input/Mouse.hx), `import helix.services.input.Mouse;`, implements `IActionDevice`, `IPollable`

Provides the mouse as state: where it is, its wheel, and which buttons are down, or were pressed or released this frame.

The application constructs one over its `IEvents` and its `IMouse`, and calls `poll` once a frame, as `Keyboard` is. "Pressed" is true for the frame a button is pressed.

```haxe
var mouse = new Mouse(events, mouseAdapter);
// each frame:
mouse.poll();
if (mouse.isButtonPressed(Left)) fire(mouse.x, mouse.y);
```

```haxe
function new(events:IEvents, mouse:IMouse)
var x(default, null):Float
var y(default, null):Float
var wheelX(default, null):Float
var wheelY(default, null):Float
function poll():Void
function isButtonDown(button:MouseButton):Bool
function isButtonPressed(button:MouseButton):Bool
function isButtonReleased(button:MouseButton):Bool
```

- `new`: Creates the mouse over the platform's events and mouse, with every button up.
  - `events`: The platform's events, whose last `poll` this one reads.
  - `mouse`: The platform's mouse, whose buttons and moves those events report.
- `x`: Gets the mouse's distance from the window's left edge, in framebuffer pixels, where it last was over the window.
- `y`: Gets the mouse's distance from the window's top edge, in framebuffer pixels, where it last was over the window.
- `wheelX`: Gets how far the wheel turned this frame, in notches, right positive.
- `wheelY`: Gets how far the wheel turned this frame, in notches, away from the player positive.
- `poll`: Reads the events the last `IEvents.poll` delivered. Call it once a frame. When the window loses focus, every button that is down is released.
- `isButtonDown`: Returns whether a button is down.
  - `button`: The button.
  - returns: True from the frame it was pressed until the frame it was released.
- `isButtonPressed`: Returns whether a button was pressed this frame.
  - `button`: The button.
  - returns: True for that frame alone.
- `isButtonReleased`: Returns whether a button was released this frame.
  - `button`: The button.
  - returns: True for that frame alone.

## Tilt

*class* in [`libs/services/src/helix/services/input/Tilt.hx`](../src/helix/services/input/Tilt.hx), `import helix.services.input.Tilt;`, implements `IActionDevice`, `IPollable`

Provides the device's tilt, from level and turned with the screen, for a game steered by tilting a phone or a tablet.

The application constructs one over its `IEvents` and its `ITilt`, calls `requestAccess`, and calls `poll` once a frame, as `Keyboard` is. A page may require permission, requested at the next tap, so a game requests access before the tap that starts play. Level is measured once the device remains steady, and the tilt reads 0 until then (`calibrating`). Natively it is unavailable.

```haxe
var tilt = new Tilt(events, tiltAdapter);
tilt.requestAccess(() -> trace("tilt on"), why -> trace(why));
// each frame:
tilt.poll();
x += speed * tilt.getAxis(X) * time.delta;
```

```haxe
function new(events:IEvents, tilt:ITilt)
function requestAccess(?done:() -> Void, ?failed:String -> Void):Bool
function releaseAccess():Void
var status(default, null):TiltStatus
var calibrating(default, null):Bool
var ready(get, never):Bool
function calibrate():Void
function getAxis(axis:TiltAxis):Float
var range(default, set):Float
function poll():Void
```

- `new`: Creates the tilt over the platform's events and tilt, off until `requestAccess`.
  - `events`: The platform's events, whose last `poll` this one reads.
  - `tilt`: The platform's tilt, whose readings those events report.
- `requestAccess`: Requests the device's motion sensor, as `ITilt.requestAccess` does.
  - `done`: Optional. Called once readings arrive.
  - `failed`: Optional. Receives why readings won't arrive: permission was refused, the page isn't secure, or the browser doesn't read an orientation.
  - returns: False, without calling either, where the tilt can't be read at all, as natively.

  A page may require permission, which is requested at the next tap. `status` follows each change: WaitingForTap while a tap is awaited, Starting until the first reading, then On. A game displays "tap to allow tilt" while the tilt waits for a tap.
- `releaseAccess`: Stops the readings, and reads 0 from then. A permission granted stays granted, so a later `requestAccess` usually starts without requesting it again.
- `status`: Gets the tilt's status: Off, WaitingForTap, Starting, On, Refused, Unavailable or NeedsHttps. Defaults to Off.
- `calibrating`: Gets a value indicating whether level is being measured.
  Level is measured once the device remains within 3 degrees for half a second: when the tilt starts, after the screen turns, and after `calibrate`. The tilt reads 0 meanwhile.
- `ready`: Gets a value indicating whether the tilt steers: `status` is On and level is measured (`calibrating` is false).
- `calibrate`: Measures level again from how the device is positioned next, as a game's "Level" button does.
- `getAxis`: Returns how far the device is tilted from level along an axis, turned with the screen.
  - `axis`: The axis: X across the screen, right positive; Y up and down it, down positive.
  - returns: -1 to 1, where `range` degrees reads 1; 0 while level is being measured, or when the tilt isn't on.
- `range`: Gets or sets how many degrees of tilt read 1. Clamped to at least 1. Defaults to 30.
- `poll`: Reads the events the last `IEvents.poll` delivered: the tilt's status and its readings. Call it once a frame.

## TiltAxis

*enum* in [`libs/services/src/helix/services/input/TiltAxis.hx`](../src/helix/services/input/TiltAxis.hx), `import helix.services.input.TiltAxis;`

Specifies an axis of the device's tilt, turned with the screen (`Tilt.getAxis`).

- `X`: Across the screen, right positive.
- `Y`: Up and down the screen, down positive.

## Touch

*class* in [`libs/services/src/helix/services/input/Touch.hx`](../src/helix/services/input/Touch.hx), `import helix.services.input.Touch;`, implements `IPollable`

Provides the fingers on the screen as state: which are down, where each is, and which landed or lifted this frame.

The application constructs one over its `IEvents` and its `ITouch`, and calls `poll` once a frame, as `Keyboard` is. A finger is identified by its id from the frame it lands until the frame it lifts. Positions are in framebuffer pixels. When the window loses focus, every finger counts as lifted. With touch emulation (`emulated`), the left mouse button works as one more finger.

```haxe
var touch = new Touch(events, touchAdapter);
// each frame:
touch.poll();
for (id in touch.pressed) tapAt(touch.getX(id), touch.getY(id));
```

```haxe
function new(events:IEvents, touch:ITouch)
static inline var EMULATED_FINGER:Int
var available(get, never):Bool
var emulated(get, set):Bool
var fingers(get, never):Array<Int>
var pressed(get, never):Array<Int>
var released(get, never):Array<Int>
function poll():Void
function isFingerDown(id:Int):Bool
function isFingerPressed(id:Int):Bool
function isFingerReleased(id:Int):Bool
function getX(id:Int):Float
function getY(id:Int):Float
```

- `new`: Creates the touch over the platform's events and touch, without a finger down.
  - `events`: The platform's events, whose last `poll` this one reads.
  - `touch`: The platform's touch, whose fingers those events report.
- `EMULATED_FINGER`: The id of the finger the left mouse button works as, with touch emulation (`emulated`).
- `available`: Gets a value indicating whether the device has touch.
- `emulated`: Gets or sets a value indicating whether the left mouse button works as one finger, `EMULATED_FINGER`. Defaults to false.
  A press of the left mouse button lands the finger at the pointer, the mouse moving moves the finger, and releasing the left mouse button lifts the finger. On a device with touch, a touch and the left mouse button both work as fingers. Disabled while the finger is down, the finger lifts at the next poll. `available` is unchanged.
- `fingers`: Gets the fingers down, by id, in the order they landed. The array is reused by the next poll.
- `pressed`: Gets the fingers that landed this frame, by id. The array is reused by the next poll.
- `released`: Gets the fingers that lifted this frame, by id. The array is reused by the next poll.
- `poll`: Reads the events the last `IEvents.poll` delivered. Call it once a frame.
- `isFingerDown`: Returns whether a finger is down.
  - `id`: The finger.
  - returns: True from the frame it landed until the frame it lifted.
- `isFingerPressed`: Returns whether a finger landed this frame.
  - `id`: The finger.
  - returns: True for that frame alone.
- `isFingerReleased`: Returns whether a finger lifted this frame.
  - `id`: The finger.
  - returns: True for that frame alone.
- `getX`: Returns a finger's distance from the window's left edge.
  - `id`: The finger.
  - returns: Where it is in framebuffer pixels, or where it lifted this frame; 0 for one that isn't down or lifting.
- `getY`: Returns a finger's distance from the window's top edge.
  - `id`: The finger.
  - returns: Where it is in framebuffer pixels, or where it lifted this frame; 0 for one that isn't down or lifting.

## VirtualButton

*class* in [`libs/services/src/helix/services/input/VirtualButton.hx`](../src/helix/services/input/VirtualButton.hx), `import helix.services.input.VirtualButton;`

Represents one on-screen button of a `VirtualGamepad`, read as a gamepad button.

The buttons capture a finger landing on one of them, even within a stick's touch zone, until the finger lifts. A button is down while a finger the buttons captured is within its circle, including a finger that slid there from another button. Positions and sizes are framebuffer pixels.

```haxe
var enabled:Bool
var button:GamepadButton
var position:Null<Vector2>
var radius:Float
var down(default, null):Bool
var centerX(default, null):Float
var centerY(default, null):Float
var placed(default, null):Bool
```

- `enabled`: Gets or sets whether it's enabled. Disabled, the button is up and ignores fingers.
- `button`: Gets or sets the gamepad button it's read as.
- `position`: Gets or sets its center. The center follows changes to this vector's fields. Null for its place in a diamond of the four face buttons (`South`, `East`, `West` and `North`) at the window's bottom-right corner, following the window's size: the diamond's center three and a half radii in from the corner, each face button 1.6 radii from that center. Another button without a position is up and ignores fingers.
- `radius`: Gets or sets its radius, the reach of a finger landing on it, in framebuffer pixels.
- `down`: Gets a value indicating whether a finger the buttons captured is within its circle.
- `centerX`: Gets its center's distance from the window's left edge, this frame: its position, or its place in the diamond.
- `centerY`: Gets its center's distance from the window's top edge, this frame.
- `placed`: Gets a value indicating whether it has a center this frame: a position, or a place in the diamond.

## VirtualButtonOptions

*class* in [`libs/services/src/helix/services/input/VirtualButtonOptions.hx`](../src/helix/services/input/VirtualButtonOptions.hx), `import helix.services.input.VirtualButtonOptions;`

Represents how one button of a `VirtualGamepad` starts. Positions and sizes are framebuffer pixels.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{button:GamepadButton, ?position:Vector2, ?enabled:Bool, ?radius:Float}
```

```haxe
final button:GamepadButton
final position:Null<Vector2>
final enabled:Null<Bool>
final radius:Null<Float>
```

- `button`: Gets the gamepad button it's read as.
- `position`: Gets its center. Defaults to its place in the diamond of the face buttons (`VirtualButton.position`).
- `enabled`: Gets a value indicating whether it's enabled. Defaults to true.
- `radius`: Gets its radius. Defaults to 40 times the window's pixel ratio.

## VirtualGamepad

*class* in [`libs/services/src/helix/services/input/VirtualGamepad.hx`](../src/helix/services/input/VirtualGamepad.hx), `import helix.services.input.VirtualGamepad;`, implements `IGamepads`, `IPollable`

Provides an on-screen gamepad worked by the fingers, read as a gamepad in a slot.

The application constructs one over its `Touch`, `IWindow` and `IGamepads`, and passes the virtual gamepad to `Gamepads` in place of the `IGamepads`. The application calls `poll` once a frame, after `Touch.poll` and before `Gamepads.poll`. The virtual gamepad's sticks read through `Gamepads.getAxis` and its buttons through `Gamepads.isButtonDown`, `isButtonPressed` and `isButtonReleased`, and both through `Actions`, as any gamepad's do.

The first touch in the window plugs the virtual gamepad in, as does a press of the left mouse button with touch emulation (`Touch.emulated`). A virtual gamepad with a tilt stick is plugged in while the tilt stick reads the tilt. A physical gamepad plugged into the virtual gamepad's slot replaces the virtual gamepad. Physical gamepads occupy the slots from 0, whatever slot the virtual gamepad is in. The next touch after the physical gamepad is unplugged plugs the virtual gamepad in again. `GamepadConnected` and `GamepadDisconnected` originate from physical gamepads alone.

Positions and sizes are framebuffer pixels, as `Touch` reports them. `Touch` lists every finger, a finger pressing a stick or a button included. Drawing is the engine's: each button and each `Fixed` stick while `visible` is true, each other stick while `held`, and each stick's hint while `hintVisible` is true. A tilt stick (`VirtualStick.tilt`) isn't drawn, and doesn't have a hint.

```haxe
var virtualGamepad = new VirtualGamepad(touch, window, gamepadsAdapter, 0);
var gamepads = new Gamepads(events, virtualGamepad);
// each frame:
events.poll();
touch.poll();
virtualGamepad.poll();
gamepads.poll();
var moveX = gamepads.getAxis(0, LeftX);
```

```haxe
function new(touch:Touch, window:IWindow, gamepads:IGamepads, slot:Int, ?options:VirtualGamepadOptions)
function configure(?options:VirtualGamepadOptions):Void
function capturesFinger(id:Int):Bool
var enabled(default, set):Bool
var pluggedIn(get, never):Bool
var physicalConnected(get, never):Bool
var visible(get, never):Bool
var hintVisible(get, never):Bool
var left(default, null):VirtualStick
var right(default, null):VirtualStick
var tilt:Null<Tilt>
var buttons(default, null):Array<VirtualButton>
var blockedBounds:Array<Aabb2D>
function poll():Void
function isConnected(slot:Int):Bool
function getName(slot:Int):String
function isButtonDown(slot:Int, button:GamepadButton):Bool
function getAxis(slot:Int, axis:GamepadAxis):Float
function setVibration(slot:Int, low:Float, high:Float, seconds:Float):Bool
function addMappings(mappings:String):Int
function dispose():Void
```

- `new`: Creates the virtual gamepad, enabled and not plugged in.
  - `touch`: The fingers, polled before this each frame.
  - `window`: The window, whose pixel ratio sets a stick's default radius.
  - `gamepads`: The gamepads it stands in front of. They stay the application's to dispose.
  - `slot`: The slot it's plugged into, 0 to 3.
  - `options`: Optional. Its sticks and buttons. Two floating sticks, on the window's left and right halves, and without buttons, when omitted.
- `configure`: Applies options, as the constructor does. Each stick and the buttons retain the fingers they captured.
  - `options`: Optional. Its sticks and buttons. Two floating sticks, on the window's left and right halves, and without buttons, when omitted.
- `capturesFinger`: Returns whether a stick or the buttons captured a finger, including a finger that lifted this frame. An engine that converts fingers to a mouse omits these.
  - `id`: The finger, as `Touch` identifies it.
  - returns: True for a captured finger.
- `enabled`: Gets or sets whether it's enabled. Disabled, the virtual gamepad is unplugged, its sticks are released and its buttons are up. Defaults to true.
- `pluggedIn`: Gets a value indicating whether it's plugged in: enabled, touched or with a tilt stick reading the tilt, and its slot free of physical gamepads. While a physical gamepad is in its slot, the virtual gamepad's sticks ignore touches.
- `physicalConnected`: Gets a value indicating whether a physical gamepad is in the virtual gamepad's slot.
- `visible`: Gets a value indicating whether an engine draws the buttons and the `Fixed` sticks: enabled, its slot free of physical gamepads, and on a device with touch (`Touch.available`) or with touch emulation (`Touch.emulated`).
- `hintVisible`: Gets a value indicating whether an engine draws a hint at the base of each stick read by fingers that isn't `held`: enabled, untouched, its slot free of physical gamepads, and on a device with touch (`Touch.available`) or with touch emulation (`Touch.emulated`). The first touch ends every stick's hint.
- `left`: Gets the left stick, read as `LeftX` and `LeftY`.
- `right`: Gets the right stick, read as `RightX` and `RightY`.
- `tilt`: Gets or sets the tilt a tilt stick reads (`VirtualStick.tilt`), polled by the application before the virtual gamepad. While the tilt is null, a tilt stick reads 0.
- `buttons`: Gets the buttons, as the options set them.
- `blockedBounds`: Gets or sets bounds where a landing finger stays free, even within a stick's touch zone, such as a GUI button's bounds. The blocked bounds follow changes to these bounds' fields. A finger pressing a stick retains the stick when the finger moves into a blocked bound.
- `poll`: Reads the fingers `Touch` read this frame, and moves each stick and button. Call it once a frame, after `Touch.poll`.
- `isConnected`: Returns whether a gamepad is in a slot. The virtual gamepad's slot is true while the virtual gamepad is plugged in or a physical gamepad is there. See `physicalConnected` for distinguishing them.
  - `slot`: The slot, 0 to 3.
  - returns: True when one is there.
- `getName`: Returns the name of the gamepad in a slot. The virtual gamepad's name is "Virtual gamepad".
  - `slot`: The slot, 0 to 3.
  - returns: The name, or "" for an empty slot.
- `isButtonDown`: Returns whether a gamepad's button is down. While the virtual gamepad is plugged in, its slot's buttons are the virtual buttons.
  - `slot`: The slot, 0 to 3.
  - `button`: The button.
  - returns: True while it's down.
- `getAxis`: Returns a gamepad's axis. While the virtual gamepad is plugged in, its slot's sticks are the virtual sticks, and its triggers are 0.
  - `slot`: The slot, 0 to 3.
  - `axis`: The axis.
  - returns: -1 to 1 for a stick, right and down positive. 0 to 1 for a trigger.
- `setVibration`: Shakes a physical gamepad. The virtual gamepad stays still.
  - `slot`: The slot, 0 to 3.
  - `low`: The low-frequency motor, 0 to 1.
  - `high`: The high-frequency motor, 0 to 1.
  - `seconds`: How long.
  - returns: False for the virtual gamepad or an empty slot.
- `addMappings`: Adds mappings for the physical gamepads, in SDL's controller database format.
  - `mappings`: The mappings.
  - returns: How many were added.
- `dispose`: Releases its sticks and buttons. The gamepads it stands in front of stay the application's.

## VirtualGamepadOptions

*class* in [`libs/services/src/helix/services/input/VirtualGamepadOptions.hx`](../src/helix/services/input/VirtualGamepadOptions.hx), `import helix.services.input.VirtualGamepadOptions;`

Represents how a `VirtualGamepad` starts. Every field has a default, so options set only what they change. Its placement and dead zone are both sticks' defaults. A field set in a stick's own options replaces it for that stick. Positions and sizes are framebuffer pixels.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?basePlacement:VirtualStickBase, ?deadZone:Float, ?blockedBounds:Array<Aabb2D>, ?left:VirtualStickOptions, ?right:VirtualStickOptions, ?buttons:Array<VirtualButtonOptions>}
```

```haxe
final basePlacement:Null<VirtualStickBase>
final deadZone:Null<Float>
final blockedBounds:Null<Array<Aabb2D>>
final left:Null<VirtualStickOptions>
final right:Null<VirtualStickOptions>
final buttons:Null<Array<VirtualButtonOptions>>
```

- `basePlacement`: Gets where each stick's base is placed. Defaults to `Floating`.
- `deadZone`: Gets how far each stick's knob moves before the stick reads, as a share of the radius. Defaults to 0.12.
- `blockedBounds`: Gets bounds where a landing finger stays free, even within a stick's touch zone.
- `left`: Gets the left stick.
- `right`: Gets the right stick.
- `buttons`: Gets the buttons. Defaults to an empty array.

## VirtualStick

*class* in [`libs/services/src/helix/services/input/VirtualStick.hx`](../src/helix/services/input/VirtualStick.hx), `import helix.services.input.VirtualStick;`

Represents one stick of a `VirtualGamepad`: its settings, and the finger it captured.

A stick captures a finger landing in its touch zone, even while it has captured another, and releases the earlier finger. A finger the other stick captured stays with the other stick. Where the two zones overlap, the stick that is not currently capturing a finger captures the landing finger, or the left stick when both are free. When the finger a stick captured lifts, the stick captures a finger still down in its zone, without moving the knob. Fingers the buttons (`VirtualButton`) captured stay with the buttons.

The stick releases its finger when the window changes size, when the stick is disabled, and when a physical gamepad replaces the virtual gamepad. The next finger landing in its zone is captured again. Positions and sizes are framebuffer pixels.

A stick with `tilt` reads the tilt in place of a finger, and doesn't capture a finger.

```haxe
var enabled(default, set):Bool
var touchZone:Null<Aabb2D>
var tilt(default, set):Bool
var basePlacement:VirtualStickBase
var fixedBasePosition:Null<Vector2>
var radius:Float
var deadZone(default, set):Float
var held(get, never):Bool
var finger(default, null):Int
var x(default, null):Float
var y(default, null):Float
var baseX(default, null):Float
var baseY(default, null):Float
var knobX(default, null):Float
var knobY(default, null):Float
```

- `enabled`: Gets or sets whether it's enabled. Disabled, the stick reads 0, ignores fingers and releases the finger it captured.
- `touchZone`: Gets or sets where the stick captures a landing finger. The zone follows changes to these bounds' fields. Null for its default: the window's left or right half with both sticks enabled and read by fingers, and the whole window with one, following the window's size.
- `tilt`: Gets or sets whether the stick reads the virtual gamepad's tilt (`VirtualGamepad.tilt`) in place of a finger: `Tilt.getAxis(X)` as x and `Tilt.getAxis(Y)` as y, past the stick's dead zone. A tilt stick ignores fingers. Defaults to false.
- `basePlacement`: Gets or sets where the base is placed.
- `fixedBasePosition`: Gets or sets where the base stays with `Fixed` placement. The base follows changes to this vector's fields. Null for the touch zone's center.
- `radius`: Gets or sets how far the knob travels for a full push, in framebuffer pixels.
- `deadZone`: Gets or sets how far the knob moves before the stick reads, as a share of the radius, 0 to 1. A push past the dead zone reads from 0. Clamped to that range. `Gamepads.deadZone` applies after it.
- `held`: Gets a value indicating whether it has captured a finger.
- `finger`: Gets the id of the finger pressing it, as `Touch` identifies the finger. -1 while not `held`.
- `x`: Gets where it's pushed across, -1 (left) to 1 (right), within a circle of radius 1. 0 while a stick read by fingers isn't `held`.
- `y`: Gets where it's pushed up and down, -1 (up) to 1 (down), within a circle of radius 1. 0 while a stick read by fingers isn't `held`.
- `baseX`: Gets the base's distance from the window's left edge. While not `held`, and for a tilt stick, the base is at the stick's home: the fixed base, or centered one and a half radii in from the touch zone's bottom outer corner.
- `baseY`: Gets the base's distance from the window's top edge.
- `knobX`: Gets the knob's distance from the window's left edge. The knob is at the finger's position, constrained within the radius, and for a tilt stick at the base moved by `x` and `y` times the radius. While a stick read by fingers isn't `held`, the knob is at the base.
- `knobY`: Gets the knob's distance from the window's top edge.

## VirtualStickBase

*abstract* in [`libs/services/src/helix/services/input/VirtualStickBase.hx`](../src/helix/services/input/VirtualStickBase.hx), `import helix.services.input.VirtualStickBase;`

Specifies where a virtual stick's base is placed.

- `VirtualStickBase.Floating`: Where the finger lands. It stays there while the finger is down.
- `VirtualStickBase.Following`: Where the finger lands. It's pulled along when the finger moves past the radius.
- `VirtualStickBase.Fixed`: At the stick's fixed base position. A finger landing anywhere in the stick's touch zone pushes the stick from the base toward the finger. While the stick isn't pressed by any finger, an engine draws the stick at the base, the knob at rest (`VirtualGamepad.visible`).

## VirtualStickOptions

*class* in [`libs/services/src/helix/services/input/VirtualStickOptions.hx`](../src/helix/services/input/VirtualStickOptions.hx), `import helix.services.input.VirtualStickOptions;`

Represents how one stick of a `VirtualGamepad` starts. An omitted field uses the gamepad's options, or their default.

Written as an object where one is expected; a field marked `?` may be omitted, for its default:

```haxe
{?enabled:Bool, ?touchZone:Aabb2D, ?tilt:Bool, ?basePlacement:VirtualStickBase, ?fixedBasePosition:Vector2, ?radius:Float, ?deadZone:Float}
```

```haxe
final enabled:Null<Bool>
final touchZone:Null<Aabb2D>
final tilt:Null<Bool>
final basePlacement:Null<VirtualStickBase>
final fixedBasePosition:Null<Vector2>
final radius:Null<Float>
final deadZone:Null<Float>
```

- `enabled`: Gets a value indicating whether the stick is enabled. Defaults to true.
- `touchZone`: Gets where the stick captures a landing finger.
- `tilt`: Gets a value indicating whether the stick reads the tilt in place of a finger (`VirtualStick.tilt`). Defaults to false.
- `basePlacement`: Gets where the base is placed.
- `fixedBasePosition`: Gets where the base stays with `Fixed` placement.
- `radius`: Gets how far the knob travels for a full push. Defaults to 60 times the window's pixel ratio.
- `deadZone`: Gets how far the knob moves before the stick reads, as a share of the radius.
