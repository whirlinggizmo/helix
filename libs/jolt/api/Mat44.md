# Mat44

[Back to the library](README.md)

*abstract* in [`libs/jolt/src/helix/jolt/Mat44.hx`](../src/helix/jolt/Mat44.hx), `import helix.jolt.Mat44;`

Represents Jolt's `Mat44`: a transform. Wraps helix-math's `Matrix4`, whose fields and methods it also has, and is passed as a `Matrix4` without a copy, as helix-raylib's `Matrix` and its `DrawMeshInstanced` accept it.

_Note that a `Mat44` is assigned by reference. An operation accepts an optional `out` that receives the result, and creates a new `Mat44` when `out` is omitted._

```haxe
static function sRotationTranslation(inR:Quat, inT:Vec3, ?out:Mat44):Mat44
static function sTranslation(inV:Vec3, ?out:Mat44):Mat44
function GetTranslation(?out:Vec3):Vec3
function GetQuaternion(?out:Quat):Quat
```

- `sRotationTranslation`: Returns the transform that rotates, then moves.
  - `inR`: The rotation.
  - `inT`: The translation.
  - `out`: Optional. The transform to populate; a new one when omitted.
  - returns: The transform.
- `sTranslation`: Returns the transform that moves.
  - `inV`: The translation.
  - `out`: Optional. The transform to populate; a new one when omitted.
  - returns: The transform.
- `GetTranslation`: Returns the transform's translation.
  - `out`: Optional. The vector to populate; a new one when omitted.
  - returns: The translation.
- `GetQuaternion`: Returns the transform's rotation.
  - `out`: Optional. The quaternion to populate; a new one when omitted.
  - returns: The rotation.
