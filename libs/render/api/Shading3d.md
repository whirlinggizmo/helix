# Shading3d

[Back to the library](README.md)

*abstract* in [`libs/render/src/helix/render/Shading3d.hx`](../src/helix/render/Shading3d.hx), `import helix.render.Shading3d;`

Specifies how a `Material3d` is shaded by the batch's lights.

- `Shading3d.Unlit`: Not lit: its colors as they are, three.js's MeshBasicMaterial and raylib's default.
- `Shading3d.Lambert`: Diffuse light alone, by the angle to each light: three.js's MeshLambertMaterial.
- `Shading3d.Phong`: Diffuse light and a Blinn-Phong highlight of `specularColor` and `shininess`: three.js's MeshPhongMaterial, and what an OBJ material's Ks and Ns describe.
- `Shading3d.MetallicRoughness`: glTF's metallic-roughness model, with its clearcoat, sheen and specular extensions where set: three.js's MeshStandardMaterial and MeshPhysicalMaterial.

```haxe
function toString():String
```

- `toString`: Returns the value's name as written (Unlit, Lambert): what Std.string, interpolation and trace show.
