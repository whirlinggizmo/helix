#ifndef HELIX_SDL3_H
#define HELIX_SDL3_H
#ifdef __cplusplus
extern "C" {
#endif
/* What SDL3's adapters share: the one window (with a GL context for the GL graphics adapter, or without one for SDL_GPU's), whether it
   has the keyboard and the files last dropped on it (detected by the events adapter, returned by the window adapter), the clock and the
   application's facts. */
int helix_sdl3_open(int sample_count,int with_gl,int vsync,int transparent);
void helix_sdl3_set_vsync(int vsync);
void helix_sdl3_close(void);
void *helix_sdl3_window(void);
int helix_sdl3_is_open(void);
int helix_sdl3_focused(void);
void helix_sdl3_set_focused(int focused);
void helix_sdl3_drop_clear(void);
void helix_sdl3_drop_add(const char *path);
int helix_sdl3_dropped_count(void);
const char *helix_sdl3_dropped_path(int index);
const char *helix_sdl3_platform(void);
const char *helix_sdl3_getenv(const char *name);
int helix_sdl3_open_url(const char *url);
const char *helix_sdl3_base_path(void);
double helix_sdl3_time(void);
/* The bytes of memory the process occupies now (its resident set, or working set), 0 where the OS can't be queried. */
double helix_sdl3_memory_bytes(void);
const char *helix_sdl3_os_directory(int which);
void helix_sdl3_name_app(const char *name);
#ifdef __cplusplus
}
#endif
#endif
