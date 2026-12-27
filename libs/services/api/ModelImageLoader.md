# ModelImageLoader

[Back to the library](README.md)

*typedef* in [`libs/services/src/helix/services/models/ModelImageLoader.hx`](../src/helix/services/models/ModelImageLoader.hx), `import helix.services.models.ModelImageLoader;`

Loads an image that a model's file names, for `Models.loadGltf` and `Models.loadObj`: an engine's own, by which the models that name one file share its image.

It receives the image's path, as the assets name it, and calls `loaded` with the image, or with null to leave it out, or `failed` with why it couldn't be loaded, once, during the call or later. The image remains the loader's: a model's load doesn't dispose it.

It returns a function that ends the model's use of the image. It is called when the model's load fails or is aborted, whether or not the image was delivered, and isn't called once the model is.

An alias of `(path:String, loaded:(image:Null<EncodedImageData>) -> Void, failed:(why:String) -> Void) -> () -> Void`.
