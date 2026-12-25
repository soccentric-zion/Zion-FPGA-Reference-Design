////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_ONSEMI_VITA_CAM_H
#define ZION_ONSEMI_VITA_CAM_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* onsemi_vita_cam driver instance. */
typedef struct {
    volatile zion_onsemi_vita_cam_regs_t *regs;
    uintptr_t base;
} zion_onsemi_vita_cam_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_onsemi_vita_cam_init(zion_onsemi_vita_cam_t *dev, uintptr_t base);

/* Raw register access, bounds-checked against the block size and 4-byte aligned. */
uint32_t zion_onsemi_vita_cam_read_reg(const zion_onsemi_vita_cam_t *dev, uint32_t offset);
void zion_onsemi_vita_cam_write_reg(zion_onsemi_vita_cam_t *dev, uint32_t offset, uint32_t value);
void zion_onsemi_vita_cam_reg_modify(zion_onsemi_vita_cam_t *dev, uint32_t offset, uint32_t mask, uint32_t value);

/* Core-specific convenience helpers. */
uint32_t zion_onsemi_vita_cam_read_core_version(const zion_onsemi_vita_cam_t *dev);
uint32_t zion_onsemi_vita_cam_read_core_id(const zion_onsemi_vita_cam_t *dev);
void zion_onsemi_vita_cam_set_vita_reset(zion_onsemi_vita_cam_t *dev, int assert_reset);
void zion_onsemi_vita_cam_set_decoder_enable(zion_onsemi_vita_cam_t *dev, int enable);
void zion_onsemi_vita_cam_set_syncgen_timing(zion_onsemi_vita_cam_t *dev, uint32_t hactive, uint32_t hfporch, uint32_t hsync, uint32_t hbporch, uint32_t vactive, uint32_t vfporch, uint32_t vsync, uint32_t vbporch);

#ifdef __cplusplus
}
#endif

#endif /* ZION_ONSEMI_VITA_CAM_H */
