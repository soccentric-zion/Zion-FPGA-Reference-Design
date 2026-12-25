////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_SIGNAL_DUPLICATION_BLOCK_H
#define ZION_SIGNAL_DUPLICATION_BLOCK_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* signal_duplication_block driver instance. */
typedef struct {
    uintptr_t base;
} zion_signal_duplication_block_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_signal_duplication_block_init(zion_signal_duplication_block_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_SIGNAL_DUPLICATION_BLOCK_H */
