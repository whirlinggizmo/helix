# AnimationData

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/AnimationData.hx`](../src/helix/gyre/AnimationData.hx), `import helix.gyre.AnimationData;`
Types of other libraries it names: [`import helix.geometry.Animation3d;`](../../../libs/geometry/api/Animation3d.md).


Represents the animations of a glTF asset, requested from `Resources.loadAnimationData`. A model plays them by name once they are added to it (`AnimationLibrary.addAnimations`).

```haxe
var animations(default, null):Array<Animation3d>
function findAnimation(name:String):Null<Animation3d>
```

- `animations`: Gets the animations, in the asset's order. The array is the resource's own.
- `findAnimation`: Returns the animation of a name. When the animations don't contain that name, it returns the one whose name ends in `|` and that name (Blender's `CharacterArmature|Run` is found as `Run`), as long as only one animation's name ends that way. A model locates an animation the same way (`AnimationLayer3d.play`).
  - `name`: The name.
  - returns: The animation, or null when there isn't one.
