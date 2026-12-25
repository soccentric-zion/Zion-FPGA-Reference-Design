////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_SYSGEN_PDM_FILT_V1_0_H
#define ZION_SYSGEN_PDM_FILT_V1_0_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* SysGen_pdm_filt_v1_0 driver instance. */
typedef struct {
    uintptr_t base;
} zion_sysgen_pdm_filt_v1_0_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_sysgen_pdm_filt_v1_0_init(zion_sysgen_pdm_filt_v1_0_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_SYSGEN_PDM_FILT_V1_0_H */
