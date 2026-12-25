////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_TRNG_PUF_H
#define ZION_TRNG_PUF_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* trng_puf driver instance. */
typedef struct {
    uintptr_t base;
} zion_trng_puf_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_trng_puf_init(zion_trng_puf_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_TRNG_PUF_H */
