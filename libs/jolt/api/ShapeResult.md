# ShapeResult

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/ShapeResult.hx`](../src/helix/jolt/ShapeResult.hx), `import helix.jolt.ShapeResult;`

Represents the outcome of `ShapeSettings.Create`: the shape, or why it couldn't be built.

```haxe
function IsValid():Bool
function HasError():Bool
function GetError():String
function Get():Null<Shape>
```

- `IsValid`: Returns whether the shape was built.
  - returns: True when `Get` returns the shape.
- `HasError`: Returns whether the shape couldn't be built.
  - returns: True when `GetError` states why.
- `GetError`: Returns why the shape couldn't be built.
  - returns: The reason, or an empty string when the shape was built.
- `Get`: Returns the shape.
  - returns: The shape, or null when it couldn't be built.
