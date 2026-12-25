////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#include "onsemi_vita_spi.h"

int zion_onsemi_vita_spi_init(zion_onsemi_vita_spi_t *dev, uintptr_t base)
{
    if (dev == 0) {
        return -1;
    }
    dev->base = base;
    dev->regs = (volatile zion_onsemi_vita_spi_regs_t *)(uintptr_t)base;
    return 0;
}

static int zion_onsemi_vita_spi_offset_ok(uint32_t offset)
{
    return ((offset & 3u) == 0u) && (offset < ZION_ONSEMI_VITA_SPI_REG_SPACE_SIZE);
}

uint32_t zion_onsemi_vita_spi_read_reg(const zion_onsemi_vita_spi_t *dev, uint32_t offset)
{
    if ((dev == 0) || (dev->regs == 0) || !zion_onsemi_vita_spi_offset_ok(offset)) {
        return 0u;
    }
    return *(volatile uint32_t *)((volatile uint8_t *)dev->regs + offset);
}

void zion_onsemi_vita_spi_write_reg(zion_onsemi_vita_spi_t *dev, uint32_t offset, uint32_t value)
{
    if ((dev == 0) || (dev->regs == 0) || !zion_onsemi_vita_spi_offset_ok(offset)) {
        return;
    }
    *(volatile uint32_t *)((volatile uint8_t *)dev->regs + offset) = value;
}

void zion_onsemi_vita_spi_reg_modify(zion_onsemi_vita_spi_t *dev, uint32_t offset, uint32_t mask, uint32_t value)
{
    uint32_t current;
    if ((dev == 0) || (dev->regs == 0) || !zion_onsemi_vita_spi_offset_ok(offset)) {
        return;
    }
    current = zion_onsemi_vita_spi_read_reg(dev, offset);
    current = (current & ~mask) | (value & mask);
    zion_onsemi_vita_spi_write_reg(dev, offset, current);
}

uint32_t zion_onsemi_vita_spi_read_core_version(const zion_onsemi_vita_spi_t *dev)
{
    return zion_onsemi_vita_spi_read_reg(dev, ZION_ONSEMI_VITA_SPI_CORE_VERSION_OFFSET);
}

uint32_t zion_onsemi_vita_spi_read_core_id(const zion_onsemi_vita_spi_t *dev)
{
    return zion_onsemi_vita_spi_read_reg(dev, ZION_ONSEMI_VITA_SPI_CORE_ID_OFFSET);
}

void zion_onsemi_vita_spi_set_reset(zion_onsemi_vita_spi_t *dev, int assert_reset)
{
    zion_onsemi_vita_spi_reg_modify(dev, ZION_ONSEMI_VITA_SPI_SPI_CONTROL_OFFSET, ZION_ONSEMI_VITA_SPI_SPI_CONTROL_SPI_RESET_MASK, assert_reset ? ZION_ONSEMI_VITA_SPI_SPI_CONTROL_SPI_RESET_MASK : 0u);
}

void zion_onsemi_vita_spi_set_timing(zion_onsemi_vita_spi_t *dev, uint32_t timing)
{
    zion_onsemi_vita_spi_write_reg(dev, ZION_ONSEMI_VITA_SPI_SPI_TIMING_OFFSET, timing & ZION_ONSEMI_VITA_SPI_SPI_TIMING_SPI_TIMING_MASK);
}

void zion_onsemi_vita_spi_tx_fifo_write(zion_onsemi_vita_spi_t *dev, uint32_t value)
{
    zion_onsemi_vita_spi_write_reg(dev, ZION_ONSEMI_VITA_SPI_SPI_TX_FIFO_OFFSET, value);
}

uint32_t zion_onsemi_vita_spi_rx_fifo_read(zion_onsemi_vita_spi_t *dev)
{
    return zion_onsemi_vita_spi_read_reg(dev, ZION_ONSEMI_VITA_SPI_SPI_RX_FIFO_OFFSET);
}
