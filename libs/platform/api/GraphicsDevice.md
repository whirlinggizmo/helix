# GraphicsDevice

[Back to the library](README.md)

*typedef* in [`libs/platform/src/helix/platform/GraphicsDevice.hx`](../src/helix/platform/GraphicsDevice.hx), `import helix.platform.GraphicsDevice;`

Represents the GPU and driver a graphics adapter draws with, as the graphics API reports them. A value the API doesn't report is "".

- `version:String`: The API's or the driver's version.
- `vendor:String`: The GPU's maker, or the driver's.
- `shadingLanguage:String`: The shading language the adapter compiles programs for, and its version.
- `renderer:String`: The GPU, or the software renderer drawing in its place.
- `api:String`: The graphics API: "WebGL 2", "OpenGL", "Vulkan", "Metal" or "Direct3D 12".
