////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_VITIS_AI_DPU_B3136_B1024_H
#define ZION_VITIS_AI_DPU_B3136_B1024_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* vitis_ai_dpu_b3136_b1024 driver instance. */
typedef struct {
    uintptr_t base;
} zion_vitis_ai_dpu_b3136_b1024_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_vitis_ai_dpu_b3136_b1024_init(zion_vitis_ai_dpu_b3136_b1024_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_VITIS_AI_DPU_B3136_B1024_H */
