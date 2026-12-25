////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#include "xilinx_com_user_alpha_control_1_0.h"

int zion_xilinx_com_user_alpha_control_1_0_init(zion_xilinx_com_user_alpha_control_1_0_t *dev, uintptr_t base)
{
    if (dev == 0) {
        return -1;
    }
    dev->base = base;
    dev->regs = (volatile zion_xilinx_com_user_alpha_control_1_0_regs_t *)(uintptr_t)base;
    return 0;
}

static int zion_xilinx_com_user_alpha_control_1_0_offset_ok(uint32_t offset)
{
    return ((offset & 3u) == 0u) && (offset < ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_REG_SPACE_SIZE);
}

uint32_t zion_xilinx_com_user_alpha_control_1_0_read_reg(const zion_xilinx_com_user_alpha_control_1_0_t *dev, uint32_t offset)
{
    if ((dev == 0) || (dev->regs == 0) || !zion_xilinx_com_user_alpha_control_1_0_offset_ok(offset)) {
        return 0u;
    }
    return *(volatile uint32_t *)((volatile uint8_t *)dev->regs + offset);
}

void zion_xilinx_com_user_alpha_control_1_0_write_reg(zion_xilinx_com_user_alpha_control_1_0_t *dev, uint32_t offset, uint32_t value)
{
    if ((dev == 0) || (dev->regs == 0) || !zion_xilinx_com_user_alpha_control_1_0_offset_ok(offset)) {
        return;
    }
    *(volatile uint32_t *)((volatile uint8_t *)dev->regs + offset) = value;
}

void zion_xilinx_com_user_alpha_control_1_0_reg_modify(zion_xilinx_com_user_alpha_control_1_0_t *dev, uint32_t offset, uint32_t mask, uint32_t value)
{
    uint32_t current;
    if ((dev == 0) || (dev->regs == 0) || !zion_xilinx_com_user_alpha_control_1_0_offset_ok(offset)) {
        return;
    }
    current = zion_xilinx_com_user_alpha_control_1_0_read_reg(dev, offset);
    current = (current & ~mask) | (value & mask);
    zion_xilinx_com_user_alpha_control_1_0_write_reg(dev, offset, current);
}

uint32_t zion_xilinx_com_user_alpha_control_1_0_read_alpha(const zion_xilinx_com_user_alpha_control_1_0_t *dev)
{
    return zion_xilinx_com_user_alpha_control_1_0_read_reg(dev, ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_ALPHA_OFFSET);
}

void zion_xilinx_com_user_alpha_control_1_0_set_alpha(zion_xilinx_com_user_alpha_control_1_0_t *dev, uint32_t alpha)
{
    zion_xilinx_com_user_alpha_control_1_0_write_reg(dev, ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_ALPHA_OFFSET, alpha & ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_ALPHA_ALPHA_MASK);
}

uint32_t zion_xilinx_com_user_alpha_control_1_0_read_yuv_order(const zion_xilinx_com_user_alpha_control_1_0_t *dev)
{
    return zion_xilinx_com_user_alpha_control_1_0_read_reg(dev, ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_YUV_ORDER_OFFSET);
}

void zion_xilinx_com_user_alpha_control_1_0_set_yuv_order(zion_xilinx_com_user_alpha_control_1_0_t *dev, uint32_t order)
{
    zion_xilinx_com_user_alpha_control_1_0_write_reg(dev, ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_YUV_ORDER_OFFSET, order & ZION_XILINX_COM_USER_ALPHA_CONTROL_1_0_YUV_ORDER_YUV_ORDER_MASK);
}
