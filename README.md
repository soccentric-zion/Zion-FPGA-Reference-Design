# Zion-FPGA-Reference-Design

## Overview

Zion-FPGA-Reference-Design is the programmable-logic reference design for Zion on the AMD Kria K26 (KR260 and KV260). It is a scripted Vivado 2025.2 design with a SystemVerilog IP catalog and migrated HDL reference projects.

## How it fits

![How Zion-FPGA-Reference-Design fits in](docs/diagrams/system.drawio.svg)

Its block design provides the control and status register window that Zion-HAL expects at `0xA000_0000`.

## Getting started

See [Getting started](docs/getting-started.md).

Background and reference: [docs/overview.md](docs/overview.md).

## License

Dual licensed: AGPL-3.0-only ([LICENSE](LICENSE)) or a [proprietary license](LICENSE-PROPRIETARY.md). Third-party code keeps its own license.
