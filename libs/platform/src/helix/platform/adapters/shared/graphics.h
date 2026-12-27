#ifndef HELIX_GRAPHICS_H
#define HELIX_GRAPHICS_H
#include <stdint.h>
/* The graphics calls every native graphics adapter's C implements (sokol_gfx's, SDL_GPU's), which NativeGraphics converts to IGraphics
   through GraphicsDeviceBridge. Handles are nonzero; 0 from a call that creates a resource, or from an int-returning call, means it
   refused. Each adapter's own header adds its setup, dispose and program creation, which differ in what they accept. */
/* The bits a handle may use: NativeGraphics places the resource's kind above them (GraphicsHandle), and removes it before a handle
   returns here. */
#define HELIX_HANDLE_MASK 0x0fffffffu
/* IGraphics' limits (PipelineDesc): the vertex buffers a pipeline reads, and its attributes across them, each at a slot below that many. */
#define HELIX_MAX_VERTEX_BUFFERS 8
#define HELIX_MAX_VERTEX_ATTRIBUTES 16
/* helix.platform.VertexFormat's formats, by number: Float1 to Float4, UByte4Norm, Byte4Norm, UShort2Norm, Short2Norm, UShort4Norm,
   Short4Norm, Half2, Half4. Each one's bytes in a record, 0 for a number that isn't a format's. */
#define HELIX_VERTEX_FORMATS 12
static inline int helix_vertex_format_bytes(int format){static const int bytes[HELIX_VERTEX_FORMATS]={4,8,12,16,4,4,4,4,8,8,4,8};return format>=0&&format<HELIX_VERTEX_FORMATS?bytes[format]:0;}
#ifdef __cplusplus
extern "C" {
#endif
uint32_t helix_texture(int w,int h,const void *data,int bytes,int levels,int format);uint32_t helix_mipmapped_texture(int w,int h,const void *data,int bytes);int helix_can_sample(int format);int helix_msaa_samples(void);int helix_max_msaa_samples(void);const char *helix_device_info(int field);uint32_t helix_cube_texture(int size,const void *data,int bytes,int levels,int format);uint32_t helix_data_texture(int w,int h);int helix_update_texture(uint32_t texture,int x,int y,int w,int h,const void *data,int bytes);
uint32_t helix_buffer(int capacity);uint32_t helix_static_buffer(const void *data,int bytes,int index);uint32_t helix_pipeline(const int *desc,int count);
int helix_update(uint32_t buffer,const void *data,int bytes);int helix_append(uint32_t buffer,const void *data,int bytes);uint32_t helix_target(int w,int h,int format,int depth,int asked_samples,int bottom);uint32_t helix_target_depth(uint32_t target);int helix_can_render(int format);int helix_max_target_samples(int format);uint32_t helix_shadow_map(int size,int layers);int helix_begin_shadow(uint32_t map,int layer);uint32_t helix_texture_array(int w,int h,int layers,int levels);int helix_begin_array(uint32_t array,int layer,int level,float red,float green,float blue,float alpha);int helix_begin_target(uint32_t target,float red,float green,float blue,float alpha);int helix_resume_target(uint32_t target);int helix_end_target(void);
int helix_begin(int width,int height,uint32_t color);int helix_viewport(int x,int y,int w,int h);
int helix_draw(uint32_t pipeline,const uint32_t *buffers,const int *offsets,int buffer_count,uint32_t indices,int first,int count,int first_instance,int instance_count,
 const uint32_t *textures,const int *samplings,int texture_count,const void *uniforms,int uniform_bytes);
void helix_end(void);void helix_present(void);int helix_dispose_resource(int kind,uint32_t handle);
/* The bytes the buffers (kind 0) or textures (1) alive store on the GPU, as created, without the GPU's own padding. */
double helix_gpu_bytes(int kind);
int helix_scissor(int x,int y,int w,int h,int on);int helix_read_width(uint32_t target);int helix_read_height(uint32_t target);int helix_read_pixels(uint32_t target,unsigned char *out);
#ifdef __cplusplus
}
#endif
#endif
