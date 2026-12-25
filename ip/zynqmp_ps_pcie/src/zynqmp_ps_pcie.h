////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_ZYNQMP_PS_PCIE_H
#define ZION_ZYNQMP_PS_PCIE_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* zynqmp_ps_pcie driver instance. */
typedef struct {
    uintptr_t base;
} zion_zynqmp_ps_pcie_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_zynqmp_ps_pcie_init(zion_zynqmp_ps_pcie_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_ZYNQMP_PS_PCIE_H */
