////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_PWM_W_INT_H
#define ZION_PWM_W_INT_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* PWM_w_Int driver instance. */
typedef struct {
    volatile zion_pwm_w_int_regs_t *regs;
    uintptr_t base;
} zion_pwm_w_int_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_pwm_w_int_init(zion_pwm_w_int_t *dev, uintptr_t base);

/* Raw register access, bounds-checked against the block size and 4-byte aligned. */
uint32_t zion_pwm_w_int_read_reg(const zion_pwm_w_int_t *dev, uint32_t offset);
void zion_pwm_w_int_write_reg(zion_pwm_w_int_t *dev, uint32_t offset, uint32_t value);
void zion_pwm_w_int_reg_modify(zion_pwm_w_int_t *dev, uint32_t offset, uint32_t mask, uint32_t value);

/* Core-specific convenience helpers. */
uint32_t zion_pwm_w_int_read_duty_cycle(const zion_pwm_w_int_t *dev);
void zion_pwm_w_int_set_duty_cycle(zion_pwm_w_int_t *dev, uint32_t duty_cycle);

#ifdef __cplusplus
}
#endif

#endif /* ZION_PWM_W_INT_H */
