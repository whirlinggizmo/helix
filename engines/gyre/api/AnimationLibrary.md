# AnimationLibrary

[Back to the library](README.md)

*class* in [`engines/gyre/src/helix/gyre/AnimationLibrary.hx`](../src/helix/gyre/AnimationLibrary.hx), `import helix.gyre.AnimationLibrary;`
Types of other libraries it names: [`import helix.geometry.Animation3d;`](../../../libs/geometry/api/Animation3d.md).


Represents the animations a model may play (`Model3d.animations`): those of its data, then those added. Its animator plays them by name (`Model3d.animator`).

```haxe
var animationNames(get, never):Array<String>
function findAnimation(name:String):Null<Animation3d>
function addAnimations(animationHandle:ResourceHandle<AnimationData>):Void
```

- `animationNames`: Gets the names of the animations, as the data has them: those of the model's data, then those added. The array is the library's own. It is changed only by the model's `modelHandle` and by `addAnimations`.
- `findAnimation`: Returns the animation of a name. When the library doesn't contain that name, it returns the one whose name ends in `|` and that name (Blender's `CharacterArmature|Run` is found as `Run`), as long as only one animation's name ends that way. An animator locates an animation the same way (`AnimationLayer3d.play`).
  - `name`: The name.
  - returns: The animation, or null when there isn't one or the model's data isn't ready.
- `addAnimations`: Adds an asset's animations to those the model may play. An animation added earlier under the same name is replaced. They are added once the resource is ready, and added again when it is replaced.
  - `animationHandle`: The animations' handle, from `Resources.loadAnimationData`. Their bones' names are matched to the model's.
