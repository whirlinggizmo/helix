# Touch

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/input/Touch.hx`](../src/helix/services/input/Touch.hx), `import helix.services.input.Touch;`, implements `IPollable`
Types of other libraries it names: [`import helix.platform.IEvents;`](../../platform/api/IEvents.md), [`import helix.platform.ITouch;`](../../platform/api/ITouch.md).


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
