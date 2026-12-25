////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_DDS_COMPILER_H
#define ZION_DDS_COMPILER_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* dds_compiler driver instance. */
typedef struct {
    uintptr_t base;
} zion_dds_compiler_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_dds_compiler_init(zion_dds_compiler_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_DDS_COMPILER_H */
