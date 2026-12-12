# DefaultObjectLayerFilter

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/DefaultObjectLayerFilter.hx`](../src/helix/jolt/DefaultObjectLayerFilter.hx), `import helix.jolt.DefaultObjectLayerFilter;`, extends `ObjectLayerFilter`

Represents the object layers an object layer collides with: a query testing what a body of that layer would collide with.

```haxe
function new(inObjectLayerPairFilter:ObjectLayerPairFilter, inObjectLayer:Int)
```

- `new`: Creates the filter.
  - `inObjectLayerPairFilter`: The filter from the settings (`JoltInterface.GetObjectLayerPairFilter`).
  - `inObjectLayer`: The object layer.
