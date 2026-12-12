# Gesture

[Back to the library](README.md)

*abstract* in [`libs/services/src/helix/services/input/Gesture.hx`](../src/helix/services/input/Gesture.hx), `import helix.services.input.Gesture;`

Specifies a gesture `Gestures` detects, as a flag: flags are or'd together to specify which gestures are detected (`Gestures.enabled`).

- `Gesture.None`: The absence of a gesture.
- `Gesture.Tap`: A finger, or a mouse button, was pressed. It lasts a frame, then is a hold.
- `Gesture.DoubleTap`: A second tap soon after the first and near it. It lasts a frame, then is a hold.
- `Gesture.Hold`: A finger or button that remains down.
- `Gesture.Drag`: A finger or button held for a moment and then moved.
- `Gesture.SwipeRight`: A quick move to the right as the finger lifted. It lasts a frame.
- `Gesture.SwipeLeft`: A quick move to the left as the finger lifted. It lasts a frame.
- `Gesture.SwipeUp`: A quick move up as the finger lifted. It lasts a frame.
- `Gesture.SwipeDown`: A quick move down as the finger lifted. It lasts a frame.
- `Gesture.PinchIn`: Two fingers moving together.
- `Gesture.PinchOut`: Two fingers moving apart.
- `Gesture.All`: Every gesture.
