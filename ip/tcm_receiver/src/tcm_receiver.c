////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#include "tcm_receiver.h"

int zion_tcm_receiver_init(zion_tcm_receiver_t *dev, uintptr_t base)
{
    if (dev == 0) {
        return -1;
    }
    dev->base = base;
    dev->regs = (volatile zion_tcm_receiver_regs_t *)(uintptr_t)base;
    return 0;
}

static int zion_tcm_receiver_offset_ok(uint32_t offset)
{
    return ((offset & 3u) == 0u) && (offset < ZION_TCM_RECEIVER_REG_SPACE_SIZE);
}

uint32_t zion_tcm_receiver_read_reg(const zion_tcm_receiver_t *dev, uint32_t offset)
{
    if ((dev == 0) || (dev->regs == 0) || !zion_tcm_receiver_offset_ok(offset)) {
        return 0u;
    }
    return *(volatile uint32_t *)((volatile uint8_t *)dev->regs + offset);
}

void zion_tcm_receiver_write_reg(zion_tcm_receiver_t *dev, uint32_t offset, uint32_t value)
{
    if ((dev == 0) || (dev->regs == 0) || !zion_tcm_receiver_offset_ok(offset)) {
        return;
    }
    *(volatile uint32_t *)((volatile uint8_t *)dev->regs + offset) = value;
}

void zion_tcm_receiver_reg_modify(zion_tcm_receiver_t *dev, uint32_t offset, uint32_t mask, uint32_t value)
{
    uint32_t current;
    if ((dev == 0) || (dev->regs == 0) || !zion_tcm_receiver_offset_ok(offset)) {
        return;
    }
    current = zion_tcm_receiver_read_reg(dev, offset);
    current = (current & ~mask) | (value & mask);
    zion_tcm_receiver_write_reg(dev, offset, current);
}

void zion_tcm_receiver_set_iserdes_reset(zion_tcm_receiver_t *dev, int assert_reset)
{
    zion_tcm_receiver_reg_modify(dev, ZION_TCM_RECEIVER_CONTROL_OFFSET, ZION_TCM_RECEIVER_CONTROL_ISERDES_RESET_MASK, assert_reset ? ZION_TCM_RECEIVER_CONTROL_ISERDES_RESET_MASK : 0u);
}
