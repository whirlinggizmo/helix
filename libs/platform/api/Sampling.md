# Sampling

[Back to the library](README.md)

*abstract* in [`libs/platform/src/helix/platform/Sampling.hx`](../src/helix/platform/Sampling.hx), `import helix.platform.Sampling;`

Represents how a draw samples a texture: its filter, how it wraps along u and v, how its mipmaps are read, and its anisotropy.

It is a small value passed with each texture a draw uses. Adapters maintain one sampler for each value used.

```haxe
var tiled = new Sampling(Nearest, Repeat, Repeat);
var floor = new Sampling(Linear, Repeat, Repeat, Linear, 8);
```

```haxe
function new(filter:Filter, ?wrapU:Wrap = Clamp, ?wrapV:Wrap = Clamp, ?mipmapFilter:MipmapFilter, ?anisotropy:Int = 1)
static inline var NEAREST:Sampling
static inline var LINEAR:Sampling
var filter(get, never):Filter
var wrapU(get, never):Wrap
var wrapV(get, never):Wrap
var mipmapFilter(get, never):MipmapFilter
var anisotropy(get, never):Int
function withFilter(filter:Filter):Sampling
function withWrap(wrapU:Wrap, wrapV:Wrap):Sampling
function withMipmapFilter(mipmapFilter:MipmapFilter):Sampling
function withAnisotropy(anisotropy:Int):Sampling
static inline var COUNT:Int
```

- `new`: Creates a sampling.
  - `filter`: How the texture is filtered.
  - `wrapU`: Optional. How the texture wraps along u; defaults to Clamp.
  - `wrapV`: Optional. How the texture wraps along v; defaults to Clamp.
  - `mipmapFilter`: Optional. How a texture's mipmaps are read; defaults to Linear for a Linear filter and Nearest for a Nearest one.
  - `anisotropy`: Optional. The most texels read along a surface seen at a slant, 1 to 16, rounded down to 1, 2, 4, 8 or 16 and clamped to what the GPU has; defaults to 1, which disables anisotropy. It is used only with a Linear filter and Linear mipmaps, and ignored otherwise.
- `NEAREST`: Nearest filtering, clamped, for pixel art.
- `LINEAR`: Linear filtering, clamped, for a smooth look.
- `filter`: Gets how the texture is filtered, Linear or Nearest.
- `wrapU`: Gets how the texture wraps along u.
- `wrapV`: Gets how the texture wraps along v.
- `mipmapFilter`: Gets how the texture's mipmaps are read.
- `anisotropy`: Gets the most texels read along a surface seen at a slant: 1, 2, 4, 8 or 16.
- `withFilter`: Returns this sampling with another filter.
  - `filter`: The new filter.
  - returns: The sampling, its wrapping, mipmap filter and anisotropy unchanged.
- `withWrap`: Returns this sampling with other wrapping.
  - `wrapU`: How the texture wraps along u.
  - `wrapV`: How the texture wraps along v.
  - returns: The sampling, its filters and anisotropy unchanged.
- `withMipmapFilter`: Returns this sampling with another mipmap filter.
  - `mipmapFilter`: How the texture's mipmaps are read.
  - returns: The sampling, its filter, wrapping and anisotropy unchanged.
- `withAnisotropy`: Returns this sampling with another anisotropy.
  - `anisotropy`: The most texels read along a surface seen at a slant, 1 to 16, as the constructor accepts it.
  - returns: The sampling, its filters and wrapping unchanged.
- `COUNT`: The number of distinct values, which run 0 to COUNT - 1. It is the size of an adapter's table of samplers.
