# helix.recast

Generated from the doc comments by `tools/gen_apidoc.py`.

## Packages

- `helix.recast`
  - [NavigationCrowd](NavigationCrowd.md):  Computes the velocities at which many bodies on one navigation mesh go around each other and its walls, all in one call.
  - [NavigationMesh3dOptions](NavigationMesh3dOptions.md): Specifies the body a navigation mesh is for: how much room it requires, and what it climbs.
  - [NavigationMeshData](NavigationMeshData.md):  Represents where a body of one size may walk on a set of triangles, and the paths there: along floors, up ramps and stairs, and around walls.
  - [NavigationPath3d](NavigationPath3d.md):  Represents a path along the ground: the places it turns at, its start first and its end last.
  - [Recast](Recast.md): Provides the Recast and Detour module: loading it, once, before a `NavigationMeshData` is created.
