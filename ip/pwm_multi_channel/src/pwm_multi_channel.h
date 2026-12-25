////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_PWM_MULTI_CHANNEL_H
#define ZION_PWM_MULTI_CHANNEL_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* pwm_multi_channel driver instance. */
typedef struct {
    uintptr_t base;
} zion_pwm_multi_channel_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_pwm_multi_channel_init(zion_pwm_multi_channel_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_PWM_MULTI_CHANNEL_H */
