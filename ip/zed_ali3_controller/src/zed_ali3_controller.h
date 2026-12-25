////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_ZED_ALI3_CONTROLLER_H
#define ZION_ZED_ALI3_CONTROLLER_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* zed_ali3_controller driver instance. */
typedef struct {
    uintptr_t base;
} zion_zed_ali3_controller_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_zed_ali3_controller_init(zion_zed_ali3_controller_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_ZED_ALI3_CONTROLLER_H */
