////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_REG_MAP_H
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_REG_MAP_H

#include <stdint.h>

/* Register map for the xilinx.com_user_alpha_control_1.0 AXI4-Lite core.
 */
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_HAS_MMIO 1u
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_IS_SCAFFOLD 0u
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_REG_MAP_COMPLETE 1u
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_REG_SPACE_SIZE 0x10u

/* 0x00 (rw): Alpha blend value driven on the alpha output port. */
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_ALPHA_OFFSET 0x00u
/*   [7:0] Alpha value (C_DATAWIDTH=8 default). */
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_ALPHA_ALPHA_SHIFT 0u
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_ALPHA_ALPHA_MASK 0x000000ffu
/* 0x04 (rw): YUV ordering mode fed to the video pipeline. */
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_YUV_ORDER_OFFSET 0x04u
/*   [7:0] YUV order mode. */
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_YUV_ORDER_YUV_ORDER_SHIFT 0u
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_YUV_ORDER_YUV_ORDER_MASK 0x000000ffu
/* 0x08 (rw): Reserved AXI register (stored, not connected). */
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_RESERVED_08_OFFSET 0x08u
/* 0x0c (rw): Reserved AXI register (stored, not connected). */
#define ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_RESERVED_0C_OFFSET 0x0cu

/* Memory-mapped AXI4-Lite register block (0x10 bytes). */
typedef struct {
    volatile uint32_t alpha; /* 0x00 (rw): Alpha blend value driven on the alpha output port. */
    volatile uint32_t yuv_order; /* 0x04 (rw): YUV ordering mode fed to the video pipeline. */
    volatile uint32_t reserved_08; /* 0x08: Reserved AXI register (stored, not connected). */
    volatile uint32_t reserved_0c; /* 0x0c: Reserved AXI register (stored, not connected). */
} zion_xilinx_com_user_alpha_control_1_0_regs_t;

#if defined(__STDC_VERSION__) && __STDC_VERSION__ >= 201112L
_Static_assert(sizeof(zion_xilinx_com_user_alpha_control_1_0_regs_t) == ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_REG_SPACE_SIZE,
               "xilinx.com_user_alpha_control_1.0 register map size mismatch");
#endif

#endif /* ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_REG_MAP_H */
