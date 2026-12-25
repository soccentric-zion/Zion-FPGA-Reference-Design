////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_VIDEO_IN_TO_AXIS_H
#define ZION_VIDEO_IN_TO_AXIS_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* video_in_to_axis driver instance. */
typedef struct {
    uintptr_t base;
} zion_video_in_to_axis_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_video_in_to_axis_init(zion_video_in_to_axis_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_VIDEO_IN_TO_AXIS_H */
