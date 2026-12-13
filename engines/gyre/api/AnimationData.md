# AnimationData

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/AnimationData.hx`](../src/helix/gyre/AnimationData.hx), `import helix.gyre.AnimationData;`
Types of other libraries it names: [`import helix.geometry.Animation3d;`](../../../libs/geometry/api/Animation3d.md).


Represents the animations of a glTF asset, requested from `Resources.loadAnimationData`. A model plays them by name once they are added to it (`Model3d.addAnimations`).

```haxe
var animations(default, null):Array<Animation3d>
```

- `animations`: Gets the animations, in the asset's order. The array is the resource's own.
