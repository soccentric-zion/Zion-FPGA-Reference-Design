////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_TCM_RECEIVER_REG_MAP_H
#define ZION_TCM_RECEIVER_REG_MAP_H

#include <stdint.h>

/* Register map for the tcm_receiver AXI4-Lite core.
 */
#define ZION_TCM_RECEIVER_HAS_MMIO 1u
#define ZION_TCM_RECEIVER_IS_SCAFFOLD 0u
#define ZION_TCM_RECEIVER_REG_MAP_COMPLETE 1u
#define ZION_TCM_RECEIVER_REG_SPACE_SIZE 0x10u

/* 0x00 (rw): TCM receiver control. */
#define ZION_TCM_RECEIVER_CONTROL_OFFSET 0x00u
/*   [0:0] Assert ISERDES/core reset. */
#define ZION_TCM_RECEIVER_CONTROL_ISERDES_RESET_SHIFT 0u
#define ZION_TCM_RECEIVER_CONTROL_ISERDES_RESET_MASK 0x00000001u
/* 0x04 (rw): Reserved AXI register (stored, not connected). */
#define ZION_TCM_RECEIVER_RESERVED_04_OFFSET 0x04u
/* 0x08 (rw): Reserved AXI register (stored, not connected). */
#define ZION_TCM_RECEIVER_RESERVED_08_OFFSET 0x08u
/* 0x0c (rw): Reserved AXI register (stored, not connected). */
#define ZION_TCM_RECEIVER_RESERVED_0C_OFFSET 0x0cu

/* Memory-mapped AXI4-Lite register block (0x10 bytes). */
typedef struct {
    volatile uint32_t control; /* 0x00 (rw): TCM receiver control. */
    volatile uint32_t reserved_04; /* 0x04: Reserved AXI register (stored, not connected). */
    volatile uint32_t reserved_08; /* 0x08: Reserved AXI register (stored, not connected). */
    volatile uint32_t reserved_0c; /* 0x0c: Reserved AXI register (stored, not connected). */
} zion_tcm_receiver_regs_t;

#if defined(__STDC_VERSION__) && __STDC_VERSION__ >= 201112L
_Static_assert(sizeof(zion_tcm_receiver_regs_t) == ZION_TCM_RECEIVER_REG_SPACE_SIZE,
               "tcm_receiver register map size mismatch");
#endif

#endif /* ZION_TCM_RECEIVER_REG_MAP_H */
