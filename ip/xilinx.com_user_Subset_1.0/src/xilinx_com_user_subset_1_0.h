////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_XILINX_COM_USER_SUBSET_1_0_H
#define ZION_XILINX_COM_USER_SUBSET_1_0_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* xilinx.com_user_Subset_1.0 driver instance. */
typedef struct {
    uintptr_t base;
} zion_xilinx_com_user_subset_1_0_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_xilinx_com_user_subset_1_0_init(zion_xilinx_com_user_subset_1_0_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_XILINX_COM_USER_SUBSET_1_0_H */
