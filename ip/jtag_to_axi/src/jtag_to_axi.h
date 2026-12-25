////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_JTAG_TO_AXI_H
#define ZION_JTAG_TO_AXI_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* jtag_to_axi driver instance. */
typedef struct {
    uintptr_t base;
} zion_jtag_to_axi_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_jtag_to_axi_init(zion_jtag_to_axi_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_JTAG_TO_AXI_H */
