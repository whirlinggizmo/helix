# GraphicsUnavailableException

[Back to the library](README.md)

*class* in [`libs/platform/src/helix/platform/GraphicsUnavailableException.hx`](../src/helix/platform/GraphicsUnavailableException.hx), `import helix.platform.GraphicsUnavailableException;`, extends `Exception`

Represents the error a graphics adapter throws when the GPU API it draws through is missing, such as WebGL2 in a browser without it.

A caller can distinguish this error from a failure in the application's own code, and report the platform as unsupported.

```haxe
function new(message:String, ?previous:haxe.Exception, ?native:Any)
```
