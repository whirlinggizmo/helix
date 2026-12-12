# StreamSource

[Back to the library](README.md)

*enum* in [`libs/platform/src/helix/platform/StreamSource.hx`](../src/helix/platform/StreamSource.hx), `import helix.platform.StreamSource;`

Specifies what an audio stream plays (`IAudio.openStream`).

- `Local(location:String)`: A file the platform reads directly. Natively it is a path, and in a page it is a URL, such as a Blob's.
- `Remote(url:String)`: A URL, which only an output that plays URLs itself opens (`IAudio.playsUrls`).
- `Downloading(source:GrowingSource)`: A file still downloading, played as it arrives. Only a native output plays it.
