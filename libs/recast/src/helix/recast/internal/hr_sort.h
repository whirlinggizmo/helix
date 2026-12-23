/* Included first in every source of Recast, Detour and helix-recast (tools/gen_recast.py): their qsort is hr_qsort (hr.cpp), which leaves
   equal elements in their order, and their cosf and sinf are hr_cosf and hr_sinf. The C libraries' own differ in those, so a mesh or a
   velocity would differ between targets. */
#ifndef HR_SORT_H
#define HR_SORT_H

#include <math.h>
#include <stdlib.h>

#include <cmath>

extern "C" void hr_qsort(void *items, size_t count, size_t size, int (*compare)(const void *, const void *));
#define qsort hr_qsort
extern "C" float hr_cosf(float angle);
extern "C" float hr_sinf(float angle);
#define cosf hr_cosf
#define sinf hr_sinf

#endif
