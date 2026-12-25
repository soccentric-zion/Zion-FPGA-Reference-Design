////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_H
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* xilinx.com_user_alpha_control_1.0 driver instance. */
typedef struct {
    volatile zion_xilinx_com_user_alpha_control_1_0_regs_t *regs;
    uintptr_t base;
} zion_xilinx_com_user_alpha_control_1_0_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_xilinx_com_user_alpha_control_1_0_init(zion_xilinx_com_user_alpha_control_1_0_t *dev, uintptr_t base);

/* Raw register access, bounds-checked against the block size and 4-byte aligned. */
uint32_t zion_xilinx_com_user_alpha_control_1_0_read_reg(const zion_xilinx_com_user_alpha_control_1_0_t *dev, uint32_t offset);
void zion_xilinx_com_user_alpha_control_1_0_write_reg(zion_xilinx_com_user_alpha_control_1_0_t *dev, uint32_t offset, uint32_t value);
void zion_xilinx_com_user_alpha_control_1_0_reg_modify(zion_xilinx_com_user_alpha_control_1_0_t *dev, uint32_t offset, uint32_t mask, uint32_t value);

/* Core-specific convenience helpers. */
uint32_t zion_xilinx_com_user_alpha_control_1_0_read_alpha(const zion_xilinx_com_user_alpha_control_1_0_t *dev);
void zion_xilinx_com_user_alpha_control_1_0_set_alpha(zion_xilinx_com_user_alpha_control_1_0_t *dev, uint32_t alpha);
uint32_t zion_xilinx_com_user_alpha_control_1_0_read_yuv_order(const zion_xilinx_com_user_alpha_control_1_0_t *dev);
void zion_xilinx_com_user_alpha_control_1_0_set_yuv_order(zion_xilinx_com_user_alpha_control_1_0_t *dev, uint32_t order);

#ifdef __cplusplus
}
#endif

#endif /* ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_H */
