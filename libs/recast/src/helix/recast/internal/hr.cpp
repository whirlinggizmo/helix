// helix-recast's calls (hr.h): a mesh built from triangles by Recast into one tile of Detour's data, and paths found on it by Detour.

#include <math.h>
#include <string.h>

#include <new>

#include "DetourAlloc.h"
#include "DetourCommon.h"
#include "DetourNavMesh.h"
#include "DetourNavMeshBuilder.h"
#include "DetourNavMeshQuery.h"
#include "Recast.h"
#include "RecastAlloc.h"
#include "hr.h"

// The sort Recast and Detour are compiled with (hr_sort.h): a merge sort, which leaves equal elements in their order.
extern "C" void hr_qsort(void *items, size_t count, size_t size, int (*compare)(const void *, const void *))
{
    char *a = (char *)items;
    char *spare = count > 1 ? (char *)malloc(count * size) : nullptr;
    if (spare == nullptr) return;
    for (size_t width = 1; width < count; width *= 2) {
        for (size_t start = 0; start < count; start += 2 * width) {
            size_t middle = start + width < count ? start + width : count, end = middle + width < count ? middle + width : count;
            size_t left = start, right = middle;
            for (size_t at = start; at < end; at++) {
                bool takes_left = left < middle && (right >= end || compare(a + left * size, a + right * size) <= 0);
                memcpy(spare + at * size, a + (takes_left ? left++ : right++) * size, size);
            }
        }
        memcpy(a, spare, count * size);
    }
    free(spare);
}

namespace {

const int kSearch = 4096;  // the nodes a search visits at most
const int kPolygons = 512; // a path's polygons, and its corners, at most

struct Mesh {
    dtNavMesh *mesh = nullptr;
    dtNavMeshQuery *query = nullptr;
    dtQueryFilter filter;
    float reach[3] = {0, 0, 0}; // how far a place may be from the mesh: across, up or down, across
    float all[3] = {0, 0, 0};   // the mesh's size
    ~Mesh()
    {
        dtFreeNavMeshQuery(query);
        dtFreeNavMesh(mesh);
    }
};

// What a build allocates, freed together however it ends.
struct Build {
    rcContext context{false};
    rcHeightfield *heightfield = nullptr;
    rcCompactHeightfield *compact = nullptr;
    rcContourSet *contours = nullptr;
    rcPolyMesh *polygons = nullptr;
    rcPolyMeshDetail *detail = nullptr;
    unsigned char *areas = nullptr;
    ~Build()
    {
        rcFreeHeightField(heightfield);
        rcFreeCompactHeightfield(compact);
        rcFreeContourSet(contours);
        rcFreePolyMesh(polygons);
        rcFreePolyMeshDetail(detail);
        rcFree(areas);
    }
};

void *bulk = nullptr;
int32_t bulk_bytes = 0;
Mesh **meshes = nullptr;
int mesh_count = 0;
bool reaches_end = false;

// Marks the triangles that face up enough to walk on. Recast's own computes the limit with cosf, whose last bit differs between C libraries.
void mark(const float *points, const int *indices, int count, float walkable_normal_y, unsigned char *areas)
{
    for (int i = 0; i < count; i++) {
        const float *a = points + 3 * indices[3 * i], *b = points + 3 * indices[3 * i + 1], *c = points + 3 * indices[3 * i + 2];
        float e0[3], e1[3], n[3];
        rcVsub(e0, b, a);
        rcVsub(e1, c, a);
        rcVcross(n, e0, e1);
        float length = sqrtf(n[0] * n[0] + n[1] * n[1] + n[2] * n[2]);
        areas[i] = length > 0 && n[1] >= walkable_normal_y * length ? RC_WALKABLE_AREA : RC_NULL_AREA;
    }
}

// Recast's recipe for one tile, as its sample's Sample_SoloMesh, for a body in world units.
bool build(const float *points, int point_count, const int *indices, int triangle_count, float radius, float height, float step_height,
           float walkable_normal_y, unsigned char **data, int *size)
{
    Build b;
    rcConfig c;
    memset(&c, 0, sizeof(c));
    // Cells a third of the radius across and half that high, Recast's advice.
    c.cs = radius / 3.0f;
    c.ch = c.cs / 2.0f;
    c.walkableHeight = rcMax(3, (int)ceilf(height / c.ch));
    // Rounded up, as each surface's top is rounded up to a whole cell.
    c.walkableClimb = (int)ceilf(step_height / c.ch);
    c.walkableRadius = (int)ceilf(radius / c.cs);
    c.maxEdgeLen = (int)(12.0f / c.cs);
    c.maxSimplificationError = 1.3f;
    // In cells, so in proportion to the body: ground under 3 of its widths across is dropped, and regions under 9 are merged.
    c.minRegionArea = 18 * 18;
    c.mergeRegionArea = 54 * 54;
    c.maxVertsPerPoly = DT_VERTS_PER_POLYGON;
    c.detailSampleDist = 6.0f * c.cs;
    c.detailSampleMaxError = c.ch;
    rcCalcBounds(points, point_count, c.bmin, c.bmax);
    rcCalcGridSize(c.bmin, c.bmax, c.cs, &c.width, &c.height);

    b.heightfield = rcAllocHeightfield();
    b.areas = (unsigned char *)rcAlloc((size_t)triangle_count, RC_ALLOC_TEMP);
    if (b.heightfield == nullptr || b.areas == nullptr ||
        !rcCreateHeightfield(&b.context, *b.heightfield, c.width, c.height, c.bmin, c.bmax, c.cs, c.ch)) {
        return false;
    }
    mark(points, indices, triangle_count, walkable_normal_y, b.areas);
    if (!rcRasterizeTriangles(&b.context, points, point_count, indices, b.areas, triangle_count, *b.heightfield, c.walkableClimb)) return false;
    rcFilterLowHangingWalkableObstacles(&b.context, c.walkableClimb, *b.heightfield);
    rcFilterLedgeSpans(&b.context, c.walkableHeight, c.walkableClimb, *b.heightfield);
    rcFilterWalkableLowHeightSpans(&b.context, c.walkableHeight, *b.heightfield);

    b.compact = rcAllocCompactHeightfield();
    if (b.compact == nullptr || !rcBuildCompactHeightfield(&b.context, c.walkableHeight, c.walkableClimb, *b.heightfield, *b.compact) ||
        !rcErodeWalkableArea(&b.context, c.walkableRadius, *b.compact) || !rcBuildDistanceField(&b.context, *b.compact) ||
        !rcBuildRegions(&b.context, *b.compact, 0, c.minRegionArea, c.mergeRegionArea)) {
        return false;
    }
    b.contours = rcAllocContourSet();
    b.polygons = rcAllocPolyMesh();
    b.detail = rcAllocPolyMeshDetail();
    if (b.contours == nullptr || b.polygons == nullptr || b.detail == nullptr ||
        !rcBuildContours(&b.context, *b.compact, c.maxSimplificationError, c.maxEdgeLen, *b.contours) ||
        !rcBuildPolyMesh(&b.context, *b.contours, c.maxVertsPerPoly, *b.polygons) || b.polygons->npolys == 0 ||
        !rcBuildPolyMeshDetail(&b.context, *b.polygons, *b.compact, c.detailSampleDist, c.detailSampleMaxError, *b.detail)) {
        return false;
    }
    for (int i = 0; i < b.polygons->npolys; i++) b.polygons->flags[i] = 1; // each may be walked on

    dtNavMeshCreateParams p;
    memset(&p, 0, sizeof(p));
    p.verts = b.polygons->verts;
    p.vertCount = b.polygons->nverts;
    p.polys = b.polygons->polys;
    p.polyAreas = b.polygons->areas;
    p.polyFlags = b.polygons->flags;
    p.polyCount = b.polygons->npolys;
    p.nvp = b.polygons->nvp;
    p.detailMeshes = b.detail->meshes;
    p.detailVerts = b.detail->verts;
    p.detailVertsCount = b.detail->nverts;
    p.detailTris = b.detail->tris;
    p.detailTriCount = b.detail->ntris;
    p.walkableHeight = height;
    p.walkableRadius = radius;
    p.walkableClimb = step_height;
    rcVcopy(p.bmin, b.polygons->bmin);
    rcVcopy(p.bmax, b.polygons->bmax);
    p.cs = c.cs;
    p.ch = c.ch;
    p.buildBvTree = true;
    return dtCreateNavMeshData(&p, data, size);
}

Mesh *at(int32_t mesh) { return mesh >= 0 && mesh < mesh_count ? meshes[mesh] : nullptr; }

} // namespace

extern "C" void *hr_bulk(int32_t bytes)
{
    if (bytes > bulk_bytes) {
        free(bulk);
        bulk = malloc((size_t)bytes);
        bulk_bytes = bulk != nullptr ? bytes : 0;
    }
    return bulk;
}

extern "C" int32_t hr_mesh_build(int32_t point_count, int32_t triangle_count, float radius, float height, float step_height,
                                 float walkable_normal_y)
{
    unsigned char *data = nullptr;
    int size = 0;
    const float *points = (const float *)bulk;
    if (point_count < 3 || triangle_count < 1 || bulk == nullptr) return -1;
    if (!build(points, point_count, (const int *)(points + 3 * point_count), triangle_count, radius, height, step_height,
               walkable_normal_y, &data, &size)) {
        return -1;
    }
    Mesh *m = new (std::nothrow) Mesh();
    if (m != nullptr) {
        m->mesh = dtAllocNavMesh();
        m->query = dtAllocNavMeshQuery();
    }
    if (m == nullptr || m->mesh == nullptr || m->query == nullptr || dtStatusFailed(m->mesh->init(data, size, DT_TILE_FREE_DATA))) {
        dtFree(data);
        delete m;
        return -1;
    }
    if (dtStatusFailed(m->query->init(m->mesh, kSearch))) {
        delete m;
        return -1;
    }
    const dtMeshHeader *header = ((const dtNavMesh *)m->mesh)->getTile(0)->header;
    m->reach[0] = m->reach[2] = 2.0f * radius;
    m->reach[1] = height;
    for (int i = 0; i < 3; i++) m->all[i] = header->bmax[i] - header->bmin[i];

    int slot = 0;
    while (slot < mesh_count && meshes[slot] != nullptr) slot++;
    if (slot == mesh_count) {
        Mesh **grown = (Mesh **)realloc(meshes, sizeof(Mesh *) * (size_t)(mesh_count + 8));
        if (grown == nullptr) {
            delete m;
            return -1;
        }
        meshes = grown;
        for (int i = 0; i < 8; i++) meshes[mesh_count + i] = nullptr;
        mesh_count += 8;
    }
    meshes[slot] = m;
    return slot;
}

extern "C" void hr_mesh_dispose(int32_t mesh)
{
    Mesh *m = at(mesh);
    if (m == nullptr) return;
    delete m;
    meshes[mesh] = nullptr;
}

extern "C" int32_t hr_mesh_find_path(int32_t mesh, float from_x, float from_y, float from_z, float to_x, float to_y, float to_z)
{
    static dtPolyRef path[kPolygons], refs[kPolygons];
    Mesh *m = at(mesh);
    const float from[3] = {from_x, from_y, from_z}, to[3] = {to_x, to_y, to_z};
    dtPolyRef start = 0, end = 0;
    float start_at[3], end_at[3];
    int polygons = 0, corners = 0;
    reaches_end = false;
    if (m == nullptr || !dtVisfinite(from) || !dtVisfinite(to)) return 0;
    float *points = (float *)hr_bulk(3 * kPolygons * (int32_t)sizeof(float));
    if (points == nullptr) return 0;
    if (dtStatusFailed(m->query->findNearestPoly(from, m->reach, &m->filter, &start, start_at)) || start == 0) return 0;
    if (dtStatusFailed(m->query->findNearestPoly(to, m->reach, &m->filter, &end, end_at)) || end == 0) {
        // Further from the mesh: the nearest place of the whole mesh, from the end moved into its box so the box searched reaches it.
        const dtMeshHeader *header = ((const dtNavMesh *)m->mesh)->getTile(0)->header;
        float inside[3];
        for (int i = 0; i < 3; i++) inside[i] = dtClamp(to[i], header->bmin[i], header->bmax[i]);
        if (dtStatusFailed(m->query->findNearestPoly(inside, m->all, &m->filter, &end, end_at)) || end == 0) return 0;
    }
    if (dtStatusFailed(m->query->findPath(start, end, start_at, end_at, &m->filter, path, &polygons, kPolygons)) || polygons == 0) return 0;
    reaches_end = path[polygons - 1] == end;
    if (!reaches_end) {
        float nearest[3];
        m->query->closestPointOnPoly(path[polygons - 1], end_at, nearest, nullptr);
        dtVcopy(end_at, nearest);
    }
    dtStatus status = m->query->findStraightPath(start_at, end_at, path, polygons, points, nullptr, refs, &corners, kPolygons);
    if (dtStatusFailed(status)) return 0;
    if (dtStatusDetail(status, DT_BUFFER_TOO_SMALL)) reaches_end = false;
    // Each corner's height on the ground, rather than along its polygon's edge.
    for (int i = 0; i < corners; i++) {
        float y = 0;
        dtPolyRef ref = refs[i] != 0 ? refs[i] : path[polygons - 1];
        if (dtStatusSucceed(m->query->getPolyHeight(ref, points + 3 * i, &y))) points[3 * i + 1] = y;
    }
    return corners;
}

extern "C" int32_t hr_path_reaches_end(void) { return reaches_end ? 1 : 0; }
