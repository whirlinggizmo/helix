# B2LogCallbackFcn

[Back to the library](README.md)

*typedef* in [`libs/box2d/src/helix/box2d/B2LogCallbackFcn.hx`](../src/helix/box2d/B2LogCallbackFcn.hx), `import helix.box2d.B2LogCallbackFcn;`

A callback that receives Box2D's log messages. Box2D calls it when it logs a warning, such as when it rejects invalid input.

- `message`: The text of the message.

An alias of `(message:String) -> Void`.
