# Address map and interrupts

Source of truth: `bd/zion_bd.tcl`. Keep this file in sync with it. Same map on
KR260 and KV260; only the pin constraints differ.

**Status:** designed, not yet built in Vivado or checked on hardware.

## AXI address map

The PL peripherals sit behind `M_AXI_HPM0_FPD` (32-bit data, `pl_clk0` = 100 MHz),
whose window starts at `0xA000_0000`.

| Peripheral                   | IP / RTL              | Base          | Size   | Linux compatible               |
|------------------------------|-----------------------|---------------|--------|--------------------------------|
| `zion_pl_core_0/s_axi_ctrl`  | `rtl/zion_pl_core.v`  | `0xA000_0000` | 64 KiB | `generic-uio` (`/dev/uio0`)    |
| `zion_pl_core_0/s_axi_dma`   | `rtl/zion_pl_core.v`  | `0xA001_0000` | 64 KiB | `generic-uio` (`/dev/uio1`)    |
| `axi_gpio_0`                 | AXI GPIO 2.0          | `0xA002_0000` | 64 KiB | `xlnx,xps-gpio-1.00.a`         |
| `axi_intc_0`                 | AXI INTC 4.1          | `0xA003_0000` | 64 KiB | `xlnx,xps-intc-1.00.a`         |

Both the APU (Cortex-A53) and the RPU (Cortex-R5F) can reach these addresses
through the PS interconnect. The RPU's lower-latency path to the PL is
`M_AXI_HPM0_LPD` at `0x8000_0000`, which this design does not use yet.

### Zion Deterministic I/O Core (`zion_pl_core_0`, `0xA000_0000`)

Implements the `Zion-HAL` PS-PL contract (`src/platform_zynq.h`) plus hardware
watchdog, 64-bit monotonic timestamp, 4-channel PWM, and 4-channel debounced
input capture. `s_axi_dma` at `0xA001_0000` exposes the 4 KiB (1024 x 32-bit)
dual-port BRAM operated on by the hardware DMA engine.

| Offset | Register          | Access | Notes |
|--------|-------------------|--------|-------|
| 0x000  | `ID`              | RO     | `0x5A494F4E` (`"ZION"`) |
| 0x004  | `VERSION`         | RO     | `0x00000001` |
| 0x008  | `CONTROL`         | RW     | `[0]` ENABLE, `[1]` RESET (self-clearing), `[2]` START, `[3]` IRQ_EN, `[4]` WDG_EN, `[5]` PWM_OUT_SEL |
| 0x00C  | `STATUS`          | RO     | `[0]` READY, `[1]` BUSY, `[2]` FAULT, `[3]` DMA_DONE, `[4]` IRQ_PENDING, `[5]` WDG_EXPIRED |
| 0x010  | `IRQ_ACK`         | RW     | Non-zero write clears `IRQ_PENDING` / DMA status and completes an active handshake |
| 0x014  | `FAULT_CODE`      | RW     | `1` = DMA descriptor error, `2` = handshake timeout, `3` = watchdog expired; write `0` to clear fault |
| 0x020  | `DMA_SRC_LO`      | RW     | Source byte offset in 4 KiB DMA BRAM (4-byte aligned) |
| 0x024  | `DMA_DST_LO`      | RW     | Destination byte offset in 4 KiB DMA BRAM (4-byte aligned) |
| 0x028  | `DMA_LEN_BYTES`   | RW     | Transfer length in bytes (non-zero, multiple of 4, within 4 KiB) |
| 0x02C  | `DMA_CONTROL`     | RW     | `[0]` START (self-clearing), `[1]` IRQ_EN |
| 0x030  | `DMA_STATUS`      | RO     | `[0]` BUSY, `[1]` DONE, `[2]` ERROR |
| 0x040  | `HANDSHAKE`       | RW     | `[0]` CMD_VALID, `[1]` ACK_VALID, `[2]` TIMEOUT |
| 0x044  | `HEARTBEAT`       | RO/W   | Free-running cycle heartbeat; any write kicks/reloads the watchdog |
| 0x050  | `TIME_LO`         | RO     | Lower 32 bits of 64-bit cycle counter (atomically snapshots `TIME_HI`) |
| 0x054  | `TIME_HI`         | RO     | Upper 32 bits captured when `TIME_LO` was read |
| 0x058  | `WDG_LOAD`        | RW     | Watchdog reload cycles (default 100,000,000 = 1.0 s @ 100 MHz) |
| 0x05C  | `WDG_COUNT`       | RO     | Current watchdog countdown value |
| 0x060  | `HS_TIMEOUT_LOAD` | RW     | Handshake timeout cycles (default 10,000,000 = 100 ms @ 100 MHz) |
| 0x070  | `PWM_CTRL`        | RW     | `[3:0]` channel enable, `[7:4]` channel polarity invert |
| 0x074  | `PWM_PERIOD`      | RW     | Shared 32-bit PWM period in cycles (double-buffered) |
| 0x078..0x084 | `PWM_DUTY0..3` | RW | Per-channel 32-bit duty cycle (double-buffered) |
| 0x090  | `CAP_CTRL`        | RW     | `[3:0]` channel enable, `[7:4]` 0=rising / 1=falling, `[8]` clear counters (self-clearing) |
| 0x094  | `CAP_DEBOUNCE`    | RW     | Glitch-filter debounce window in cycles (`0` = bypass) |
| 0x098  | `CAP_STATE`       | RO/W1C | `[3:0]` debounced inputs, `[7:4]` sticky edge flags (W1C) |
| 0x0A0..0x0AC | `CAP_COUNT0..3` | RO | Per-channel edge counters |
| 0x0B0..0x0BC | `CAP_TS0..3` | RO | Per-channel 32-bit `TIME_LO` timestamp of latest edge |

### AXI GPIO channels

| Channel | Width | Direction | Port            | Pins                                   |
|---------|-------|-----------|-----------------|----------------------------------------|
| 1       | 4     | output    | `gpio_out[3:0]` | PMOD, see `constraints/pmod_common.xdc` |
| 2       | 4     | input     | `gpio_in[3:0]`  | PMOD, see `constraints/pmod_common.xdc` |

Channel 2 is retimed by `rtl/zion_gpio_sync.v` (two flops in `pl_clk0`) before it
reaches the GPIO, so a change is visible two clocks (20 ns) later.

AXI GPIO register offsets (PG144), verified against the IP:

| Offset | Register    | Notes                                                  |
|--------|-------------|--------------------------------------------------------|
| 0x000  | `GPIO_DATA` | channel 1 data (output value)                           |
| 0x004  | `GPIO_TRI`  | channel 1 tristate; 0 = driven                          |
| 0x008  | `GPIO2_DATA`| channel 2 data (input value)                            |
| 0x00C  | `GPIO2_TRI` | channel 2 tristate; 1 = input                           |
| 0x11C  | `GIER`      | global interrupt enable (bit 31)                        |
| 0x120  | `IP_ISR`    | interrupt status, channel 2 = bit 1                     |
| 0x128  | `IP_IER`    | interrupt enable, channel 2 = bit 1                     |

Channel 2 latches an interrupt on any input change once `GIER` bit 31 and
`IP_IER` bit 1 are set; clear it by writing the bit back to `IP_ISR`.

## Interrupts

```
axi_gpio_0/ip2intc_irpt --> xlconcat_irq/In0 --> axi_intc_0/intr[0]
zion_pl_core_0/irq_o    --> xlconcat_irq/In1 --> axi_intc_0/intr[1]
axi_intc_0/irq          --> PS pl_ps_irq0[0]
```

| Source                   | AXI INTC input | PS input        | GIC SPI | GIC ID | DT `interrupts` (on GIC) |
|--------------------------|----------------|-----------------|---------|--------|--------------------------|
| `axi_intc_0/irq`         | n/a            | `pl_ps_irq0[0]` | 89      | 121    | `<0 89 4>` (level-high)  |
| `axi_gpio_0` channel 2   | `intr[0]`      | via INTC        | n/a     | n/a    | `<0 2>` on `axi_intc_0` (input 0, level-high) |
| `zion_pl_core_0/irq_o`   | `intr[1]`      | via INTC        | n/a     | n/a    | `<1 2>` on `axi_intc_0` (input 1, level-high) |

`pl_ps_irq0[0..7]` map to SPI 89..96 (GIC IDs 121..128) on the Zynq UltraScale+
(UG1085, interrupt table). Unused: `pl_ps_irq0[1..7]`, `pl_ps_irq1[*]`.

### AXI INTC register offsets

PG099, used by the R5 firmware and by anything driving the controller directly:

| Offset | Register | Access | Notes                                                  |
|--------|----------|--------|--------------------------------------------------------|
| 0x000  | `ISR`    | R/W    | interrupt status; bit *n* = input *n*                    |
| 0x004  | `IPR`    | R      | `ISR & IER`                                              |
| 0x008  | `IER`    | R/W    | per-input enable                                         |
| 0x00C  | `IAR`    | W      | acknowledge; writing 1 clears `ISR` bit                  |
| 0x010  | `SIE`    | W      | atomic set of `IER` bits                                 |
| 0x014  | `CIE`    | W      | atomic clear of `IER` bits                               |
| 0x018  | `IVR`    | R      | 1-based ordinal of the highest-priority pending input; all-ones when idle |
| 0x01C  | `MER`    | R/W    | bit 0 = master IRQ enable, bit 1 = hardware interrupt enable (write-once) |
| 0x020  | `IMR`    | R/W    | fast-interrupt mode; not present in this design          |
| 0x100+ | `IVAR`   | R/W    | vector addresses; fast-interrupt only, not present       |

Programming order: set `IER`, then `MER = 0x3` (`ME` + `HIE`). Because the input
here is level-sensitive, clear the source (`IP_ISR` of the GPIO) **before**
acknowledging in `IAR`, or the input re-latches immediately.

### APU vs RPU ownership

PL-to-PS interrupts go to **both** the APU GIC-400 and the RPU GIC-390. Exactly one
side may own `axi_intc_0` and `axi_gpio_0` at a time:

- **APU (Linux, default):** keep the `axi_intc_0` and `axi_gpio_0` nodes in the
  overlay as below. Linux enables SPI 89 on the APU GIC.
- **RPU (R5 firmware):** drop both nodes from the Linux device tree (or set
  `status = "disabled"`), protect the address range with XPPU/XMPU if required, and
  enable GIC ID 121 on the RPU GIC in the firmware. Never enable SPI 89 on both GICs.

Zion-RPU today drives PS MIO GPIO (`zion_rpu_board.h`), not this PL GPIO. Moving it
onto `axi_gpio_0` is possible later and would use the RPU path above.

## Device-tree overlay sketch (for the APU case)

Not generated or tested. The authoritative overlay should come from the XSA via
the SDT / `lopper` flow in meta-zion; this is a cross-check only, and `lopper`
output should win whenever the two disagree.

```dts
/dts-v1/;
/plugin/;

&fpga_full {
    firmware-name = "zion.bit.bin";
};

&amba {
    axi_intc_0: interrupt-controller@a0030000 {
        compatible = "xlnx,axi-intc-4.1", "xlnx,xps-intc-1.00.a";
        reg = <0x0 0xa0030000 0x0 0x10000>;
        interrupt-controller;
        #interrupt-cells = <2>;
        xlnx,num-intr-inputs = <1>;
        xlnx,kind-of-intr = <0x0>;      /* bit n = 0 -> input n is level-sensitive */
        interrupt-parent = <&gic>;
        interrupts = <0 89 4>;
        interrupt-names = "irq";
        clocks = <&zynqmp_clk 71>;       /* PL0_REF */
    };

    axi_gpio_0: gpio@a0020000 {
        compatible = "xlnx,axi-gpio-2.0", "xlnx,xps-gpio-1.00.a";
        reg = <0x0 0xa0020000 0x0 0x10000>;
        gpio-controller;
        #gpio-cells = <2>;
        interrupt-controller;
        #interrupt-cells = <2>;
        interrupt-parent = <&axi_intc_0>;
        interrupts = <0 2>;
        xlnx,is-dual = <1>;
        xlnx,gpio-width = <4>;
        xlnx,all-inputs = <0>;
        xlnx,all-outputs = <1>;
        xlnx,gpio2-width = <4>;
        xlnx,all-inputs-2 = <1>;
        xlnx,all-outputs-2 = <0>;
        xlnx,interrupt-present = <1>;
        clocks = <&zynqmp_clk 71>;       /* PL0_REF */
    };
};
```

TBD: the `interrupts = <0 2>` cells on `axi_intc_0` copy what AMD's generated
`pl.dtsi` shows for a level-high GPIO input (input index 0, trigger 2); confirm
against the SDT output. `&zynqmp_clk 71` is `PL0_REF` on ZynqMP.
`zion-fpga-loader` in meta-zion loads `/lib/firmware/zion.bit.bin` plus
`/lib/firmware/zion.dtbo` with `fpgautil`.

## For Zion-HAL

`zion_pl_core_0` implements the `Zion-HAL` PS-PL deterministic I/O register
contract (`platform_zynq.h`) at `0xA000_0000` (`ID = 0x5A494F4E` `"ZION"`,
`VERSION = 1`) and exposes the 4 KiB dual-port DMA BRAM window at `0xA001_0000`,
ready to bind to `generic-uio` (`/dev/uio0`, `/dev/uio1`) with `UioAxilBackend`.
`axi_gpio_0` (`0xA002_0000`) remains available via `gpio-xilinx` or UIO and
drives `gpio_out[3:0]` by default (`CONTROL.PWM_OUT_SEL = 0`).
