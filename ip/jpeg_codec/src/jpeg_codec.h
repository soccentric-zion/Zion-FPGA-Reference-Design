////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_JPEG_CODEC_H
#define ZION_JPEG_CODEC_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* jpeg_codec driver instance. */
typedef struct {
    uintptr_t base;
} zion_jpeg_codec_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_jpeg_codec_init(zion_jpeg_codec_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_JPEG_CODEC_H */
