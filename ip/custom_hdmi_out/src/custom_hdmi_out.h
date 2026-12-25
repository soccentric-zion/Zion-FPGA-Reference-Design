////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_CUSTOM_HDMI_OUT_H
#define ZION_CUSTOM_HDMI_OUT_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* custom_hdmi_out driver instance. */
typedef struct {
    uintptr_t base;
} zion_custom_hdmi_out_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_custom_hdmi_out_init(zion_custom_hdmi_out_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_CUSTOM_HDMI_OUT_H */
