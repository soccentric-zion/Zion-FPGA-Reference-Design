////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_HDMI_TX_SUBSYSTEM_H
#define ZION_HDMI_TX_SUBSYSTEM_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* hdmi_tx_subsystem driver instance. */
typedef struct {
    uintptr_t base;
} zion_hdmi_tx_subsystem_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_hdmi_tx_subsystem_init(zion_hdmi_tx_subsystem_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_HDMI_TX_SUBSYSTEM_H */
