////////////////////////////////////////////////////////////////////////////////
// Company: SOCCENTRIC
// Author: Sandesh Ghimire
// Copyright (c) 2026 SOCCENTRIC. All rights reserved.
////////////////////////////////////////////////////////////////////////////////

#ifndef ZION_PWM_W_INT_REG_MAP_H
#define ZION_PWM_W_INT_REG_MAP_H

#include <stdint.h>

/* Register map for the PWM_w_Int AXI4-Lite core.
 */
#define ZION_PWM_W_INT_HAS_MMIO 1u
#define ZION_PWM_W_INT_IS_SCAFFOLD 0u
#define ZION_PWM_W_INT_REG_MAP_COMPLETE 1u
#define ZION_PWM_W_INT_REG_SPACE_SIZE 0x10u

/* 0x00 (rw): PWM duty cycle compare value (count < DUTY_CYCLE). Values above 990000 assert Interrupt_Out. */
#define ZION_PWM_W_INT_DUTY_CYCLE_OFFSET 0x00u
/*   [31:0] Duty cycle compare value. */
#define ZION_PWM_W_INT_DUTY_CYCLE_DUTY_CYCLE_SHIFT 0u
#define ZION_PWM_W_INT_DUTY_CYCLE_DUTY_CYCLE_MASK 0xffffffffu
/* 0x04 (rw): Reserved AXI register (stored, not connected to PWM logic). */
#define ZION_PWM_W_INT_RESERVED_04_OFFSET 0x04u
/* 0x08 (rw): Reserved AXI register (stored, not connected to PWM logic). */
#define ZION_PWM_W_INT_RESERVED_08_OFFSET 0x08u
/* 0x0c (rw): Reserved AXI register (stored, not connected to PWM logic). */
#define ZION_PWM_W_INT_RESERVED_0C_OFFSET 0x0cu

/* Memory-mapped AXI4-Lite register block (0x10 bytes). */
typedef struct {
    volatile uint32_t duty_cycle; /* 0x00 (rw): PWM duty cycle compare value (count < DUTY_CYCLE). Values above 990000 assert Interrupt_Out. */
    volatile uint32_t reserved_04; /* 0x04: Reserved AXI register (stored, not connected to PWM logic). */
    volatile uint32_t reserved_08; /* 0x08: Reserved AXI register (stored, not connected to PWM logic). */
    volatile uint32_t reserved_0c; /* 0x0c: Reserved AXI register (stored, not connected to PWM logic). */
} zion_pwm_w_int_regs_t;

#if defined(__STDC_VERSION__) && __STDC_VERSION__ >= 201112L
_Static_assert(sizeof(zion_pwm_w_int_regs_t) == ZION_PWM_W_INT_REG_SPACE_SIZE,
               "PWM_w_Int register map size mismatch");
#endif

#endif /* ZION_PWM_W_INT_REG_MAP_H */
