////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#include "pwm_w_int.h"

int zion_pwm_w_int_init(zion_pwm_w_int_t *dev, uintptr_t base)
{
    if (dev == 0) {
        return -1;
    }
    dev->base = base;
    dev->regs = (volatile zion_pwm_w_int_regs_t *)(uintptr_t)base;
    return 0;
}

static int zion_pwm_w_int_offset_ok(uint32_t offset)
{
    return ((offset & 3u) == 0u) && (offset < ZION_PWM_W_INT_REG_SPACE_SIZE);
}

uint32_t zion_pwm_w_int_read_reg(const zion_pwm_w_int_t *dev, uint32_t offset)
{
    if ((dev == 0) || (dev->regs == 0) || !zion_pwm_w_int_offset_ok(offset)) {
        return 0u;
    }
    return *(volatile uint32_t *)((volatile uint8_t *)dev->regs + offset);
}

void zion_pwm_w_int_write_reg(zion_pwm_w_int_t *dev, uint32_t offset, uint32_t value)
{
    if ((dev == 0) || (dev->regs == 0) || !zion_pwm_w_int_offset_ok(offset)) {
        return;
    }
    *(volatile uint32_t *)((volatile uint8_t *)dev->regs + offset) = value;
}

void zion_pwm_w_int_reg_modify(zion_pwm_w_int_t *dev, uint32_t offset, uint32_t mask, uint32_t value)
{
    uint32_t current;
    if ((dev == 0) || (dev->regs == 0) || !zion_pwm_w_int_offset_ok(offset)) {
        return;
    }
    current = zion_pwm_w_int_read_reg(dev, offset);
    current = (current & ~mask) | (value & mask);
    zion_pwm_w_int_write_reg(dev, offset, current);
}

uint32_t zion_pwm_w_int_read_duty_cycle(const zion_pwm_w_int_t *dev)
{
    return zion_pwm_w_int_read_reg(dev, ZION_PWM_W_INT_DUTY_CYCLE_OFFSET);
}

void zion_pwm_w_int_set_duty_cycle(zion_pwm_w_int_t *dev, uint32_t duty_cycle)
{
    zion_pwm_w_int_write_reg(dev, ZION_PWM_W_INT_DUTY_CYCLE_OFFSET, duty_cycle);
}
