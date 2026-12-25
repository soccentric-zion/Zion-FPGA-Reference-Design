////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_VITIS_VISION_ACCEL_H
#define ZION_VITIS_VISION_ACCEL_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* vitis_vision_accel driver instance. */
typedef struct {
    uintptr_t base;
} zion_vitis_vision_accel_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_vitis_vision_accel_init(zion_vitis_vision_accel_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_VITIS_VISION_ACCEL_H */
