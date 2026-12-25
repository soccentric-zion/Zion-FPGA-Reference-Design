////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_SPI_INTERFACE_H
#define ZION_SPI_INTERFACE_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* spi_interface driver instance. */
typedef struct {
    uintptr_t base;
} zion_spi_interface_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_spi_interface_init(zion_spi_interface_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_SPI_INTERFACE_H */
