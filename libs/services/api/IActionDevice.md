# IActionDevice

[Back to the library](README.md)

*interface* in [`libs/services/src/helix/services/input/IActionDevice.hx`](../src/helix/services/input/IActionDevice.hx), `import helix.services.input.IActionDevice;`

Defines a device `Actions` reads its bindings from: `Keyboard`, `Mouse`, `Gamepads` and `Tilt` each read their own kind of binding.

A game passes its devices to `Actions` and never calls these itself.
