# Lighting

[Back to the library](README.md)

## Lighting

*class* in [`engines/raylib/src/helix/raylib/extras/Lighting.hx`](../src/helix/raylib/extras/Lighting.hx), `import helix.raylib.extras.Lighting;`

Provides the scene's lights, their shadows, and lit shaders, built in: `LoadLightingShader`, raylib's lighting examples' `lighting.vs` and `lighting.fs`, which shine every material alike, and `LoadPbrShader`, which draws a glTF's materials as authored, metallic-roughness. Imported apart: `import helix.raylib.extras.Lighting.*;`.

The example `engines/raylib/examples/extras/lighting` uses it.

```haxe
var pbr = LoadPbrShader();
SetShaderValue(pbr, GetShaderLocation(pbr, "ambient"), [0.1, 0.1, 0.1, 1.0], SHADER_UNIFORM_VEC4);
for (m in model.materials)
	m.shader = pbr;
var sun = CreateLight(LIGHT_DIRECTIONAL, new Vector3(4, 10, 2), new Vector3(0, 0, 0), WHITE, pbr);
var lamp = CreateLight(LIGHT_POINT, new Vector3(-2, 1, -2), new Vector3(0, 0, 0), YELLOW, pbr);
lamp.range = 6;
// each frame
SetShaderValue(pbr, pbr.locs[SHADER_LOC_VECTOR_VIEW], [camera.position.x, camera.position.y, camera.position.z],
	SHADER_UNIFORM_VEC3);
```

**Lights.** `CreateLight` creates a light of the scene, as raylib's lighting examples' `rlights.h` does, as many as the application creates. A light shines on every lit draw, whichever shader it was created with: `LoadPbrShader`'s, `LoadLightingShader`'s, and an application's own that includes `<helix/raylib/shaders/lights.glsl>` or `<helix/raylib/shaders/pbr.glsl>`. Its fields (`enabled`, `position`, `target`, `color`, and the extra's `intensity`, `range`, `specular`, `innerAngle` and `outerAngle`) are read at each draw, so a light moves or changes by setting them, without another call. A spot light is created with `LIGHT_SPOT` and its cone set by its angles. `UnloadLight` removes the light from the scene.

**Which lights reach a draw.** Each draw is lit by the 8 lights that reach it most, scored against its bounds: a light's brightness (its color times its intensity), times its falloff at the bounds' nearest point (zero past its range), times a spot light's cone. A directional light reaches everything. A point or spot light without a range reaches everything too, so a scene of many lamps sets a range on each. `DrawMeshInstanced` scores its lights against the bounds of all its instances. When more than 8 lights reach them, it splits the instances by place into draws of their own, each lit by the 8 reaching its part most. It draws `LoadLightingShader`'s and `LoadPbrShader`'s shaders placing each instance, posed and casting shadows as a mesh drawn alone.

**An application's own shader.** Including `<helix/raylib/shaders/lights.glsl>` declares `lights[MAX_LIGHTS]`, the draw's own lights (8), `ambient` and `viewPos`, and `vec4 helixLight(vec4 texelColor, vec4 tint, vec3 fragPosition, vec3 fragNormal)`, called as `helixLight(texture(texture0, fragTexCoord), colDiffuse*fragColor, fragPosition, fragNormal)`. Including `<helix/raylib/shaders/pbr.glsl>` declares `vec4 helixPbr(vec4 baseColor, float metallic, float roughness, float occlusion, vec3 emissive, vec3 fragPosition, vec3 normal)`, the material's `metallicValue` and `roughnessValue` (its metalness and roughness maps' `value`), and its `emissiveColor` and `alphaCutoff` (the Materials extra), each written by every draw. Both accept the world position and normal as raylib's `lighting.vs` passes them: `fragPosition` is `vec3(matModel*vec4(vertexPosition, 1.0))` and `fragNormal` is `normalize(vec3(matNormal*vec4(vertexNormal, 1.0)))`. A model posed by `UpdateModelAnimation` under a lit shader is skinned on the GPU. An application that doesn't call any of this doesn't link any of it.

**Shadows.**

```haxe
sun.shadows.distance = 30;
sun.shadows.cascadeCount = 2;
EnableLightShadows(sun);
EnableLightShadows(lamp);
// each frame, before BeginDrawing or after it and before BeginMode3D
BeginShadowMode(camera);
DrawModel(island, new Vector3(0, 0, 0), 1, WHITE);
DrawModel(hut, hutPosition, 1, WHITE);
EndShadowMode();
BeginDrawing();
BeginMode3D(camera);
DrawModel(island, new Vector3(0, 0, 0), 1, WHITE);
DrawModel(hut, hutPosition, 1, WHITE);
EndMode3D();
EndDrawing();
```

A light casts shadows once `EnableLightShadows` enables them, 4 lights at most. The light's `shadows` specify how they are produced, each field read at each shadow pass. The casting lights share one shadow map, as large as the largest `mapSize` requested. One shadow pass a frame, between `BeginShadowMode` and `EndShadowMode`, renders the shadows of every such light: its casters are drawn once there and cast for each light. A frame without the pass retains the shadows of the last one. Every lit draw receives them, and an application's own shader through `<helix/raylib/shaders/shadows.glsl>`: `float helixShadow(int light, vec3 fragPosition, vec3 fragNormal)`, its light an index of `lights`, 0 in full shadow to 1 in full light. A directional light's shadows follow the camera, and a point light's fall every way from it.

A shader compiled by `CompileShaderFile` includes its shadow variant: its own vertex stage, with a fragment stage writing depth alone and cutting at the material's alpha cutoff (the Materials extra). The shadow pass draws through it.

```haxe
static inline var MAX_LIGHTS:Int
static inline var LIGHT_DIRECTIONAL:Int
static inline var LIGHT_POINT:Int
static inline var LIGHT_SPOT:Int
```

- `MAX_LIGHTS`: The lights raylib's lighting examples reserve room for, `MAX_LIGHTS` in their `rlights.h`. An application creates as many as it requires (`CreateLight`).
- `LIGHT_DIRECTIONAL`: A light shining one way from far off, from its position toward its target: a light's `type`, provided to `CreateLight` or set.
- `LIGHT_POINT`: A light shining every way from its position: a light's `type`, provided to `CreateLight` or set.
- `LIGHT_SPOT`: A light shining in a cone from its position toward its target, between a light's `innerAngle` and `outerAngle`: a light's `type`, provided to `CreateLight` or set.

### lights: the scene's lights, created as raylib's lighting examples' rlights.h creates them

```haxe
static function CreateLight(type:Int, position:Vector3, target:Vector3, color:Color, shader:Shader):Light
static function UpdateLightValues(shader:Shader, light:Light):Void
```

- `CreateLight`: Creates a light of the scene, as `CreateLight` in raylib's lighting examples' `rlights.h` creates one of a shader. The light shines on every lit draw, whichever shader it was created with: the Lighting extra's `LoadLightingShader` and `LoadPbrShader`, and a shader declaring rlights' `lights`, such as raylib's examples' `lighting.fs` or one including `<helix/raylib/shaders/lights.glsl>`. An application creates as many lights as it requires.
  - `type`: `LIGHT_DIRECTIONAL`, `LIGHT_POINT`, or the Lighting extra's `LIGHT_SPOT`.
  - `position`: Where it is.
  - `target`: Where it points, for a directional or spot light.
  - `color`: Its color.
  - `shader`: The shader it is created with, as rlights accepts one.
  - returns: The light.

  Each draw is lit by the lights reaching it most, as many as its shader's `lights` contains, 8 at most. The light's fields are read at each draw, so the light moves or changes by setting them, the Lighting extra's `intensity`, `range`, `specular` and spot cone among them. `UnloadLight` removes the light from the scene.
- `UpdateLightValues`: Retained as `UpdateLightValues` in raylib's lighting examples' `rlights.h`, for an application written for it. A light's fields are read at each draw, so the draws after a change display it with or without this call.
  - `shader`: The shader.
  - `light`: The light.

### lighting: the lit and PBR shaders and a light's shadows

```haxe
static function LoadLightingShader():Shader
static function LoadPbrShader():Shader
static function UnloadLight(light:Light):Void
static function EnableLightShadows(light:Light):Bool
static function DisableLightShadows(light:Light):Void
static function IsLightCastingShadows(light:Light):Bool
static function BeginShadowMode(camera:Camera3D):Void
static function EndShadowMode():Void
```

- `LoadLightingShader`: Returns raylib's examples' lighting shader (`lighting.vs` and `lighting.fs`), built in. It shines every material alike, one Phong highlight whatever the material specifies. See `LoadPbrShader` for drawing a glTF's materials as authored.
  - returns: The shader, the application's until `UnloadShader`.

  Set up as raylib's lighting example does: `locs[SHADER_LOC_VECTOR_VIEW]` is `viewPos`, set to the camera's position each frame; `GetShaderLocation(shader, "ambient")` locates the ambient color. The scene's lights light it (see the class).

  ```haxe
  var shader = LoadLightingShader();
  SetShaderValue(shader, GetShaderLocation(shader, "ambient"), [0.1, 0.1, 0.1, 1.0], SHADER_UNIFORM_VEC4);
  model.materials[0].shader = shader;
  var light = CreateLight(LIGHT_POINT, new Vector3(-2, 1, -2), new Vector3(0, 0, 0), YELLOW, shader);
  ```
- `LoadPbrShader`: Returns helix-raylib's PBR shader, built in: a glTF's materials drawn as authored, metallic-roughness under the scene's lights, where `LoadLightingShader` shines every material alike.
  - returns: The shader, the application's until `UnloadShader`.

  Set up as that one: `locs[SHADER_LOC_VECTOR_VIEW]` is `viewPos`, set to the camera's position each frame; `GetShaderLocation(shader, "ambient")` locates the ambient color. A light's color is what a white surface facing it displays at intensity 1. Light brighter than white rolls off toward white instead of clipping, and colors in the usual range are rendered as authored. A material marked `unlit` (glTF's `KHR_materials_unlit`) draws its base color without light.

  Each draw reads the material's maps `MATERIAL_MAP_ALBEDO`, `MATERIAL_MAP_METALNESS`, `MATERIAL_MAP_ROUGHNESS`, `MATERIAL_MAP_NORMAL`, `MATERIAL_MAP_OCCLUSION` and `MATERIAL_MAP_EMISSION`. Their samplers are `albedoMap`, `metalnessMap`, `roughnessMap`, `normalMap`, `occlusionMap` and `emissiveMap`, located at `locs[SHADER_LOC_MAP_ALBEDO]` and the five after it. A missing map reads white, and a missing normal map reads a flat normal.

  Each draw also reads the material's values. `maps[MATERIAL_MAP_ALBEDO].color` times the tint is `colDiffuse`. `maps[MATERIAL_MAP_METALNESS].value` is `metallicValue`, and `maps[MATERIAL_MAP_ROUGHNESS].value` is `roughnessValue`. Its emission and alpha cutoff are the Materials extra's. Colors are read as linear, as a glTF's factors are. An image's texels are decoded from sRGB. A material from `LoadMaterialDefault` is a smooth non-metal, both values 0, until set.

  A mesh without tangents under a normal map receives them with its first draw (`GenMeshTangents`).

  ```haxe
  var pbr = LoadPbrShader();
  SetShaderValue(pbr, GetShaderLocation(pbr, "ambient"), [0.2, 0.2, 0.2, 1.0], SHADER_UNIFORM_VEC4);
  CreateLight(LIGHT_DIRECTIONAL, new Vector3(2, 4, 2), new Vector3(0, 0, 0), WHITE, pbr);
  for (m in model.materials)
  	m.shader = pbr;
  // each frame
  SetShaderValue(pbr, pbr.locs[SHADER_LOC_VECTOR_VIEW], [camera.position.x, camera.position.y, camera.position.z],
  	SHADER_UNIFORM_VEC3);
  ```
- `UnloadLight`: Removes a light from the scene. It doesn't light anything after, and its shadows are freed.
  - `light`: The light, from `CreateLight`.
- `EnableLightShadows`: Enables a light's shadows. A light doesn't cast any until then. The light's `shadows` specify how its shadows are produced.
  - `light`: The light, from `CreateLight`.
  - returns: False when 4 other lights already cast shadows.

  4 lights cast shadows at most. Enabling a fifth's is refused, with a warning, and the fifth doesn't cast any. `DisableLightShadows` and `UnloadLight` free a light's place for another.
- `DisableLightShadows`: Disables a light's shadows, freeing its place among the 4 lights that may cast them. Its `shadows` are retained.
  - `light`: The light, from `CreateLight`.
- `IsLightCastingShadows`: Returns whether a light casts shadows (`EnableLightShadows`).
  - `light`: The light, from `CreateLight`.
  - returns: true when it casts shadows.
- `BeginShadowMode`: Starts the frame's shadow pass, until `EndShadowMode`: what is drawn casts shadows, from every light that casts them, and isn't drawn anywhere else. Call it before `BeginDrawing`, or after it and before `BeginMode3D`, not within a 3D or texture mode.
  - `camera`: The camera the frame is drawn from, which a directional light's shadows follow.

  Draw the casters as the frame draws them, models and meshes posed and placed the same. Each draw executes its own shader's vertex stage, so a caster swaying, skinned or instanced there casts its shadow as it is drawn, and writes depth alone. A material with an alpha cutoff (the Materials extra) doesn't cast anything where its albedo's alpha is below the cutoff. Each light's maps receive what was drawn once, less the draws whose bounds fall outside a map's view.

  - **What a shadow retains:** the vertex stage, with the same uniforms as the draw (bone matrices, a sway's time), and the material's alpha cutoff. A fragment stage's own `discard` (a dissolve) isn't in the shadow.
  - **Cut out:** only where the vertex stage passes on `fragTexCoord`, which the cutoff samples the albedo at. A vertex stage without it casts its whole shape.
  - **Cost:** every cascade and every face of a point light draws the casters again. A point light's shadows cost about six times a directional light's single map.
- `EndShadowMode`: Ends the shadow pass `BeginShadowMode` began. The lit draws after it receive its shadows.

## Light

*class* in [`engines/raylib/src/helix/raylib/extras/Light.hx`](../src/helix/raylib/extras/Light.hx), `import helix.raylib.extras.Light;`

Represents one light of the scene, the Lighting extra's, with the fields of `Light` in raylib's examples' `rlights.h`.

Created by `CreateLight`. Its fields are read at each draw, so a light changes by setting them.

```haxe
function new()
var type:Int
var enabled:Bool
var position:Vector3
var target:Vector3
var color:Color
var attenuation:Float
var enabledLoc:Int
var typeLoc:Int
var positionLoc:Int
var targetLoc:Int
var colorLoc:Int
var attenuationLoc:Int
var intensity:Float
var specular:Float
var range:Float
var innerAngle:Float
var outerAngle:Float
var shadows(get, never):ShadowOptions
```

- `new`: Creates a light that is off, each of rlights' fields 0, as C's `Light light = { 0 }`. See `CreateLight` for creating a light of the scene.
- `type`: Gets or sets the light's type: `LIGHT_DIRECTIONAL`, `LIGHT_POINT`, or the Lighting extra's `LIGHT_SPOT`.
- `enabled`: Gets or sets a value indicating whether the light shines.
- `position`: Gets or sets the light's position.
- `target`: Gets or sets the target: the point a directional or spot light shines toward.
- `color`: Gets or sets the light's color.
- `attenuation`: Gets or sets the attenuation, which rlights stores and its shader ignores.
- `enabledLoc`: Gets or sets rlights' location of `enabled` in its shader. helix-raylib reads the light's fields at each draw instead.
- `typeLoc`: Gets or sets rlights' location of `type`.
- `positionLoc`: Gets or sets rlights' location of `position`.
- `targetLoc`: Gets or sets rlights' location of `target`.
- `colorLoc`: Gets or sets rlights' location of `color`.
- `attenuationLoc`: Gets or sets the location of `attenuation`, which rlights never locates.
- `intensity`: Gets or sets how bright the light is (the Lighting extra's): its color times the intensity. Clamped to 0 or more; 1 by default. At 0 the light doesn't shine, as with `enabled` false.
- `specular`: Gets or sets how strong the light's highlights are (the Lighting extra's): 1 by default. At 0 the light lights by its diffuse part alone, which costs the GPU less at each pixel. Clamped to 0 or more.
- `range`: Gets or sets how far a point or spot light reaches, in world units (the Lighting extra's). The light dims with distance, fading to zero at the range, and doesn't light a draw whose bounds lie past it. Clamped to 0 or more; 0 by default, without falloff or limit. A directional light doesn't have a range.
- `innerAngle`: Gets or sets a spot light's inner angle, in degrees from the cone's middle (the Lighting extra's `LIGHT_SPOT`): the cone is full inside it and fades toward `outerAngle`. Clamped to 0 to `outerAngle`; 30 by default.
- `outerAngle`: Gets or sets a spot light's outer angle, in degrees from the cone's middle (the Lighting extra's `LIGHT_SPOT`): the cone fades out there. Clamped to 0 to 89.9; 45 by default.
- `shadows`: Gets the light's shadow options (the Lighting extra's): how its shadows are produced, each field its default until set. Each shadow pass reads the fields, and a field set applies at the next pass, whether or not the light casts shadows yet. See `EnableLightShadows` for enabling the light's shadows.

## ShadowOptions

*class* in [`engines/raylib/src/helix/raylib/extras/ShadowOptions.hx`](../src/helix/raylib/extras/ShadowOptions.hx), `import helix.raylib.extras.ShadowOptions;`

Represents how a light's shadows are produced (a light's `shadows`): the shadow map's size and reach, its bias against a surface shadowing itself, and how soft and dark its shadows are. Each field has a default, and each shadow pass reads the fields, clamped to their ranges there. Biases, the normal offset and softness are in texels of the shadow map the casting lights share, so they apply whatever its size and reach.

```haxe
var mapSize:Int
var distance:Float
var bounds:Null<BoundingBox>
var cascadeCount:Int
var bias:Float
var slopeBias:Float
var normalOffset:Float
var softness:Float
var strength:Float
```

- `mapSize`: Gets or sets the map's width and height, in texels: 2048 by default. A power of two from 256 to 4096; another is rounded down to one, and one under 256 is 256. The lights casting shadows share one map, as large as the largest any of them requests.
- `distance`: Gets or sets how far from the camera a directional light's shadows reach, in world units: 50 by default. A point or spot light's reach is its range, or this when it doesn't have one. Shorter is sharper. Clamped to more than 0.
- `bounds`: Gets or sets the box a directional light's map covers, in place of the camera's view out to `distance`: null by default, the map following the camera. A fixed box suits a small scene viewed whole. The box's corners are read at each shadow pass.
- `cascadeCount`: Gets or sets a directional light's number of cascades: 1 by default. Clamped to 1 to 4. Each covers a farther part of `distance`, near shadows sharp and far ones still there.
- `bias`: Gets or sets the constant bias, in texels: 1 by default. Clamped to 0 or more. Too little and a lit surface speckles with its own shadow; too much and shadows lift off their casters' feet.
- `slopeBias`: Gets or sets the bias added where the light grazes the surface, in texels: 4 by default. Clamped to 0 or more.
- `normalOffset`: Gets or sets how far the lookup moves off the surface along its normal, in texels: 1 by default. Clamped to 0 or more.
- `softness`: Gets or sets how soft a shadow's edge is, in texels: 1 by default. Clamped to 0 to 8. 0 is hard.
- `strength`: Gets or sets how much of the light a shadow removes: 1 by default. Clamped to 0 to 1.
