////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_V_OSD_V6_0_H
#define ZION_V_OSD_V6_0_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* v_osd_v6_0 driver instance. */
typedef struct {
    volatile zion_v_osd_v6_0_regs_t *regs;
    uintptr_t base;
} zion_v_osd_v6_0_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_v_osd_v6_0_init(zion_v_osd_v6_0_t *dev, uintptr_t base);

/* Raw register access, bounds-checked against the block size and 4-byte aligned. */
uint32_t zion_v_osd_v6_0_read_reg(const zion_v_osd_v6_0_t *dev, uint32_t offset);
void zion_v_osd_v6_0_write_reg(zion_v_osd_v6_0_t *dev, uint32_t offset, uint32_t value);
void zion_v_osd_v6_0_reg_modify(zion_v_osd_v6_0_t *dev, uint32_t offset, uint32_t mask, uint32_t value);

#ifdef __cplusplus
}
#endif

#endif /* ZION_V_OSD_V6_0_H */
