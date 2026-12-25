////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_TCM_RECEIVER_H
#define ZION_TCM_RECEIVER_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* tcm_receiver driver instance. */
typedef struct {
    volatile zion_tcm_receiver_regs_t *regs;
    uintptr_t base;
} zion_tcm_receiver_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_tcm_receiver_init(zion_tcm_receiver_t *dev, uintptr_t base);

/* Raw register access, bounds-checked against the block size and 4-byte aligned. */
uint32_t zion_tcm_receiver_read_reg(const zion_tcm_receiver_t *dev, uint32_t offset);
void zion_tcm_receiver_write_reg(zion_tcm_receiver_t *dev, uint32_t offset, uint32_t value);
void zion_tcm_receiver_reg_modify(zion_tcm_receiver_t *dev, uint32_t offset, uint32_t mask, uint32_t value);

/* Core-specific convenience helpers. */
void zion_tcm_receiver_set_iserdes_reset(zion_tcm_receiver_t *dev, int assert_reset);

#ifdef __cplusplus
}
#endif

#endif /* ZION_TCM_RECEIVER_H */
