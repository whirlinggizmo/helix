# IEvents

[Back to the library](README.md)

*interface* in [`libs/platform/src/helix/platform/IEvents.hx`](../src/helix/platform/IEvents.hx), `import helix.platform.IEvents;`, extends `IPollable`

Defines the events, polled once a frame: what happens to the window, the first key press, click or tap, and what the devices built over it add.

Each `poll` delivers what happened as `Event` records, in the order the OS reported them. Without a device, that is the window being resized, focused, shown, hidden or closed, its graphics lost, and `Unlocked`. A device's adapter, constructed over the events adapter, adds its own events to the same records: `IKeyboard` keys and text, `IMouse` the mouse, `ITouch` fingers, `IGamepads` gamepads and `ITilt` the tilt. A device that isn't constructed isn't listened to. Events aren't delivered between polls, and the application isn't called. The application walks `events` itself.

```haxe
events.poll();
for (event in events.events)
	switch event {
		case KeyDown(key, _): pressed(key);
		case CloseRequested: window.close();
		case _:
	}
```

```haxe
function poll():Void
var events(get, never):Array<Event>
function wait(timeout:Float):Void
var unlocked(get, never):Bool
function dispose():Void
```

- `poll`: Drains the OS's queue into `events`, with the devices' events among them.
  `events` then contains this frame's events, in order. Last frame's events are cleared.
- `events`: Gets the events the last `poll` delivered. The array is reused by the next poll.
- `wait`: Sleeps in the OS until an event arrives or the timeout passes, without using the CPU.
  - `timeout`: The longest wait, in seconds.

  It doesn't do anything in a page. A native loop calls it while the window isn't visible (after `Hidden`), so the loop doesn't spin. The loop wakes at the timeout to service what must not starve. Events that arrive stay for the next `poll`.
- `unlocked`: Gets a value indicating whether the first press has occurred (`Event.Unlocked`): a key or a mouse button pressed, or a finger lifted. In a browser that press unlocks the page, which may then play sound, request tilt and enter fullscreen. It is detected without a keyboard, mouse or touch adapter, follows the same rule natively, and stays true once set.
- `dispose`: Stops listening to the window and the first press. An application disposes of the devices built over it before it.
