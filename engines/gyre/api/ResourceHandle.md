# ResourceHandle<T>

[Back to the library](README.md)

*abstract* in [`engines/gyre/src/helix/gyre/ResourceHandle.hx`](../src/helix/gyre/ResourceHandle.hx), `import helix.gyre.ResourceHandle;`

Represents a resource retained by `Resources`: an image, a sound, a font, a model's data, a mesh, a text, a sprite sheet, a surface shader or a material, loaded from an asset or created in code. A handle is an integer, typed by the resource it refers to (`ResourceHandle<ImageData>`). The scene whose code requests or creates a resource retains it, and so does each object assigned the handle. The resource is released with its last use.

A handle is valid as soon as it is returned, and remains the same while its resource changes: it doesn't refer to any data while the asset loads, then to the loaded data, then to the data loaded again when the asset changes in development. An application works with handles. A node, a material or a skin is assigned one (`imageHandle`, `fontHandle`, `modelDataHandle`), draws what it refers to now, and has the properties an application reads. A handle of a resource that was released isn't valid, and reading its properties is refused with an exception. `ResourceHandle.none` doesn't refer to any resource, and is a property's value without one. A handle isn't null: null assigned or passed where a handle is expected is refused as the application builds, on every target.

```haxe
import helix.gyre.ResourceHandle;

var heroHandle:ResourceHandle<ImageData> = resources.loadImageData("assets/hero.png");
var sprite = root.add(new Sprite3d(heroHandle));
```

```haxe
static inline var none:ResourceHandle<Void>
var ready(get, never):Bool
var failed(get, never):Bool
var resource(get, never):Null<T>
```

- `none`: The handle that doesn't refer to any resource. It isn't ready, it hasn't failed, and its resource is null. It is assigned to a handle of any type (`sprite.imageHandle = ResourceHandle.none`).
- `ready`: Gets a value indicating whether the resource is ready: its asset is loaded, or it was created in code. False while the asset loads, and after its load has failed. A resource requested during `Scene.preload` is ready in `enter`.
- `failed`: Gets a value indicating whether the resource's asset failed to load. The failure is logged with the asset's path and the reason.
- `resource`: Gets the resource itself, or null while its asset loads and after its load has failed. It is seldom required: the objects have the properties an application reads. It is read for the data alone, such as a mesh's vertices for a collision shape, and to set a material's values (`materialHandle.resource.color = 0xFFFF0000`).
