////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_AXI_PERFORMANCE_MONITOR_H
#define ZION_AXI_PERFORMANCE_MONITOR_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* axi_performance_monitor driver instance. */
typedef struct {
    uintptr_t base;
} zion_axi_performance_monitor_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_axi_performance_monitor_init(zion_axi_performance_monitor_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_AXI_PERFORMANCE_MONITOR_H */
