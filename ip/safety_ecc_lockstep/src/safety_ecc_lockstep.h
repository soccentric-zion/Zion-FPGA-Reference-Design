////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_SAFETY_ECC_LOCKSTEP_H
#define ZION_SAFETY_ECC_LOCKSTEP_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* safety_ecc_lockstep driver instance. */
typedef struct {
    uintptr_t base;
} zion_safety_ecc_lockstep_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_safety_ecc_lockstep_init(zion_safety_ecc_lockstep_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_SAFETY_ECC_LOCKSTEP_H */
