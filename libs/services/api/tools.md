# helix.services.tools

[Back to the library](README.md)

## AssetManifests

*class* in [`libs/services/src/helix/services/tools/AssetManifests.hx`](../src/helix/services/tools/AssetManifests.hx), `import helix.services.tools.AssetManifests;`

Provides a build-time macro that writes the manifests `Assets` reads.

Each directory of a tree receives a manifest listing the hash of each file in it and of each subdirectory's own manifest. An unchanged directory is then recognized from its parent's manifest alone.

Call `write` once in the application, over the directory its files ship in and its server serves. It executes while the application builds. A manifest is rewritten only when what it lists changed. A file is hashed again only when its size or modification time changed since the last run. Those are stored in a hidden file beside the directory, such as `.assets.manifests` for `assets`. Hidden files, and names `IFileSystem` refuses, are skipped.

```haxe
AssetManifests.write("assets");
```

```haxe
static macro function write(directory:String, name:String = "manifest.json"):Void
```

- `write`: Writes the manifests of a directory and every directory under it, while the application builds.
  - `directory`: The tree's root, relative to where the build executes.
  - `name`: Optional. Each manifest's file name, which matches `ManifestCacheOptions.manifestName`. Defaults to "manifest.json".

  The build fails when the path isn't a directory.

## FontBakeOptions

*typedef* in [`libs/services/src/helix/services/tools/FontBakeOptions.hx`](../src/helix/services/tools/FontBakeOptions.hx), `import helix.services.tools.FontBakeOptions;`

Represents how `FontBaker.bake` bakes a font: the files' name, the characters, and whether the glyphs are signed distances.

- `name:Null<String>`: The files' name and the `.fnt`'s face. Optional; defaults to the font file's name without its extension.
- `distanceField:Null<Bool>`: Whether the glyphs are signed distances to their outlines (`FontKind.Distance`) in place of coverage. Optional; false by default. The files are then named `<name>-<size>-distance`, and the `.fnt` ends with msdf-bmfont-xml's line `distanceField fieldType=sdf distanceRange=4`, after the glyphs and kerning pairs, where raylib's LoadBMFont ignores it.
- `codepoints:Null<String>`: The characters baked, ranges of codepoints apart by commas, each `first-last` or one codepoint. Optional; defaults to printable ASCII and Latin-1, "32-126,160-255", as Gyre's `Resources.loadFontData` rasterizes. A character the font lacks is omitted.

## FontBaker

*class* in [`libs/services/src/helix/services/tools/FontBaker.hx`](../src/helix/services/tools/FontBaker.hx), `import helix.services.tools.FontBaker;`

Provides a build-time macro that bakes a TrueType or OpenType font into BMFont files, so the application reads the font without a font rasterizer (`Fonts.loadBmFont`, Gyre's `Resources.loadBmFontData`).

At each size, a `.fnt` in BMFont's text format and one gray PNG page are written, named `<name>-<size>`. The glyphs are the native runtime's: rasterized by helix-platform's stb_truetype adapter and packed by `Fonts.packFont`, as `Fonts.load` packs them in a native application. Each font is then read back through `Fonts.loadBmFont` and compared with what was packed, glyph by glyph and texel by texel, and a difference fails the build. The `.fnt` contains whole pixels: each glyph's advance and the kerning pairs are rounded, and the line gap is omitted.

`bake` is called once for each font in the application's code, and executes while the application builds, for any target. The baker is a native application, built with hxcpp into the user's cache the first time, so hxcpp and its C++ compiler are required. A font is baked again only when the font file, the sizes or the options change, or a file the baker writes is missing.

```haxe
FontBaker.bake("fonts/ui.ttf", "assets/fonts", [20, 32]);
```

```haxe
static macro function bake(font:String, directory:String, sizes:Array<Int>, ?options:FontBakeOptions):Void
```

- `bake`: Bakes a font at each size into the directory, while the application builds.
  - `font`: The `.ttf` or `.otf` file, relative to where the build executes.
  - `directory`: The directory the files are written to, relative to where the build executes. Created when missing.
  - `sizes`: The sizes in pixels, each the font's ascent to its descent, as `Fonts.load`'s size.
  - `options`: Optional. The files' name, the characters, and signed distances, as `FontBakeOptions` has them; when omitted, every option is at its default.

  The build fails when the font isn't a TrueType or OpenType font, a size is under 1, a codepoint range is malformed, hxcpp's build of the baker fails, or a baked font reads back otherwise.

## ShaderBlockCompiler

*class* in [`libs/services/src/helix/services/tools/ShaderBlockCompiler.hx`](../src/helix/services/tools/ShaderBlockCompiler.hx), `import helix.services.tools.ShaderBlockCompiler;`

Provides build-time macros creating a shared block's values from its declaration alone, so a shader that shares the block isn't required to create them (a renderer's camera before any material is loaded). They reside here, apart from `ShaderBlockValues`, so typing them never types the values classes in the macro context (`Shader`'s note on macros).

```haxe
static macro function compile(file:String, blockName:String, ?uniforms:Array<String>):ShaderBlockValues
static macro function compileText(text:String, blockName:String, ?uniforms:Array<String>):ShaderBlockValues
```

- `compile`: Creates values for a shared block from its declaration alone, a file the shaders that share it include, compiled while the application builds, so a shader that shares the block isn't required to create them (a renderer's camera before any material is loaded).
  - `file`: The GLSL file declaring the block (a named `uniform` block, or the loose uniforms `uniforms` names), relative to the file containing the call.
  - `blockName`: The block's name.
  - `uniforms`: Optional. Loose uniforms in the file gathered into the block, as `ShaderSharedBlock.uniforms`.
  - returns: New values for the block, every member 0: each evaluation creates a new one.

  ```haxe
  var camera = ShaderBlockCompiler.compile("camera.glsl", "Camera");
  ```
- `compileText`: Creates values for a shared block from its declaration as GLSL text known while the application builds, as `Shader.compileText` accepts text (a literal, or a class's string constant), so a library storing its GLSL in constants doesn't require a file.
  - `text`: The GLSL declaring the block.
  - `blockName`: The block's name.
  - `uniforms`: Optional. Loose uniforms in the text gathered into the block.
  - returns: New values for the block, every member 0.

## ShaderValueClasses

*class* in [`libs/services/src/helix/services/tools/ShaderValueClasses.hx`](../src/helix/services/tools/ShaderValueClasses.hx), `import helix.services.tools.ShaderValueClasses;`

Provides the build macros that generate typed values classes, as sokol-shdc's generated structs are: a member for each uniform and texture, checked by the compiler, each storing its handle, so a uniform or texture isn't looked up by name.

**Members.** For each uniform a class gains members named for its path, the parts joined in camel case (`material.roughness` as `MaterialRoughness`, `lights.color` as `LightsColor`). A member of a block without an instance name is named alone (`uniform Glow { vec4 tint; };` produces `Tint`); with one, the instance name leads (`... } glow;` produces `GlowTint`). Loose uniforms are named alone.

- A scalar (`float`, `int`, `uint`, `bool`): `setX(value)`.
- A vector: `setX(x, y, ...)` with its components. A `vec3` or `vec4` whose name contains `color`, `colour` or `tint` (any case) also receives `setXArgb(color)` from 0xAARRGGBB as stored and `setXLinearArgb(color)` decoded to linear light (`writeLinearColor`), and other vectors don't: a position doesn't have a color form.
- A matrix: `setX(matrix)` for a `mat4`, `setX(values)` with its floats by columns for a `mat2` or `mat3`.
- An array, or a field of an array of structs: the same, the element's index first (`setLightsRange(i, 10)`).
- A texture: `setX(texture, ?sampling)` and `shareX(shared)` for a `ShaderSharedTexture`.

Every generated member starts with `set` or `share`, and the values classes' own members don't, except `shareBlock`, `shareTexture` and their `unshare` forms (their handle methods are `write`), so any uniform's name works (`color`, `matrix`, `texture`); a texture named `block` or `texture` (`shareBlock`, `shareTexture`) fails the build, as do two uniforms whose members would share a name. A uniform of a shared block (`ShaderOptions.shared`) doesn't receive a member on a shader's or a material's class: it is written once on the block's own class (`buildBlock`).

**Statics.** A class gains its compiled `SHADER` or `VARIANTS` and a `ShaderFeatures` constant for each feature, named for it (`SKINNED`); a feature named `SHADER` or `VARIANTS` fails the build. These are the compiled application, a constant as a literal is; the values an application writes aren't static. Defaults are values the application creates and passes (`base`), so two renderers have their own.

**Binding.** A class is bound to any shader of its program, the compiled-in one by default, or one replaced in place or loaded from the same files (checked at construction: the shader declares what the class was generated for, with the same types), and follows a replacement as `ShaderValues` does. The same files and options compile once a build, so every class over them shares one `SHADER` or `VARIANTS`.

**The exact shape**, for a class `X` (members as above, each with a doc comment naming its GLSL declaration and, for variants, the variants that have it):

| Macro, base class | Statics | Constructor | Overrides | |---|---|---|---| | `build`, `ShaderValues` | `SHADER:Shader` | `new(?base:ShaderValues, ?scene:ShaderScene, ?shader:Shader)` | none | | `buildVariants`, `ShaderValues` | `VARIANTS:ShaderVariants`, a `ShaderFeatures` per feature | `new(features:ShaderFeatures, ?base:ShaderValues, ?scene:ShaderScene)` | none | | `buildVariants`, `ShaderVariantValues` | as above | `new(?base:X, ?scene:ShaderScene)` | `getValues(features):V` and `makeValues(shader, base):ShaderValues`, `V` the `values` class | | `buildBlock`, `ShaderBlockValues` | none | `new()` | none |

A material class (`ShaderVariantValues`) has the texture members (`setX`, `shareX`) as well as the uniforms', each writing every variant that samples it.

```haxe
static macro function build(vertex:String, fragment:String, ?options:ShaderOptions):Array<Field>
static macro function buildVariants(vertex:String, fragment:String, features:Array<String>, ?options:ShaderVariantOptions, ?values:String):Array<Field>
static macro function buildBlock(source:String, blockName:String):Array<Field>
```

- `build`: Generates the class it builds, extending `ShaderValues`, a class of typed values for one shader, compiled as `Shader.compile` compiles.
  - `vertex`: The vertex stage's file, relative to the file containing the class.
  - `fragment`: The fragment stage's file, relative to the file containing the class.
  - `options`: Optional. Defines, includes, shared blocks, a check, and a file, as `Shader.compile` accepts them, at the call or a class's static constant.
  - returns: The class's fields with the generated ones.

  The class gains `SHADER` and a constructor `new(?base, ?scene, ?shader)`: the values it reads what it doesn't write from, the scene, and the shader, `SHADER` when omitted.

  ```haxe
  @:build(helix.services.tools.ShaderValueClasses.build("glow.vert", "glow.frag", {file: "shaders/glow.shader"}))
  class GlowValues extends ShaderValues {}

  shaders.watch(GlowValues.SHADER);
  var defaults = new GlowValues();
  defaults.setStrength(1);
  var glow = new GlowValues(defaults, scene);
  glow.setTintArgb(0xffffc040);
  glow.setImage(texture);
  ```
- `buildVariants`: Generates the class it builds as a class of typed values for a set of variants, compiled as `ShaderVariants.compile` compiles: a member for every uniform and texture any variant has, each member's doc naming the variants that have it.
  - `vertex`: The vertex stage's file, relative to the file containing the class.
  - `fragment`: The fragment stage's file, relative to the file containing the class.
  - `features`: The features, each a name, at the call or a class's static constant.
  - `options`: Optional. The combinations, defines, includes, shared blocks, a check, and a file, at the call or a class's static constant.
  - `values`: Optional. For a `ShaderVariantValues` class, the typed class of one variant's values (built over the same files and features) that `getValues` returns; `ShaderValues` when omitted.
  - returns: The class's fields with the generated ones.

  What it gains besides `VARIANTS` and the feature constants depends on what it extends:

  - `ShaderValues`: values for one variant, and a constructor `new(features, ?base, ?scene)`.
  - `ShaderVariantValues`: one material's values across every variant, and a constructor `new(?base, ?scene)`. Its `getValues(features)` returns the class named by `values`, typed values for one variant, so a draw's own uniforms retain their types.

  On values for a variant without a member, the member retains the value and doesn't write anything, as a handle does.

  ```haxe
  @:build(helix.services.tools.ShaderValueClasses.buildVariants("lit.vert", "lit.frag", ["SKINNED", "INSTANCED"], Lit.OPTIONS))
  class LitValues extends ShaderValues {}

  @:build(helix.services.tools.ShaderValueClasses.buildVariants("lit.vert", "lit.frag", ["SKINNED", "INSTANCED"], Lit.OPTIONS,
  "LitValues"))
  class LitMaterial extends ShaderVariantValues {}

  var red = new LitMaterial(sceneDefaults);
  red.setBaseColorArgb(0xffd04040);
  var drawn = new LitValues(LitMaterial.SKINNED);   // the renderer's draw values for the variant
  drawn.base = red.getValues(LitMaterial.SKINNED);  // a LitValues, typed
  drawn.setModel(transform);
  ```
- `buildBlock`: Generates the class it builds, extending `ShaderBlockValues`, a class of typed values for one shared block, as a shader or a set of variants names it shared.
  - `source`: A static field containing a `Shader` or `ShaderVariants` compiled by one of the macros, by its dotted path from the file containing the class (`LitMaterial.VARIANTS`, `Lighting.SHADER`).
  - `blockName`: The shared block's name.
  - returns: The class's fields with the generated ones.

  The class gains a member for each of the block's uniforms, named as above, and a constructor without arguments, over the block as the shader or set provided lays it out. It follows the block's layout as `ShaderBlockValues` does.

  ```haxe
  @:build(helix.services.tools.ShaderValueClasses.buildBlock("LitMaterial.VARIANTS", "Camera"))
  class CameraValues extends ShaderBlockValues {}

  var camera = new CameraValues();          // each renderer its own
  scene.shareBlock(camera);
  // each frame, once:
  camera.setViewProjection(viewProjection);
  ```
