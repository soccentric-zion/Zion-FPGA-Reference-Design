////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_AURORA_8B10B_64B66B_H
#define ZION_AURORA_8B10B_64B66B_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* aurora_8b10b_64b66b driver instance. */
typedef struct {
    uintptr_t base;
} zion_aurora_8b10b_64b66b_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_aurora_8b10b_64b66b_init(zion_aurora_8b10b_64b66b_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_AURORA_8B10B_64B66B_H */
