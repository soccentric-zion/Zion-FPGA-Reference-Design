////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_XILINX_PCIE_2_1_EP_7X_H
#define ZION_XILINX_PCIE_2_1_EP_7X_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* xilinx_pcie_2_1_ep_7x driver instance. */
typedef struct {
    uintptr_t base;
} zion_xilinx_pcie_2_1_ep_7x_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_xilinx_pcie_2_1_ep_7x_init(zion_xilinx_pcie_2_1_ep_7x_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_XILINX_PCIE_2_1_EP_7X_H */
