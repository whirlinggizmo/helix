# helix.formats

Generated from the doc comments by `tools/gen_apidoc.py`.

## Packages

- `helix.formats.audio`
  - [AudioHeader](AudioHeader.md): Provides reading a sound file's length, channels and rate from its first bytes, and for some kinds its last, without decoding it.
- `helix.formats.bmfont`
  - [BmFontChar](BmFontChar.md): Represents one glyph of a BMFont: where it is on its page, and how it is placed and advanced, in pixels.
  - [BmFontFile](BmFontFile.md): Represents a bitmap font read from AngelCode BMFont's text format (.fnt): its size and line metrics, its pages, glyphs and kerning pairs, in pixels.
  - [BmFontKerning](BmFontKerning.md): Represents one kerning pair of a BMFont: how far the pen moves when one glyph follows another.
  - [BmFontPage](BmFontPage.md): Represents one page of a BMFont: an image containing some of its glyphs, named by its id.
- `helix.formats.deflate`
  - [Deflate](Deflate.md): Provides DEFLATE compression (RFC 1951) as raylib 5.5's `CompressData` compresses, byte for byte.
- `helix.formats.gif`
  - [GifDisposal](GifDisposal.md): Specifies what becomes of a GIF frame's rectangle before the next frame is drawn, as its graphic control block specifies.
  - [GifFile](GifFile.md): Represents a GIF file (GIF87a or GIF89a): its screen, its global color table and loop count, and its frames as the file writes them.
  - [GifFrame](GifFrame.md): Represents one frame of a GIF file as the file writes it: its rectangle of the screen, its color indices and color table, and its graphic control block's transparency, disposal and delay.
- `helix.formats.gltf`
  - [GltfAnimation](GltfAnimation.md): Represents a glTF animation: channels, each moving one property of one node by a sampler's keys.
  - [GltfChannel](GltfChannel.md): Represents one channel of a glTF animation: which node's property it moves, by which sampler.
  - [GltfExtras](GltfExtras.md): Represents the custom properties of a glTF node, mesh or material, its `extras` object: each a name and a JSON value, read by name.
  - [GltfFile](GltfFile.md): Represents a glTF 2.0 model read from a .gltf or GLB file: its nodes, its scene, its meshes, materials and images, as plain data.
  - [GltfImage](GltfImage.md): Represents one image of a glTF model: its encoded file's bytes when the model contains them, or the path of its own file.
  - [GltfMaterial](GltfMaterial.md): Represents one material of a glTF model: its metallic-roughness factors and the images its textures sample.
  - [GltfMesh](GltfMesh.md): Represents one mesh of a glTF model: its name and its primitives, each drawn with a material of its own.
  - [GltfNode](GltfNode.md):  Represents one node of a glTF model: its name, its mesh, its children and its transform relative to its parent.
  - [GltfPrimitive](GltfPrimitive.md): Represents one primitive of a glTF mesh: its vertices, read from their accessors, its indices and its material.
  - [GltfSampler](GltfSampler.md): Represents a glTF animation sampler: keys at times, and how to go between them.
  - [GltfSkin](GltfSkin.md):  Represents a glTF skin: the nodes a skinned mesh's vertices follow, and how the mesh was bound to them.
- `helix.formats.obj`
  - [MtlFile](MtlFile.md): Represents a Wavefront material library read from an .mtl file, or several combined: the materials an OBJ model's `usemtl` lines name.
  - [MtlMaterial](MtlMaterial.md): Represents one material of an .mtl file: its colors, factors and the textures it names, as paths resolved against the file's directory and normalized as `ObjFile`'s are (null when there isn't one).
  - [ObjFile](ObjFile.md): Represents a Wavefront OBJ model read from an .obj file: its vertex data, its faces and their groups, as the file writes them.
  - [ObjGroup](ObjGroup.md): Represents a run of an OBJ model's faces that are in one object and one group: the faces after an `o` or `g` line, up to the next such line.
  - [ObjPart](ObjPart.md): Represents a part of an OBJ model, as `ObjFile.computeParts` gathers them: the faces of one object, group and material, split into triangles.
- `helix.formats.png`
  - [PngFile](PngFile.md): Provides writing a PNG file as raylib 5.5's `ExportImage` and `ExportImageToMemory` write one, byte for byte.
- `helix.formats.qoa`
  - [QoaFile](QoaFile.md): Represents the sound read from a QOA file ("Quite OK Audio"): its rate, channels and 16-bit samples.
- `helix.formats.qoi`
  - [QoiFile](QoiFile.md): Represents an image read from a QOI file ("Quite OK Image"): its size, its channels and its pixels; and provides writing one.
- `helix.formats.text`
  - [Utf8Text](Utf8Text.md): Provides text read from bytes that may not be text: UTF-8 checked before it is decoded, and tags compared byte by byte.
- `helix.formats.tiled`
  - [TiledFrame](TiledFrame.md): Represents one frame of an animated tile: the tile shown and for how long.
  - [TiledLayer](TiledLayer.md): Represents a layer of a Tiled map: its kind and what it contains, its name, visibility, opacity, offset, parallax, tint and properties.
  - [TiledLayerKind](TiledLayerKind.md): Specifies what a Tiled layer contains.
  - [TiledMap](TiledMap.md): Represents a map created in Tiled, read from its JSON (`.tmj`): its grid, its layers, its tilesets and its properties, as plain data.
  - [TiledObject](TiledObject.md): Represents an object of a Tiled object layer, or of a tile's collision shapes: its shape, place, size, rotation and properties, in the map's pixels.
  - [TiledObjectKind](TiledObjectKind.md): Specifies the shape of a Tiled object, as Tiled's tools place it.
  - [TiledProperties](TiledProperties.md): Represents the custom properties of a Tiled map, tileset, tile, layer or object: each a name, Tiled's type and a value, read by name.
  - [TiledTile](TiledTile.md): Represents a tile a Tiled tileset lists: one with a class, custom properties, an animation, collision shapes or an image of its own.
  - [TiledTileset](TiledTileset.md): Represents a Tiled tileset as a map uses it: an image cut into a grid of tiles, or a collection of images, a tile each, and the tiles it lists with their classes, properties, animations and collision shapes (`tiles`).
- `helix.formats.truetype`
  - [TrueTypeTables](TrueTypeTables.md): Represents the tables of a TrueType or OpenType font, read as stb_truetype reads them.
- `helix.formats.wav`
  - [WavEncoding](WavEncoding.md): Specifies how a WAV file's samples are stored.
  - [WavFile](WavFile.md): Represents the sound read from a WAV file: its rate, channels, sample size and samples; and provides writing one.
