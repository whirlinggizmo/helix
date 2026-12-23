/* Included first in every source of Recast, Detour and helix-recast (tools/gen_recast.py): their qsort is hr_qsort (hr.cpp), which leaves
   equal elements in their order. The C libraries' own sorts differ in that, so a mesh would differ between targets. */
#ifndef HR_SORT_H
#define HR_SORT_H

#include <stdlib.h>

extern "C" void hr_qsort(void *items, size_t count, size_t size, int (*compare)(const void *, const void *));
#define qsort hr_qsort

#endif
