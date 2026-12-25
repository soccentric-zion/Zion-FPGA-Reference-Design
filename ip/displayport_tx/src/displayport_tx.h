////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_DISPLAYPORT_TX_H
#define ZION_DISPLAYPORT_TX_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* displayport_tx driver instance. */
typedef struct {
    uintptr_t base;
} zion_displayport_tx_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_displayport_tx_init(zion_displayport_tx_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_DISPLAYPORT_TX_H */
