////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_AXI_IIC_H
#define ZION_AXI_IIC_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* axi_iic driver instance. */
typedef struct {
    uintptr_t base;
} zion_axi_iic_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_axi_iic_init(zion_axi_iic_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_AXI_IIC_H */
