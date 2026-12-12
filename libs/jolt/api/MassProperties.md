# MassProperties

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/MassProperties.hx`](../src/helix/jolt/MassProperties.hx), `import helix.jolt.MassProperties;`

Represents a body's mass and inertia, set in `BodyCreationSettings.mMassPropertiesOverride`.

```haxe
function new()
var mMass:Float
var mInertia:Mat44
function SetMassAndInertiaOfSolidBox(inBoxSize:Vec3, inDensity:Float):Void
function ScaleToMass(inMass:Float):Void
```

- `new`: Creates mass properties of zero mass.
- `mMass`: Gets or sets the mass, in kilograms.
- `mInertia`: Gets or sets the inertia tensor, about the center of mass.
- `SetMassAndInertiaOfSolidBox`: Sets the mass and inertia of a solid box.
  - `inBoxSize`: The box's full size.
  - `inDensity`: The density, in kilograms a cubic meter.
- `ScaleToMass`: Scales the mass to a value, and the inertia with it.
  - `inMass`: The mass, in kilograms.
