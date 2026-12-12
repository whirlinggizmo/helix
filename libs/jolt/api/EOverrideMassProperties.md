# EOverrideMassProperties

[Back to the library](README.md)

*abstract* in [`libs/jolt/src/helix/jolt/EOverrideMassProperties.hx`](../src/helix/jolt/EOverrideMassProperties.hx), `import helix.jolt.EOverrideMassProperties;`

Specifies how a body's mass and inertia are found.

- `EOverrideMassProperties.EOverrideMassProperties_CalculateMassAndInertia`: Both from the shape and its density.
- `EOverrideMassProperties.EOverrideMassProperties_CalculateInertia`: The mass from `BodyCreationSettings.mMassPropertiesOverride`, the inertia from the shape scaled to it.
- `EOverrideMassProperties.EOverrideMassProperties_MassAndInertiaProvided`: Both from `BodyCreationSettings.mMassPropertiesOverride`.
