////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_ETHERNET_10G_25G_H
#define ZION_ETHERNET_10G_25G_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* ethernet_10g_25g driver instance. */
typedef struct {
    uintptr_t base;
} zion_ethernet_10g_25g_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_ethernet_10g_25g_init(zion_ethernet_10g_25g_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_ETHERNET_10G_25G_H */
