# NarrowPhaseQuery

[Back to the library](README.md)

*class* in [`libs/jolt/src/helix/jolt/NarrowPhaseQuery.hx`](../src/helix/jolt/NarrowPhaseQuery.hx), `import helix.jolt.NarrowPhaseQuery;`

Provides the queries against the bodies as they are after the last step: rays, points, overlapping shapes and swept shapes. Returned by `PhysicsSystem.GetNarrowPhaseQuery`.

```haxe
var ray = new RRayCast(origin, direction.MulFloat(100));
var collector = new CastRayClosestHitCollisionCollector();
query.CastRay(ray, settings, collector);
if (collector.HadHit())
	var point = ray.GetPointOnRay(collector.mHit.mFraction);
```

A sensor is skipped by every query. Each query adds its hits to the collector, which is emptied with `Reset` before reuse.

```haxe
function CastRay(inRay:RRayCast, inRayCastSettings:RayCastSettings, ioCollector:CastRayCollector, ?inBroadPhaseLayerFilter:BroadPhaseLayerFilter, ?inObjectLayerFilter:ObjectLayerFilter, ?inBodyFilter:BodyFilter, ?inShapeFilter:ShapeFilter):Void
function CollidePoint(inPoint:RVec3, ioCollector:CollidePointCollector, ?inBroadPhaseLayerFilter:BroadPhaseLayerFilter, ?inObjectLayerFilter:ObjectLayerFilter, ?inBodyFilter:BodyFilter, ?inShapeFilter:ShapeFilter):Void
function CollideShape(inShape:Shape, inShapeScale:Vec3, inCenterOfMassTransform:RMat44, inCollideShapeSettings:CollideShapeSettings, inBaseOffset:RVec3, ioCollector:CollideShapeCollector, ?inBroadPhaseLayerFilter:BroadPhaseLayerFilter, ?inObjectLayerFilter:ObjectLayerFilter, ?inBodyFilter:BodyFilter, ?inShapeFilter:ShapeFilter):Void
function CastShape(inShapeCast:RShapeCast, inShapeCastSettings:ShapeCastSettings, inBaseOffset:RVec3, ioCollector:CastShapeCollector, ?inBroadPhaseLayerFilter:BroadPhaseLayerFilter, ?inObjectLayerFilter:ObjectLayerFilter, ?inBodyFilter:BodyFilter, ?inShapeFilter:ShapeFilter):Void
```

- `CastRay`: Casts a ray, collecting the bodies it hits.
  - `inRay`: The ray.
  - `inRayCastSettings`: How faces and solids are treated.
  - `ioCollector`: Receives the hits.
  - `inBroadPhaseLayerFilter`: Optional. The broad phase layers tested; all when omitted.
  - `inObjectLayerFilter`: Optional. The object layers tested; all when omitted.
  - `inBodyFilter`: Optional. The bodies tested; all when omitted.
  - `inShapeFilter`: Optional. The parts of shapes tested; all when omitted.

  The ray reaches as far as its direction is long.
- `CollidePoint`: Locates the bodies a point is inside.
  - `inPoint`: The point, in meters.
  - `ioCollector`: Receives the bodies.
  - `inBroadPhaseLayerFilter`: Optional. The broad phase layers tested; all when omitted.
  - `inObjectLayerFilter`: Optional. The object layers tested; all when omitted.
  - `inBodyFilter`: Optional. The bodies tested; all when omitted.
  - `inShapeFilter`: Optional. The parts of shapes tested; all when omitted.
- `CollideShape`: Locates the bodies a shape overlaps.
  - `inShape`: The shape.
  - `inShapeScale`: The shape's scale.
  - `inCenterOfMassTransform`: The transform of the shape's center of mass.
  - `inCollideShapeSettings`: How the overlap is tested.
  - `inBaseOffset`: A point subtracted from every position to maintain small numbers: the shape's position, or (0, 0, 0).
  - `ioCollector`: Receives the bodies.
  - `inBroadPhaseLayerFilter`: Optional. The broad phase layers tested; all when omitted.
  - `inObjectLayerFilter`: Optional. The object layers tested; all when omitted.
  - `inBodyFilter`: Optional. The bodies tested; all when omitted.
  - `inShapeFilter`: Optional. The parts of shapes tested; all when omitted.
- `CastShape`: Sweeps a shape along a line, collecting the bodies it hits.
  - `inShapeCast`: The shape and its sweep.
  - `inShapeCastSettings`: How faces are treated.
  - `inBaseOffset`: A point subtracted from every position to maintain small numbers: the cast's start, or (0, 0, 0).
  - `ioCollector`: Receives the hits.
  - `inBroadPhaseLayerFilter`: Optional. The broad phase layers tested; all when omitted.
  - `inObjectLayerFilter`: Optional. The object layers tested; all when omitted.
  - `inBodyFilter`: Optional. The bodies tested; all when omitted.
  - `inShapeFilter`: Optional. The parts of shapes tested; all when omitted.
