////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_INDUSTRIAL_TSN_FIELDBUS_H
#define ZION_INDUSTRIAL_TSN_FIELDBUS_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* industrial_tsn_fieldbus driver instance. */
typedef struct {
    uintptr_t base;
} zion_industrial_tsn_fieldbus_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_industrial_tsn_fieldbus_init(zion_industrial_tsn_fieldbus_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_INDUSTRIAL_TSN_FIELDBUS_H */
