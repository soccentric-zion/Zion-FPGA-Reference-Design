////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_V_OSD_V6_0_REG_MAP_H
#define ZION_V_OSD_V6_0_REG_MAP_H

#include <stdint.h>

/* Register map for the v_osd_v6_0 AXI4-Lite core.
 *
 * The packaged v_osd_v6_0 shell exposes an AXI4-Lite control port, but the licensed
 * register map is not present in this repository (see the Xilinx v_osd v6.0 PG).
 * Only the raw MMIO helpers are provided until the register definition is added.
 */
#define ZION_V_OSD_V6_0_HAS_MMIO 1u
#define ZION_V_OSD_V6_0_IS_SCAFFOLD 0u
#define ZION_V_OSD_V6_0_REG_MAP_COMPLETE 0u
#define ZION_V_OSD_V6_0_REG_SPACE_SIZE 0x1000u


/* No named registers defined in this repository (see note above). */
typedef struct { volatile uint32_t raw[1024]; } zion_v_osd_v6_0_regs_t;
#if defined(__STDC_VERSION__) && __STDC_VERSION__ >= 201112L
_Static_assert(sizeof(zion_v_osd_v6_0_regs_t) == ZION_V_OSD_V6_0_REG_SPACE_SIZE,
               "v_osd_v6_0 register map size mismatch");
#endif

#endif /* ZION_V_OSD_V6_0_REG_MAP_H */
