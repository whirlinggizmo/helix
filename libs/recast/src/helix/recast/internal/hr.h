/* helix-recast's C ABI over Recast and Detour: flat calls of numbers alone, the same natively (hxcpp) and in recast.wasm.

   Arrays cross through hr_bulk's buffer, which grows to what a call requests. A navigation mesh is a handle, an index into a table here,
   and -1 is one that couldn't be built. */
#ifndef HR_H
#define HR_H

#include <stdint.h>

#ifdef __EMSCRIPTEN__
#define HR_API __attribute__((used, visibility("default")))
#else
#define HR_API
#endif

#ifdef __cplusplus
extern "C" {
#endif

/* The bulk buffer, at least this large. Its contents aren't retained when it grows. */
HR_API void *hr_bulk(int32_t bytes);

/* Builds a mesh from the bulk buffer: point_count times x, y, z floats, then triangle_count times three int32 corners. The least y of a
   walkable triangle's normal is walkable_normal_y. */
HR_API int32_t hr_mesh_build(int32_t point_count, int32_t triangle_count, float radius, float height, float step_height,
                             float walkable_normal_y);
HR_API void hr_mesh_dispose(int32_t mesh);

/* Finds a path, writes its corners to the bulk buffer as x, y, z floats, and returns their count, 0 without one. Whether it leads
   only part of the way is hr_path_is_partial's until the next call. */
HR_API int32_t hr_mesh_find_path(int32_t mesh, float from_x, float from_y, float from_z, float to_x, float to_y, float to_z);
HR_API int32_t hr_path_is_partial(void);

/* A crowd: many bodies on one mesh, kept so that the walls near each are looked up again only after it moved. hr_crowd_compute reads
   HR_BODY floats a body from the bulk buffer: its place x, y, z, its velocity x, z, the velocity it would have alone x, z, its radius,
   and whether it goes around the others (0 or 1). It writes the velocity it is to have, x, z, after them. */
#define HR_BODY 11
HR_API int32_t hr_crowd_create(int32_t mesh);
HR_API void hr_crowd_compute(int32_t crowd, int32_t count);
HR_API void hr_crowd_dispose(int32_t crowd);

#ifdef __cplusplus
}
#endif

#endif
