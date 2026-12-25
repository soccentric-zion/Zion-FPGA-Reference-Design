////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#include "v_osd_v6_0.h"

int zion_v_osd_v6_0_init(zion_v_osd_v6_0_t *dev, uintptr_t base)
{
    if (dev == 0) {
        return -1;
    }
    dev->base = base;
    dev->regs = (volatile zion_v_osd_v6_0_regs_t *)(uintptr_t)base;
    return 0;
}

static int zion_v_osd_v6_0_offset_ok(uint32_t offset)
{
    return ((offset & 3u) == 0u) && (offset < ZION_V_OSD_V6_0_REG_SPACE_SIZE);
}

uint32_t zion_v_osd_v6_0_read_reg(const zion_v_osd_v6_0_t *dev, uint32_t offset)
{
    if ((dev == 0) || (dev->regs == 0) || !zion_v_osd_v6_0_offset_ok(offset)) {
        return 0u;
    }
    return *(volatile uint32_t *)((volatile uint8_t *)dev->regs + offset);
}

void zion_v_osd_v6_0_write_reg(zion_v_osd_v6_0_t *dev, uint32_t offset, uint32_t value)
{
    if ((dev == 0) || (dev->regs == 0) || !zion_v_osd_v6_0_offset_ok(offset)) {
        return;
    }
    *(volatile uint32_t *)((volatile uint8_t *)dev->regs + offset) = value;
}

void zion_v_osd_v6_0_reg_modify(zion_v_osd_v6_0_t *dev, uint32_t offset, uint32_t mask, uint32_t value)
{
    uint32_t current;
    if ((dev == 0) || (dev->regs == 0) || !zion_v_osd_v6_0_offset_ok(offset)) {
        return;
    }
    current = zion_v_osd_v6_0_read_reg(dev, offset);
    current = (current & ~mask) | (value & mask);
    zion_v_osd_v6_0_write_reg(dev, offset, current);
}
