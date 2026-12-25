# Address map and interrupts

Source of truth: `projects/zion/bd/zion_bd.tcl`. Keep this file in sync with it. Same map on
KR260 and KV260; only the pin constraints differ.

**Status:** designed, not yet built in Vivado 2025.2 or checked on hardware. `zion_ctrl`
is implemented as a small reference AXI4-Lite block; the DMA window remains reserved.

## AXI address map

The PL peripherals sit behind `M_AXI_HPM0_FPD` (32-bit data, `pl_clk0` = 100 MHz),
whose window starts at `0xA000_0000`.

| Peripheral   | IP                 | Base          | Size   | Linux compatible               |
|--------------|--------------------|---------------|--------|--------------------------------|
| `zion_ctrl_0`| ZION v1.0 control  | `0xA000_0000` | 64 KiB | `soccentric,zion-ctrl-1.0`     |
| `axi_gpio_0` | AXI GPIO 2.0       | `0xA002_0000` | 64 KiB | `xlnx,xps-gpio-1.00.a`         |
| `axi_intc_0` | AXI INTC 4.1       | `0xA003_0000` | 64 KiB | `xlnx,xps-intc-1.00.a`         |

Reserved, not implemented yet:

| Window        | Reserved for                                            |
|---------------|---------------------------------------------------------|
| `0xA001_0000` | Matching DMA window (`zion_ctrl_0` CAPS.DMA_PRESENT = 0) |

`0xA000_0000`/`0xA001_0000` are the most common PL base addresses in AMD's Kria
examples, and Zion-HAL still probes the Kria node names `a0000000.csi` and
`a0010000.audio`. Putting the GPIO/INTC there would risk overlapping nodes that
the base device tree may already declare, so the ZION control block owns
`0xA000_0000`, the DMA window is reserved at `0xA001_0000`, and the reference
GPIO/INTC remain at `0xA002_0000`/`0xA003_0000`.

Both the APU (Cortex-A53) and the RPU (Cortex-R5F) can reach these addresses
through the PS interconnect. The RPU's lower-latency path to the PL is
`M_AXI_HPM0_LPD` at `0x8000_0000`, which this design does not use yet. RPU
firmware (`Zion-RPU`) still drives PS MIO GPIO and is not wired to this PL
block; see **APU vs RPU ownership** below for the required hand-off contract.

### ZION v1.0 control block (`zion_ctrl_0`)

Implementation: `projects/zion/rtl/zion_ctrl.v` (reference AXI4-Lite slave,
32-bit data, 12-bit byte address). Linux driver: `soccentric,zion-ctrl-1.0`
(UIO or a small platform driver matching the magic value).

| Offset | Register      | Access | Reset        | Notes |
|--------|---------------|--------|--------------|-------|
| 0x000  | `MAGIC`       | RO     | `0x5A494F4E` | ASCII `ZION` |
| 0x004  | `VERSION`     | RO     | `0x0001_0000`| v1.0 |
| 0x008  | `SCRATCH`     | RW     | 0            | byte-strobe writable |
| 0x00C  | `CAPS`        | RO     | `0x0000_0001`| bit0 control present, bit1 DMA present (0) |
| 0x010  | `IRQ_STATUS`  | RW1C   | 0            | pending sources; no sources in v1 |
| 0x014  | `IRQ_ENABLE`  | RW     | 0            | source enables; no sources in v1 |

The block has no IRQ output in v1; the only PL interrupt source is
`axi_gpio_0` channel 2. The DMA window (`0xA001_0000`) is not implemented yet.

### AXI GPIO channels

| Channel | Width | Direction | Port            | Pins                                   |
|---------|-------|-----------|-----------------|----------------------------------------|
| 1       | 4     | output    | `gpio_out[3:0]` | PMOD, see `projects/zion/constraints/pmod_common.xdc` |
| 2       | 4     | input     | `gpio_in[3:0]`  | PMOD, see `projects/zion/constraints/pmod_common.xdc` |

Channel 2 is retimed by `projects/zion/rtl/zion_gpio_sync.v` (two flops in `pl_clk0`) before it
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
axi_gpio_0/ip2intc_irpt --> axi_intc_0/intr[0]
axi_intc_0/irq          --> PS pl_ps_irq0[0]
```

| Source                   | AXI INTC input | PS input        | GIC SPI | GIC ID | DT `interrupts` (on GIC) |
|--------------------------|----------------|-----------------|---------|--------|--------------------------|
| `axi_intc_0/irq`         | n/a            | `pl_ps_irq0[0]` | 89      | 121    | `<0 89 4>` (level-high)  |
| `axi_gpio_0` channel 2   | `intr[0]`      | via INTC        | n/a     | n/a    | `<0 2>` on `axi_intc_0` (input 0, level-high) |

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

## Device-tree overlay (for the APU case)

The checked reference overlay source is
`projects/zion/overlay/zion-overlay.dts`; `make release` stages it with the
bitstream and compiles `zion.dtbo` when `dtc` is available (`make overlay` also
compiles it into `build/overlay/`). It has not been tested on hardware. The
authoritative overlay should come from the XSA via the SDT / `lopper` flow in
meta-zion; this is a cross-check only, and `lopper` output should win whenever the
two disagree.

```dts
/dts-v1/;
/plugin/;

&fpga_full {
    firmware-name = "zion.bit.bin";
};

&amba {
    zion_ctrl_0: zion-ctrl@a0000000 {
        compatible = "soccentric,zion-ctrl-1.0";
        reg = <0x0 0xa0000000 0x0 0x10000>;
        clocks = <&zynqmp_clk 71>;       /* PL0_REF */
    };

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

Zion-HAL's PS-PL backend opens UIO devices (`/dev/uio0`, `/dev/uio1` in
`platform_zynq.h`) and expects a "ZION" magic register block. `zion_ctrl_0` at
`0xA000_0000` provides the v1.0 identification/control registers (`MAGIC =
0x5A494F4E`, `VERSION = 0x0001_0000`) so a UIO/platform probe can validate the
contract. The DMA window at `0xA001_0000` is still reserved.

For the GPIO/INTC peripherals, use the Linux `gpio-xilinx` driver
(`/dev/gpiochipN`, label `a0020000.gpio`) or bind `axi_gpio_0` to
`uio_pdrv_genirq` until a dedicated Zion driver replaces it. Linux must not
enable SPI 89 simultaneously with RPU firmware (see APU vs RPU ownership above).
