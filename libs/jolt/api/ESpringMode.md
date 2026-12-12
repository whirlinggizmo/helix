# ESpringMode

[Back to the library](README.md)

*abstract* in [`libs/jolt/src/helix/jolt/ESpringMode.hx`](../src/helix/jolt/ESpringMode.hx), `import helix.jolt.ESpringMode;`

Specifies how a spring's strength is set.

- `ESpringMode.ESpringMode_FrequencyAndDamping`: By `SpringSettings.mFrequency` and `mDamping`.
- `ESpringMode.ESpringMode_StiffnessAndDamping`: By `SpringSettings.mStiffness` and `mDamping`.
- `ESpringMode.ESpringMode_MassNormalizedStiffnessAndDamping`: By `SpringSettings.mStiffness` divided by the mass, and `mDamping`.
