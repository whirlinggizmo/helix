# Gestures

[Back to the library](README.md)

*class* in [`libs/services/src/helix/services/input/Gestures.hx`](../src/helix/services/input/Gestures.hx), `import helix.services.input.Gestures;`, implements `IPollable`
Types of other libraries it names: [`import helix.platform.IEvents;`](../../platform/api/IEvents.md), [`import helix.platform.ISystem;`](../../platform/api/ISystem.md), [`import helix.platform.IWindow;`](../../platform/api/IWindow.md).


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
