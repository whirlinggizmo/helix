# ShaderFeatures

[Back to the library](README.md)

*abstract* in [`libs/services/src/helix/services/shaders/ShaderFeatures.hx`](../src/helix/services/shaders/ShaderFeatures.hx), `import helix.services.shaders.ShaderFeatures;`

Represents a set of a `ShaderVariants`' features, the defines its variants differ by, as bits: `ShaderVariants.getShader` accepts it.

A feature is a name alone, defined as 1 when on and not defined when off; a define with a value is a shared define (`ShaderOptions.defines`), the same in every variant. A set's features originate from its variants (`ShaderVariants.getFeature`), or as static constants of a class `ShaderValueClasses.buildVariants` generated (`LitValues.SKINNED | LitValues.INSTANCED`), so the compiler checks the names.

```haxe
static inline var NONE:ShaderFeatures
function with(other:ShaderFeatures):ShaderFeatures
function without(other:ShaderFeatures):ShaderFeatures
function toggled(other:ShaderFeatures):ShaderFeatures
function switched(other:ShaderFeatures, on:Bool):ShaderFeatures
function hasFeatures(other:ShaderFeatures):Bool
```

- `NONE`: An empty set: the variant compiled without any feature on.
- `with`: Returns the set with another set's features added.
  - `other`: The other set.
  - returns: The union.
- `without`: Returns the set with another set's features removed.
  - `other`: The features to remove.
  - returns: The set without them.
- `toggled`: Returns the set with another set's features inverted: each enabled one disabled, each disabled one enabled.
  - `other`: The features to invert.
  - returns: The set with them inverted.
- `switched`: Returns the set with another set's features on or off, as a flag specifies.
  - `other`: The features.
  - `on`: Whether they are on.
  - returns: The set with them on or off.

  ```haxe
  features = features.switched(USE_MAP, map != 0).switched(USE_FOG, fog);
  ```
- `hasFeatures`: Returns whether the set contains every feature of another.
  - `other`: The other set.
  - returns: True when each of its features is in this one.
