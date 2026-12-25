////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_ONSEMI_VITA_CAM_REG_MAP_H
#define ZION_ONSEMI_VITA_CAM_REG_MAP_H

#include <stdint.h>

/* Register map for the onsemi_vita_cam AXI4-Lite core.
 */
#define ZION_ONSEMI_VITA_CAM_HAS_MMIO 1u
#define ZION_ONSEMI_VITA_CAM_IS_SCAFFOLD 0u
#define ZION_ONSEMI_VITA_CAM_REG_MAP_COMPLETE 1u
#define ZION_ONSEMI_VITA_CAM_REG_SPACE_SIZE 0x100u

/* 0x00 (ro): Core version (read-only). */
#define ZION_ONSEMI_VITA_CAM_CORE_VERSION_OFFSET 0x00u
/* 0x04 (ro): Core identifier (read-only). */
#define ZION_ONSEMI_VITA_CAM_CORE_ID_OFFSET 0x04u
/* 0x08 (rw): Reserved (stored, not used by the core). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_08_OFFSET 0x08u
/* 0x0c (rw): VITA receiver control. */
#define ZION_ONSEMI_VITA_CAM_VITA_CONTROL_OFFSET 0x0cu
/*   [0:0] Assert VITA receiver reset. */
#define ZION_ONSEMI_VITA_CAM_VITA_CONTROL_VITA_RESET_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_VITA_CONTROL_VITA_RESET_MASK 0x00000001u
/* 0x10 (rw): ISERDES control and status. */
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_OFFSET 0x10u
/*   [0:0] ISERDES reset. */
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_RESET_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_RESET_MASK 0x00000001u
/*   [1:1] Enable automatic alignment. */
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_AUTO_ALIGN_SHIFT 1u
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_AUTO_ALIGN_MASK 0x00000002u
/*   [2:2] Start alignment. */
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_ALIGN_START_SHIFT 2u
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_ALIGN_START_MASK 0x00000004u
/*   [3:3] Enable ISERDES FIFO. */
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_FIFO_ENABLE_SHIFT 3u
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_FIFO_ENABLE_MASK 0x00000008u
/*   [8:8] ISERDES clock ready (status). */
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_CLK_READY_SHIFT 8u
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_CLK_READY_MASK 0x00000100u
/*   [9:9] Alignment busy (status). */
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_ALIGN_BUSY_SHIFT 9u
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_ALIGN_BUSY_MASK 0x00000200u
/*   [10:10] Alignment complete (status). */
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_ALIGNED_SHIFT 10u
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_ALIGNED_MASK 0x00000400u
/*   [23:16] TX clock status (status). */
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_TXCLK_STATUS_SHIFT 16u
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_TXCLK_STATUS_MASK 0x00ff0000u
/*   [31:24] RX clock status (status). */
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_RXCLK_STATUS_SHIFT 24u
#define ZION_ONSEMI_VITA_CAM_ISERDES_CONTROL_ISERDES_RXCLK_STATUS_MASK 0xff000000u
/* 0x14 (rw): ISERDES training pattern. */
#define ZION_ONSEMI_VITA_CAM_ISERDES_TRAINING_OFFSET 0x14u
/*   [9:0] ISERDES training value. */
#define ZION_ONSEMI_VITA_CAM_ISERDES_TRAINING_ISERDES_TRAINING_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_ISERDES_TRAINING_ISERDES_TRAINING_MASK 0x000003ffu
/* 0x18 (rw): ISERDES manual tap. */
#define ZION_ONSEMI_VITA_CAM_ISERDES_MANUAL_TAP_OFFSET 0x18u
/*   [9:0] ISERDES manual tap value. */
#define ZION_ONSEMI_VITA_CAM_ISERDES_MANUAL_TAP_ISERDES_MANUAL_TAP_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_ISERDES_MANUAL_TAP_ISERDES_MANUAL_TAP_MASK 0x000003ffu
/* 0x1c (rw): Reserved (stored, not used by the core). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_1C_OFFSET 0x1cu
/* 0x20 (rw): Sync channel decoder control. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CONTROL_OFFSET 0x20u
/*   [0:0] Decoder reset. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CONTROL_DECODER_RESET_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_DECODER_CONTROL_DECODER_RESET_MASK 0x00000001u
/*   [1:1] Decoder enable. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CONTROL_DECODER_ENABLE_SHIFT 1u
#define ZION_ONSEMI_VITA_CAM_DECODER_CONTROL_DECODER_ENABLE_MASK 0x00000002u
/* 0x24 (rw): Decoder start odd/even setting. */
#define ZION_ONSEMI_VITA_CAM_DECODER_STARTODDEVEN_OFFSET 0x24u
/* 0x28 (rw): Decoder LS/LE sync codes. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_LS_LE_OFFSET 0x28u
/*   [9:0] Line-start code. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_LS_LE_DECODER_CODE_LS_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_LS_LE_DECODER_CODE_LS_MASK 0x000003ffu
/*   [25:16] Line-end code. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_LS_LE_DECODER_CODE_LE_SHIFT 16u
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_LS_LE_DECODER_CODE_LE_MASK 0x03ff0000u
/* 0x2c (rw): Decoder FS/FE sync codes. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_FS_FE_OFFSET 0x2cu
/*   [9:0] Frame-start code. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_FS_FE_DECODER_CODE_FS_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_FS_FE_DECODER_CODE_FS_MASK 0x000003ffu
/*   [25:16] Frame-end code. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_FS_FE_DECODER_CODE_FE_SHIFT 16u
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_FS_FE_DECODER_CODE_FE_MASK 0x03ff0000u
/* 0x30 (rw): Decoder black/image sync codes. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_BL_IMG_OFFSET 0x30u
/*   [9:0] Black-line code. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_BL_IMG_DECODER_CODE_BL_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_BL_IMG_DECODER_CODE_BL_MASK 0x000003ffu
/*   [25:16] Image-line code. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_BL_IMG_DECODER_CODE_IMG_SHIFT 16u
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_BL_IMG_DECODER_CODE_IMG_MASK 0x03ff0000u
/* 0x34 (rw): Decoder trigger/CRC sync codes. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_TR_CRC_OFFSET 0x34u
/*   [9:0] Trigger code. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_TR_CRC_DECODER_CODE_TR_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_TR_CRC_DECODER_CODE_TR_MASK 0x000003ffu
/*   [25:16] CRC code. */
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_TR_CRC_DECODER_CODE_CRC_SHIFT 16u
#define ZION_ONSEMI_VITA_CAM_DECODER_CODES_TR_CRC_DECODER_CODE_CRC_MASK 0x03ff0000u
/* 0x38 (ro): Black lines counter (latched per frame). */
#define ZION_ONSEMI_VITA_CAM_DECODER_CNT_BLACK_LINES_OFFSET 0x38u
/* 0x3c (ro): Image lines counter (latched per frame). */
#define ZION_ONSEMI_VITA_CAM_DECODER_CNT_IMAGE_LINES_OFFSET 0x3cu
/* 0x40 (ro): Black pixels counter (latched per frame). */
#define ZION_ONSEMI_VITA_CAM_DECODER_CNT_BLACK_PIXELS_OFFSET 0x40u
/* 0x44 (ro): Image pixels counter (latched per frame). */
#define ZION_ONSEMI_VITA_CAM_DECODER_CNT_IMAGE_PIXELS_OFFSET 0x44u
/* 0x48 (ro): Frames counter (latched per frame). */
#define ZION_ONSEMI_VITA_CAM_DECODER_CNT_FRAMES_OFFSET 0x48u
/* 0x4c (ro): Windows counter (latched per frame). */
#define ZION_ONSEMI_VITA_CAM_DECODER_CNT_WINDOWS_OFFSET 0x4cu
/* 0x50 (ro): Clocks counter (latched per frame). */
#define ZION_ONSEMI_VITA_CAM_DECODER_CNT_CLOCKS_OFFSET 0x50u
/* 0x54 (ro): Start lines counter (latched per frame). */
#define ZION_ONSEMI_VITA_CAM_DECODER_CNT_START_LINES_OFFSET 0x54u
/* 0x58 (ro): End lines counter (latched per frame). */
#define ZION_ONSEMI_VITA_CAM_DECODER_CNT_END_LINES_OFFSET 0x58u
/* 0x5c (rw): Sync generator delay. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_DELAY_OFFSET 0x5cu
/*   [15:0] Sync generator delay value. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_DELAY_SYNCGEN_DELAY_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_DELAY_SYNCGEN_DELAY_MASK 0x0000ffffu
/* 0x60 (rw): Sync generator horizontal timing 1. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_HTIMING1_OFFSET 0x60u
/*   [15:0] Horizontal active pixels. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_HTIMING1_SYNCGEN_HACTIVE_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_HTIMING1_SYNCGEN_HACTIVE_MASK 0x0000ffffu
/*   [31:16] Horizontal front porch. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_HTIMING1_SYNCGEN_HFPORCH_SHIFT 16u
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_HTIMING1_SYNCGEN_HFPORCH_MASK 0xffff0000u
/* 0x64 (rw): Sync generator horizontal timing 2. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_HTIMING2_OFFSET 0x64u
/*   [15:0] Horizontal sync width. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_HTIMING2_SYNCGEN_HSYNC_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_HTIMING2_SYNCGEN_HSYNC_MASK 0x0000ffffu
/*   [31:16] Horizontal back porch. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_HTIMING2_SYNCGEN_HBPORCH_SHIFT 16u
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_HTIMING2_SYNCGEN_HBPORCH_MASK 0xffff0000u
/* 0x68 (rw): Sync generator vertical timing 1. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_VTIMING1_OFFSET 0x68u
/*   [15:0] Vertical active lines. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_VTIMING1_SYNCGEN_VACTIVE_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_VTIMING1_SYNCGEN_VACTIVE_MASK 0x0000ffffu
/*   [31:16] Vertical front porch. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_VTIMING1_SYNCGEN_VFPORCH_SHIFT 16u
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_VTIMING1_SYNCGEN_VFPORCH_MASK 0xffff0000u
/* 0x6c (rw): Sync generator vertical timing 2. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_VTIMING2_OFFSET 0x6cu
/*   [15:0] Vertical sync width. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_VTIMING2_SYNCGEN_VSYNC_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_VTIMING2_SYNCGEN_VSYNC_MASK 0x0000ffffu
/*   [31:16] Vertical back porch. */
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_VTIMING2_SYNCGEN_VBPORCH_SHIFT 16u
#define ZION_ONSEMI_VITA_CAM_SYNCGEN_VTIMING2_SYNCGEN_VBPORCH_MASK 0xffff0000u
/* 0x70 (rw): CRC checker control. */
#define ZION_ONSEMI_VITA_CAM_CRC_CONTROL_OFFSET 0x70u
/*   [0:0] CRC reset. */
#define ZION_ONSEMI_VITA_CAM_CRC_CONTROL_CRC_RESET_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_CRC_CONTROL_CRC_RESET_MASK 0x00000001u
/*   [1:1] Load CRC initial value. */
#define ZION_ONSEMI_VITA_CAM_CRC_CONTROL_CRC_INITVALUE_SHIFT 1u
#define ZION_ONSEMI_VITA_CAM_CRC_CONTROL_CRC_INITVALUE_MASK 0x00000002u
/* 0x74 (ro): CRC checker status (read-only). */
#define ZION_ONSEMI_VITA_CAM_CRC_STATUS_OFFSET 0x74u
/* 0x78 (rw): Data channel remapper control. */
#define ZION_ONSEMI_VITA_CAM_REMAPPER_CONTROL_OFFSET 0x78u
/*   [2:0] Remapper write configuration. */
#define ZION_ONSEMI_VITA_CAM_REMAPPER_CONTROL_REMAPPER_WRITE_CFG_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_REMAPPER_CONTROL_REMAPPER_WRITE_CFG_MASK 0x00000007u
/*   [6:4] Remapper mode. */
#define ZION_ONSEMI_VITA_CAM_REMAPPER_CONTROL_REMAPPER_MODE_SHIFT 4u
#define ZION_ONSEMI_VITA_CAM_REMAPPER_CONTROL_REMAPPER_MODE_MASK 0x00000070u
/* 0x7c (rw): Reserved (stored, not used by the core). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_7C_OFFSET 0x7cu
/* 0x80 (rw): FPN/PRNU correction value word 0 (C_INCLUDE_BLC=1 only). */
#define ZION_ONSEMI_VITA_CAM_FPN_PRNU_VALUES_0_OFFSET 0x80u
/* 0x84 (rw): FPN/PRNU correction value word 1 (C_INCLUDE_BLC=1 only). */
#define ZION_ONSEMI_VITA_CAM_FPN_PRNU_VALUES_1_OFFSET 0x84u
/* 0x88 (rw): FPN/PRNU correction value word 2 (C_INCLUDE_BLC=1 only). */
#define ZION_ONSEMI_VITA_CAM_FPN_PRNU_VALUES_2_OFFSET 0x88u
/* 0x8c (rw): FPN/PRNU correction value word 3 (C_INCLUDE_BLC=1 only). */
#define ZION_ONSEMI_VITA_CAM_FPN_PRNU_VALUES_3_OFFSET 0x8cu
/* 0x90 (rw): FPN/PRNU correction value word 4 (C_INCLUDE_BLC=1 only). */
#define ZION_ONSEMI_VITA_CAM_FPN_PRNU_VALUES_4_OFFSET 0x90u
/* 0x94 (rw): FPN/PRNU correction value word 5 (C_INCLUDE_BLC=1 only). */
#define ZION_ONSEMI_VITA_CAM_FPN_PRNU_VALUES_5_OFFSET 0x94u
/* 0x98 (rw): FPN/PRNU correction value word 6 (C_INCLUDE_BLC=1 only). */
#define ZION_ONSEMI_VITA_CAM_FPN_PRNU_VALUES_6_OFFSET 0x98u
/* 0x9c (rw): FPN/PRNU correction value word 7 (C_INCLUDE_BLC=1 only). */
#define ZION_ONSEMI_VITA_CAM_FPN_PRNU_VALUES_7_OFFSET 0x9cu
/* 0xa0 (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_A0_OFFSET 0xa0u
/* 0xa4 (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_A4_OFFSET 0xa4u
/* 0xa8 (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_A8_OFFSET 0xa8u
/* 0xac (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_AC_OFFSET 0xacu
/* 0xb0 (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_B0_OFFSET 0xb0u
/* 0xb4 (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_B4_OFFSET 0xb4u
/* 0xb8 (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_B8_OFFSET 0xb8u
/* 0xbc (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_BC_OFFSET 0xbcu
/* 0xc0 (ro): Decoder monitor0 high monitor value (read-only). */
#define ZION_ONSEMI_VITA_CAM_DECODER_CNT_MONITOR0_HIGH_OFFSET 0xc0u
/* 0xc4 (ro): Decoder monitor0 low monitor value (read-only). */
#define ZION_ONSEMI_VITA_CAM_DECODER_CNT_MONITOR0_LOW_OFFSET 0xc4u
/* 0xc8 (ro): Decoder monitor1 high monitor value (read-only). */
#define ZION_ONSEMI_VITA_CAM_DECODER_CNT_MONITOR1_HIGH_OFFSET 0xc8u
/* 0xcc (ro): Decoder monitor1 low monitor value (read-only). */
#define ZION_ONSEMI_VITA_CAM_DECODER_CNT_MONITOR1_LOW_OFFSET 0xccu
/* 0xd0 (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_D0_OFFSET 0xd0u
/* 0xd4 (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_D4_OFFSET 0xd4u
/* 0xd8 (ro): Reserved (reads as zero). */
#define ZION_ONSEMI_VITA_CAM_RESERVED_D8_OFFSET 0xd8u
/* 0xdc (rw): Trigger generator external debounce. */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_EXT_DEBOUNCE_OFFSET 0xdcu
/* 0xe0 (rw): Trigger generator control. */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_CONTROL_OFFSET 0xe0u
/*   [2:0] Trigger generator enable. */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_CONTROL_TRIGGEN_ENABLE_SHIFT 0u
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_CONTROL_TRIGGEN_ENABLE_MASK 0x00000007u
/*   [6:4] Sync to readout ratio. */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_CONTROL_TRIGGEN_SYNC2READOUT_SHIFT 4u
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_CONTROL_TRIGGEN_SYNC2READOUT_MASK 0x00000070u
/*   [8:8] Readout trigger. */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_CONTROL_TRIGGEN_READOUTTRIGGER_SHIFT 8u
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_CONTROL_TRIGGEN_READOUTTRIGGER_MASK 0x00000100u
/*   [16:16] External trigger polarity. */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_CONTROL_TRIGGEN_EXT_POLARITY_SHIFT 16u
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_CONTROL_TRIGGEN_EXT_POLARITY_MASK 0x00010000u
/*   [24:24] Update trigger counters from registers. */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_CONTROL_TRIGGEN_CNT_UPDATE_SHIFT 24u
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_CONTROL_TRIGGEN_CNT_UPDATE_MASK 0x01000000u
/*   [30:28] Generated trigger polarity. */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_CONTROL_TRIGGEN_GEN_POLARITY_SHIFT 28u
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_CONTROL_TRIGGEN_GEN_POLARITY_MASK 0x70000000u
/* 0xe4 (rw): Trigger generator default frequency. */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_DEFAULT_FREQ_OFFSET 0xe4u
/* 0xe8 (rw): Trigger generator trig0 high count (latched on TRIGGEN_CNT_UPDATE). */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_TRIG0_HIGH_OFFSET 0xe8u
/* 0xec (rw): Trigger generator trig0 low count (latched on TRIGGEN_CNT_UPDATE). */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_TRIG0_LOW_OFFSET 0xecu
/* 0xf0 (rw): Trigger generator trig1 high count (latched on TRIGGEN_CNT_UPDATE). */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_TRIG1_HIGH_OFFSET 0xf0u
/* 0xf4 (rw): Trigger generator trig1 low count (latched on TRIGGEN_CNT_UPDATE). */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_TRIG1_LOW_OFFSET 0xf4u
/* 0xf8 (rw): Trigger generator trig2 high count (latched on TRIGGEN_CNT_UPDATE). */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_TRIG2_HIGH_OFFSET 0xf8u
/* 0xfc (rw): Trigger generator trig2 low count (latched on TRIGGEN_CNT_UPDATE). */
#define ZION_ONSEMI_VITA_CAM_TRIGGEN_TRIG2_LOW_OFFSET 0xfcu

/* Memory-mapped AXI4-Lite register block (0x100 bytes). */
typedef struct {
    volatile uint32_t core_version; /* 0x00 (ro): Core version (read-only). */
    volatile uint32_t core_id; /* 0x04 (ro): Core identifier (read-only). */
    volatile uint32_t reserved_08; /* 0x08: Reserved (stored, not used by the core). */
    volatile uint32_t vita_control; /* 0x0c (rw): VITA receiver control. */
    volatile uint32_t iserdes_control; /* 0x10 (rw): ISERDES control and status. */
    volatile uint32_t iserdes_training; /* 0x14 (rw): ISERDES training pattern. */
    volatile uint32_t iserdes_manual_tap; /* 0x18 (rw): ISERDES manual tap. */
    volatile uint32_t reserved_1c; /* 0x1c: Reserved (stored, not used by the core). */
    volatile uint32_t decoder_control; /* 0x20 (rw): Sync channel decoder control. */
    volatile uint32_t decoder_startoddeven; /* 0x24 (rw): Decoder start odd/even setting. */
    volatile uint32_t decoder_codes_ls_le; /* 0x28 (rw): Decoder LS/LE sync codes. */
    volatile uint32_t decoder_codes_fs_fe; /* 0x2c (rw): Decoder FS/FE sync codes. */
    volatile uint32_t decoder_codes_bl_img; /* 0x30 (rw): Decoder black/image sync codes. */
    volatile uint32_t decoder_codes_tr_crc; /* 0x34 (rw): Decoder trigger/CRC sync codes. */
    volatile uint32_t decoder_cnt_black_lines; /* 0x38 (ro): Black lines counter (latched per frame). */
    volatile uint32_t decoder_cnt_image_lines; /* 0x3c (ro): Image lines counter (latched per frame). */
    volatile uint32_t decoder_cnt_black_pixels; /* 0x40 (ro): Black pixels counter (latched per frame). */
    volatile uint32_t decoder_cnt_image_pixels; /* 0x44 (ro): Image pixels counter (latched per frame). */
    volatile uint32_t decoder_cnt_frames; /* 0x48 (ro): Frames counter (latched per frame). */
    volatile uint32_t decoder_cnt_windows; /* 0x4c (ro): Windows counter (latched per frame). */
    volatile uint32_t decoder_cnt_clocks; /* 0x50 (ro): Clocks counter (latched per frame). */
    volatile uint32_t decoder_cnt_start_lines; /* 0x54 (ro): Start lines counter (latched per frame). */
    volatile uint32_t decoder_cnt_end_lines; /* 0x58 (ro): End lines counter (latched per frame). */
    volatile uint32_t syncgen_delay; /* 0x5c (rw): Sync generator delay. */
    volatile uint32_t syncgen_htiming1; /* 0x60 (rw): Sync generator horizontal timing 1. */
    volatile uint32_t syncgen_htiming2; /* 0x64 (rw): Sync generator horizontal timing 2. */
    volatile uint32_t syncgen_vtiming1; /* 0x68 (rw): Sync generator vertical timing 1. */
    volatile uint32_t syncgen_vtiming2; /* 0x6c (rw): Sync generator vertical timing 2. */
    volatile uint32_t crc_control; /* 0x70 (rw): CRC checker control. */
    volatile uint32_t crc_status; /* 0x74 (ro): CRC checker status (read-only). */
    volatile uint32_t remapper_control; /* 0x78 (rw): Data channel remapper control. */
    volatile uint32_t reserved_7c; /* 0x7c: Reserved (stored, not used by the core). */
    volatile uint32_t fpn_prnu_values_0; /* 0x80 (rw): FPN/PRNU correction value word 0 (C_INCLUDE_BLC=1 only). */
    volatile uint32_t fpn_prnu_values_1; /* 0x84 (rw): FPN/PRNU correction value word 1 (C_INCLUDE_BLC=1 only). */
    volatile uint32_t fpn_prnu_values_2; /* 0x88 (rw): FPN/PRNU correction value word 2 (C_INCLUDE_BLC=1 only). */
    volatile uint32_t fpn_prnu_values_3; /* 0x8c (rw): FPN/PRNU correction value word 3 (C_INCLUDE_BLC=1 only). */
    volatile uint32_t fpn_prnu_values_4; /* 0x90 (rw): FPN/PRNU correction value word 4 (C_INCLUDE_BLC=1 only). */
    volatile uint32_t fpn_prnu_values_5; /* 0x94 (rw): FPN/PRNU correction value word 5 (C_INCLUDE_BLC=1 only). */
    volatile uint32_t fpn_prnu_values_6; /* 0x98 (rw): FPN/PRNU correction value word 6 (C_INCLUDE_BLC=1 only). */
    volatile uint32_t fpn_prnu_values_7; /* 0x9c (rw): FPN/PRNU correction value word 7 (C_INCLUDE_BLC=1 only). */
    volatile uint32_t reserved_a0; /* 0xa0: Reserved (reads as zero). */
    volatile uint32_t reserved_a4; /* 0xa4: Reserved (reads as zero). */
    volatile uint32_t reserved_a8; /* 0xa8: Reserved (reads as zero). */
    volatile uint32_t reserved_ac; /* 0xac: Reserved (reads as zero). */
    volatile uint32_t reserved_b0; /* 0xb0: Reserved (reads as zero). */
    volatile uint32_t reserved_b4; /* 0xb4: Reserved (reads as zero). */
    volatile uint32_t reserved_b8; /* 0xb8: Reserved (reads as zero). */
    volatile uint32_t reserved_bc; /* 0xbc: Reserved (reads as zero). */
    volatile uint32_t decoder_cnt_monitor0_high; /* 0xc0 (ro): Decoder monitor0 high monitor value (read-only). */
    volatile uint32_t decoder_cnt_monitor0_low; /* 0xc4 (ro): Decoder monitor0 low monitor value (read-only). */
    volatile uint32_t decoder_cnt_monitor1_high; /* 0xc8 (ro): Decoder monitor1 high monitor value (read-only). */
    volatile uint32_t decoder_cnt_monitor1_low; /* 0xcc (ro): Decoder monitor1 low monitor value (read-only). */
    volatile uint32_t reserved_d0; /* 0xd0: Reserved (reads as zero). */
    volatile uint32_t reserved_d4; /* 0xd4: Reserved (reads as zero). */
    volatile uint32_t reserved_d8; /* 0xd8: Reserved (reads as zero). */
    volatile uint32_t triggen_ext_debounce; /* 0xdc (rw): Trigger generator external debounce. */
    volatile uint32_t triggen_control; /* 0xe0 (rw): Trigger generator control. */
    volatile uint32_t triggen_default_freq; /* 0xe4 (rw): Trigger generator default frequency. */
    volatile uint32_t triggen_trig0_high; /* 0xe8 (rw): Trigger generator trig0 high count (latched on TRIGGEN_CNT_UPDATE). */
    volatile uint32_t triggen_trig0_low; /* 0xec (rw): Trigger generator trig0 low count (latched on TRIGGEN_CNT_UPDATE). */
    volatile uint32_t triggen_trig1_high; /* 0xf0 (rw): Trigger generator trig1 high count (latched on TRIGGEN_CNT_UPDATE). */
    volatile uint32_t triggen_trig1_low; /* 0xf4 (rw): Trigger generator trig1 low count (latched on TRIGGEN_CNT_UPDATE). */
    volatile uint32_t triggen_trig2_high; /* 0xf8 (rw): Trigger generator trig2 high count (latched on TRIGGEN_CNT_UPDATE). */
    volatile uint32_t triggen_trig2_low; /* 0xfc (rw): Trigger generator trig2 low count (latched on TRIGGEN_CNT_UPDATE). */
} zion_onsemi_vita_cam_regs_t;

#if defined(__STDC_VERSION__) && __STDC_VERSION__ >= 201112L
_Static_assert(sizeof(zion_onsemi_vita_cam_regs_t) == ZION_ONSEMI_VITA_CAM_REG_SPACE_SIZE,
               "onsemi_vita_cam register map size mismatch");
#endif

#endif /* ZION_ONSEMI_VITA_CAM_REG_MAP_H */
