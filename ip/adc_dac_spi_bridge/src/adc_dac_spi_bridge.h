////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_ADC_DAC_SPI_BRIDGE_H
#define ZION_ADC_DAC_SPI_BRIDGE_H

#include <stdint.h>
#include "reg_map.h"

#ifdef __cplusplus
extern "C" {
#endif

/* adc_dac_spi_bridge driver instance. */
typedef struct {
    uintptr_t base;
} zion_adc_dac_spi_bridge_t;

/* Bind a device instance to an MMIO base. On the RPU pass the physical address;
 * on the APU pass the address returned by mmap()/UIO mapping for the same block. */
int zion_adc_dac_spi_bridge_init(zion_adc_dac_spi_bridge_t *dev, uintptr_t base);

#ifdef __cplusplus
}
#endif

#endif /* ZION_ADC_DAC_SPI_BRIDGE_H */
