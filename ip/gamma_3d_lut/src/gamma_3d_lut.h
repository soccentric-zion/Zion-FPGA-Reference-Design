////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_GAMMA_3D_LUT_H
#define ZION_GAMMA_3D_LUT_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* gamma_3d_lut driver instance. */
typedef struct {
    uintptr_t base;
} zion_gamma_3d_lut_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_gamma_3d_lut_init(zion_gamma_3d_lut_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_GAMMA_3D_LUT_H */
