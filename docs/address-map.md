# Address map and interrupts

Source of truth: `bd/zion_bd.tcl`. Keep this file in sync with it. Same map on
KR260 and KV260; only the pin constraints differ.

**Status:** designed, not yet built in Vivado or checked on hardware.

## AXI address map

The PL peripherals sit behind `M_AXI_HPM0_FPD` (32-bit data, `pl_clk0` = 100 MHz),
whose window starts at `0xA000_0000`.

| Peripheral   | IP                | Base          | Size   | Linux compatible               |
|--------------|-------------------|---------------|--------|--------------------------------|
| `axi_gpio_0` | AXI GPIO 2.0      | `0xA002_0000` | 64 KiB | `xlnx,xps-gpio-1.00.a`         |
| `axi_intc_0` | AXI INTC 4.1      | `0xA003_0000` | 64 KiB | `xlnx,xps-intc-1.00.a`         |

Reserved, not implemented yet:

| Window        | Reserved for                                            |
|---------------|---------------------------------------------------------|
| `0xA000_0000` | Zion "ZION" AXI register block, control window (Zion-HAL `platform_zynq.h`) |
| `0xA001_0000` | Matching DMA window                                     |

`0xA000_0000`/`0xA001_0000` are deliberately kept free instead of holding the
reference peripherals: they are the most common PL base addresses in AMD's Kria
examples, and Zion-HAL still probes the Kria node names `a0000000.csi` and
`a0010000.audio`. Putting the GPIO/INTC there would risk overlapping nodes that
the base device tree may already declare.

Both the APU (Cortex-A53) and the RPU (Cortex-R5F) can reach these addresses
through the PS interconnect. The RPU's lower-latency path to the PL is
`M_AXI_HPM0_LPD` at `0x8000_0000`, which this design does not use yet.

### AXI GPIO channels

| Channel | Width | Direction | Port            | Pins                            |
|---------|-------|-----------|-----------------|---------------------------------|
| 1       | 4     | output    | `gpio_out[3:0]` | PMOD, see `constraints/<board>.xdc` |
| 2       | 4     | input     | `gpio_in[3:0]`  | PMOD, see `constraints/<board>.xdc` |

Register offsets are the standard AXI GPIO ones (PG144): `GPIO_DATA` 0x000,
`GPIO_TRI` 0x004, `GPIO2_DATA` 0x008, `GPIO2_TRI` 0x00C, `GIER` 0x11C,
`IP_IER` 0x128, `IP_ISR` 0x120. Channel 2 raises an interrupt on any input change
once `GIER` and `IP_IER` bit 1 are set.

## Interrupts

```
axi_gpio_0/ip2intc_irpt --> axi_intc_0/intr[0]
axi_intc_0/irq          --> PS pl_ps_irq0[0]
```

| Source               | AXI INTC input | PS input        | GIC SPI | GIC ID | DT `interrupts` (on GIC) |
|----------------------|----------------|-----------------|---------|--------|--------------------------|
| `axi_intc_0/irq`     | n/a            | `pl_ps_irq0[0]` | 89      | 121    | `<0 89 4>` (level-high)  |
| `axi_gpio_0` channel 1/2 | `intr[0]`  | via INTC        | n/a     | n/a    | `<0 ...>` on `axi_intc_0` (input 0) |

`pl_ps_irq0[0..7]` map to SPI 89..96 (GIC IDs 121..128) on the Zynq UltraScale+
(UG1085, interrupt table). Unused: `pl_ps_irq0[1..7]`, `pl_ps_irq1[*]`.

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
the SDT / `lopper` flow in meta-zion; this is a cross-check.

```dts
/dts-v1/;
/plugin/;

&fpga_full {
    firmware-name = "zion.bit.bin";
};

&amba {
    axi_intc_0: interrupt-controller@a0010000 {
        compatible = "xlnx,xps-intc-1.00.a";
        reg = <0x0 0xa0030000 0x0 0x10000>;
        interrupt-controller;
        #interrupt-cells = <2>;
        xlnx,num-intr-inputs = <1>;
        xlnx,kind-of-intr = <0x0>;
        interrupt-parent = <&gic>;
        interrupts = <0 89 4>;
    };

    axi_gpio_0: gpio@a0000000 {
        compatible = "xlnx,xps-gpio-1.00.a";
        reg = <0x0 0xa0020000 0x0 0x10000>;
        gpio-controller;
        #gpio-cells = <2>;
        xlnx,is-dual = <1>;
        xlnx,gpio-width = <4>;
        xlnx,all-outputs = <1>;
        xlnx,gpio2-width = <4>;
        xlnx,all-inputs-2 = <1>;
        interrupt-controller;
        #interrupt-cells = <2>;
        interrupt-parent = <&axi_intc_0>;
        interrupts = <0 2>;
        clocks = <&zynqmp_clk 71>;
    };
};
```

TBD: the trigger cell of `interrupts = <0 2>` on `axi_intc_0` copies what AMD's
generated `pl.dtsi` files usually show; confirm it against the SDT output, since
the GPIO interrupt is level-high. `&zynqmp_clk 71` is `PL0_REF` on ZynqMP. `zion-fpga-loader` in meta-zion loads
`/lib/firmware/zion.bit.bin` plus `/lib/firmware/zion.dtbo` with `fpgautil`.

## For Zion-HAL

Zion-HAL's PS-PL backend opens UIO devices (`/dev/uio0`, `/dev/uio1` in
`platform_zynq.h`) and expects a "ZION" magic register block. This reference
design has **no** such register block yet; it only provides the standard AXI
GPIO and INTC. Use the Linux `gpio-xilinx` driver (`/dev/gpiochipN`, label
`a0000000.gpio`) or bind `axi_gpio_0` to `uio_pdrv_genirq` instead.
