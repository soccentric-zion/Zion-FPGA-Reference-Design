////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_ONSEMI_VITA_SPI_REG_MAP_H
#define ZION_ONSEMI_VITA_SPI_REG_MAP_H

#include <stdint.h>

/* Register map for the onsemi_vita_spi AXI4-Lite core.
 */
#define ZION_ONSEMI_VITA_SPI_HAS_MMIO 1u
#define ZION_ONSEMI_VITA_SPI_IS_SCAFFOLD 0u
#define ZION_ONSEMI_VITA_SPI_REG_MAP_COMPLETE 1u
#define ZION_ONSEMI_VITA_SPI_REG_SPACE_SIZE 0x100u

/* 0x00 (ro): Core version (0x03030000). */
#define ZION_ONSEMI_VITA_SPI_CORE_VERSION_OFFSET 0x00u
/* 0x04 (ro): Core identifier (0x4F4E5653, "ONVS"). */
#define ZION_ONSEMI_VITA_SPI_CORE_ID_OFFSET 0x04u
/* 0x08 (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_SPI_RESERVED_08_OFFSET 0x08u
/* 0x0c (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_SPI_RESERVED_0C_OFFSET 0x0cu
/* 0x10 (rw): SPI control and status. */
#define ZION_ONSEMI_VITA_SPI_SPI_CONTROL_OFFSET 0x10u
/*   [1:1] SPI core reset (write). */
#define ZION_ONSEMI_VITA_SPI_SPI_CONTROL_SPI_RESET_SHIFT 1u
#define ZION_ONSEMI_VITA_SPI_SPI_CONTROL_SPI_RESET_MASK 0x00000002u
/*   [8:8] SPI transaction busy (read-only status). */
#define ZION_ONSEMI_VITA_SPI_SPI_CONTROL_SPI_STATUS_BUSY_SHIFT 8u
#define ZION_ONSEMI_VITA_SPI_SPI_CONTROL_SPI_STATUS_BUSY_MASK 0x00000100u
/*   [9:9] SPI transaction error (read-only status). */
#define ZION_ONSEMI_VITA_SPI_SPI_CONTROL_SPI_STATUS_ERROR_SHIFT 9u
#define ZION_ONSEMI_VITA_SPI_SPI_CONTROL_SPI_STATUS_ERROR_MASK 0x00000200u
/*   [16:16] TX FIFO full (read-only status). */
#define ZION_ONSEMI_VITA_SPI_SPI_CONTROL_SPI_TXFIFO_FULL_SHIFT 16u
#define ZION_ONSEMI_VITA_SPI_SPI_CONTROL_SPI_TXFIFO_FULL_MASK 0x00010000u
/*   [24:24] RX FIFO empty (read-only status). */
#define ZION_ONSEMI_VITA_SPI_SPI_CONTROL_SPI_RXFIFO_EMPTY_SHIFT 24u
#define ZION_ONSEMI_VITA_SPI_SPI_CONTROL_SPI_RXFIFO_EMPTY_MASK 0x01000000u
/* 0x14 (rw): SPI clock timing divider. */
#define ZION_ONSEMI_VITA_SPI_SPI_TIMING_OFFSET 0x14u
/*   [15:0] SPI timing divider value. */
#define ZION_ONSEMI_VITA_SPI_SPI_TIMING_SPI_TIMING_SHIFT 0u
#define ZION_ONSEMI_VITA_SPI_SPI_TIMING_SPI_TIMING_MASK 0x0000ffffu
/* 0x18 (wo): SPI transmit FIFO write port. */
#define ZION_ONSEMI_VITA_SPI_SPI_TX_FIFO_OFFSET 0x18u
/* 0x1c (ro): SPI receive FIFO read port. */
#define ZION_ONSEMI_VITA_SPI_SPI_RX_FIFO_OFFSET 0x1cu
/* 0x20 (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_SPI_RESERVED_20_OFFSET 0x20u
/* 0x24 (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_SPI_RESERVED_24_OFFSET 0x24u
/* 0x28 (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_SPI_RESERVED_28_OFFSET 0x28u
/* 0x2c (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_SPI_RESERVED_2C_OFFSET 0x2cu

/* Memory-mapped AXI4-Lite register block (0x100 bytes). */
typedef struct {
    volatile uint32_t core_version; /* 0x00 (ro): Core version (0x03030000). */
    volatile uint32_t core_id; /* 0x04 (ro): Core identifier (0x4F4E5653, "ONVS"). */
    volatile uint32_t reserved_08; /* 0x08: Reserved (reads as zero). */
    volatile uint32_t reserved_0c; /* 0x0c: Reserved (reads as zero). */
    volatile uint32_t spi_control; /* 0x10 (rw): SPI control and status. */
    volatile uint32_t spi_timing; /* 0x14 (rw): SPI clock timing divider. */
    volatile uint32_t spi_tx_fifo; /* 0x18 (wo): SPI transmit FIFO write port. */
    volatile uint32_t spi_rx_fifo; /* 0x1c (ro): SPI receive FIFO read port. */
    volatile uint32_t reserved_20; /* 0x20: Reserved (reads as zero). */
    volatile uint32_t reserved_24; /* 0x24: Reserved (reads as zero). */
    volatile uint32_t reserved_28; /* 0x28: Reserved (reads as zero). */
    volatile uint32_t reserved_2c; /* 0x2c: Reserved (reads as zero). */
    volatile uint32_t reserved_30[52];
} zion_onsemi_vita_spi_regs_t;

#if defined(__STDC_VERSION__) && __STDC_VERSION__ >= 201112L
_Static_assert(sizeof(zion_onsemi_vita_spi_regs_t) == ZION_ONSEMI_VITA_SPI_REG_SPACE_SIZE,
               "onsemi_vita_spi register map size mismatch");
#endif

#endif /* ZION_ONSEMI_VITA_SPI_REG_MAP_H */
