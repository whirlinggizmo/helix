# helix.math

Generated from the doc comments by `tools/gen_apidoc.py`.

## Packages

- `helix.math`
  - [Color](Color.md): Provides functions for colors stored as 0xAARRGGBB integers, with alpha in the top byte: their channels, hue, saturation, value and lightness, their channels as linear light, blending one over another, and mixing, tinting, brightening and contrasting them.
  - [Curve](Curve.md): Represents a curve through or near points in 2 or 3 dimensions: a camera rail, a patrol path, a projectile's arc.
  - [CurveKind](CurveKind.md): Specifies how a `Curve` passes its points.
  - [DistanceField2d](DistanceField2d.md): Provides the distance transform of a grid: for each cell, the squared distance to the nearest cell that is 0, by Felzenszwalb and Huttenlocher's method, in time proportional to the cells.
  - [Ease](Ease.md): Represents an easing curve: the shape a tween moves by, or any move from 0 to 1.
  - [EulerOrder](EulerOrder.md): Specifies the order three turns around x, y and z are applied in.
  - [Interpolate](Interpolate.md): Provides interpolation: between numbers and angles, along spline pieces, easing curves, smoothing, stepping and easing toward a target.
  - [MathTools](MathTools.md): Provides what Haxe's `Math` lacks for a number: clamping, wrapping, snapping, comparing, the least, greatest and size of whole numbers, powers of two, and degrees and radians.
  - [Matrix3](Matrix3.md): Represents a 2D affine matrix: moving, turning, scaling and shearing points in 2 dimensions.
  - [Matrix4](Matrix4.md): Represents a 4 x 4 matrix transforming points in 3 dimensions: moving, turning, scaling and projecting them.
  - [Noise](Noise.md): Provides smooth noise: a number for each point that changes little between near points, the same on every target.
  - [Quaternion](Quaternion.md): Represents a rotation in 3 dimensions, as a unit quaternion.
  - [Random](Random.md): Represents a seeded random number generator that produces the same sequence on every target.
  - [RectanglePacker](RectanglePacker.md): Provides packing rectangles into an area, as stb_rect_pack 1.01 does (public domain, Sean Barrett), which raylib packs its font atlases with: a skyline, each rectangle placed as low as it fits and then as far left, the tallest first.
  - [Spring](Spring.md): Represents a value that follows a target as a damped spring does: the value speeds up, slows as it nears the target, and stops at the target without moving past (Unity's SmoothDamp).
  - [Transform2d](Transform2d.md): Represents where an object is in 2 dimensions, which way it faces, and how large it is: a position, a rotation and a scale.
  - [Transform3d](Transform3d.md): Represents where an object is in 3 dimensions, which way it faces, and how large it is: a position, a rotation and a scale.
  - [Trig](Trig.md): Provides trigonometry that returns the same bits on every target.
  - [Vector2](Vector2.md): Represents a vector in 2 dimensions: a position or a direction, as its user means it.
  - [Vector3](Vector3.md): Represents a vector in 3 dimensions: a position or a direction, as its user means it.
  - [Vector4](Vector4.md): Represents a vector of 4 numbers: a point before its perspective divide, a tangent with its handedness, a plane, or any four a shader reads, as its user means it.

## Defines

[defines.md](defines.md): the defines a build's hxml sets.
