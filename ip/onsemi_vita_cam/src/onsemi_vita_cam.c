////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#include "onsemi_vita_cam.h"

int zion_onsemi_vita_cam_init(zion_onsemi_vita_cam_t *dev, uintptr_t base)
{
    if (dev == 0) {
        return -1;
    }
    dev->base = base;
    dev->regs = (volatile zion_onsemi_vita_cam_regs_t *)(uintptr_t)base;
    return 0;
}

static int zion_onsemi_vita_cam_offset_ok(uint32_t offset)
{
    return ((offset & 3u) == 0u) && (offset < ZION_ONSEMI_VITA_CAM_REG_SPACE_SIZE);
}

uint32_t zion_onsemi_vita_cam_read_reg(const zion_onsemi_vita_cam_t *dev, uint32_t offset)
{
    if ((dev == 0) || (dev->regs == 0) || !zion_onsemi_vita_cam_offset_ok(offset)) {
        return 0u;
    }
    return *(volatile uint32_t *)((volatile uint8_t *)dev->regs + offset);
}

void zion_onsemi_vita_cam_write_reg(zion_onsemi_vita_cam_t *dev, uint32_t offset, uint32_t value)
{
    if ((dev == 0) || (dev->regs == 0) || !zion_onsemi_vita_cam_offset_ok(offset)) {
        return;
    }
    *(volatile uint32_t *)((volatile uint8_t *)dev->regs + offset) = value;
}

void zion_onsemi_vita_cam_reg_modify(zion_onsemi_vita_cam_t *dev, uint32_t offset, uint32_t mask, uint32_t value)
{
    uint32_t current;
    if ((dev == 0) || (dev->regs == 0) || !zion_onsemi_vita_cam_offset_ok(offset)) {
        return;
    }
    current = zion_onsemi_vita_cam_read_reg(dev, offset);
    current = (current & ~mask) | (value & mask);
    zion_onsemi_vita_cam_write_reg(dev, offset, current);
}

uint32_t zion_onsemi_vita_cam_read_core_version(const zion_onsemi_vita_cam_t *dev)
{
    return zion_onsemi_vita_cam_read_reg(dev, ZION_ONSEMI_VITA_CAM_CORE_VERSION_OFFSET);
}

uint32_t zion_onsemi_vita_cam_read_core_id(const zion_onsemi_vita_cam_t *dev)
{
    return zion_onsemi_vita_cam_read_reg(dev, ZION_ONSEMI_VITA_CAM_CORE_ID_OFFSET);
}

void zion_onsemi_vita_cam_set_vita_reset(zion_onsemi_vita_cam_t *dev, int assert_reset)
{
    zion_onsemi_vita_cam_write_reg(dev, ZION_ONSEMI_VITA_CAM_VITA_CONTROL_OFFSET, assert_reset ? 1u : 0u);
}

void zion_onsemi_vita_cam_set_decoder_enable(zion_onsemi_vita_cam_t *dev, int enable)
{
    zion_onsemi_vita_cam_write_reg(dev, ZION_ONSEMI_VITA_CAM_DECODER_CONTROL_OFFSET, enable ? 2u : 0u);
}

void zion_onsemi_vita_cam_set_syncgen_timing(zion_onsemi_vita_cam_t *dev, uint32_t hactive, uint32_t hfporch, uint32_t hsync, uint32_t hbporch, uint32_t vactive, uint32_t vfporch, uint32_t vsync, uint32_t vbporch)
{
    zion_onsemi_vita_cam_write_reg(dev, ZION_ONSEMI_VITA_CAM_SYNCGEN_HTIMING1_OFFSET, (hactive & 0xffffu) | ((hfporch & 0xffffu) << 16));
        zion_onsemi_vita_cam_write_reg(dev, ZION_ONSEMI_VITA_CAM_SYNCGEN_HTIMING2_OFFSET, (hsync & 0xffffu) | ((hbporch & 0xffffu) << 16));
        zion_onsemi_vita_cam_write_reg(dev, ZION_ONSEMI_VITA_CAM_SYNCGEN_VTIMING1_OFFSET, (vactive & 0xffffu) | ((vfporch & 0xffffu) << 16));
        zion_onsemi_vita_cam_write_reg(dev, ZION_ONSEMI_VITA_CAM_SYNCGEN_VTIMING2_OFFSET, (vsync & 0xffffu) | ((vbporch & 0xffffu) << 16));
}
