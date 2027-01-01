# Zion-FPGA-Reference-Design

Scripted Vivado reference design for the programmable logic of AMD Kria KR260 and KV260.

The repository builds the FPGA part of the Zion platform from Tcl scripts and source code. It also holds a catalog of IP cores, example projects for other AMD boards and a generator for new projects. The main design gives Linux a small register block that [Zion-HAL](https://github.com/soccentric-zion/Zion-HAL) uses to check the FPGA.

## Features

- Zion design for KR260 and KV260, built from one set of scripts
- Release folder with bitstream, device tree overlay, manifest and checksums
- 101 IP cores with C drivers
- 25 HDL example projects, and templates for 16 boards
- Checks that run without Vivado

## Status

The checks that need no Vivado pass. This repository does **not record a complete build with Vivado 2025.2 or a test on a board**; the [verification checklist](docs/verification-checklist.md) is still open.

Known gaps:

- **Most IP cores are starting points.** 22 are implemented; 79 are scaffolds with placeholder logic.
- **KR260 pins are not confirmed.** Check them against your board.
- **There is no DMA engine yet.** Its address range is only reserved.
- **Two HDMI projects** for the `uz7ev_evcc` board need a separate AMD licence.

## Requirements

- Linux, GNU Make and Python 3
- Vivado 2025.2 with Zynq UltraScale+ support, for builds
- `dtc`, for the device tree overlay

If Docker or Podman is present, the Makefile may use a Vivado **2024.1** container. Its output is for testing only. Pass `VIVADO=vivado` to use your own installation.

## Quick start

These commands do not need Vivado:

```bash
git clone https://github.com/soccentric-zion/Zion-FPGA-Reference-Design.git
cd Zion-FPGA-Reference-Design
make boards
make check-boards
make ip-check
```

Build the design for a KV260:

```bash
make release BOARD=kv260 VIVADO=vivado
```

The files for the board are written to `build/release/kv260/`, including `zion.bit.bin`, `zion.xsa` and the overlay.

Create your own project:

```bash
make new-project BOARD=kr260 PROJECT=demo IPS="debounce led_mgr"
```

See the [project workflow](docs/project-workflow.md) for the next steps.

## Address map

| Address | Block |
|---|---|
| `0xA000_0000` | Zion control and status registers |
| `0xA001_0000` | Reserved for DMA |
| `0xA002_0000` | GPIO |
| `0xA003_0000` | Interrupt controller |

The registers are described in the [address map](docs/address-map.md).

## Commands

| Command | Purpose |
|---|---|
| `make boards`, `make ip-list` | List the boards or IP cores |
| `make check-boards`, `make ip-check` | Check the board and IP data |
| `make project BOARD=<board>` | Create the Vivado project |
| `make bitstream BOARD=<board>` | Build the bitstream |
| `make release BOARD=<board>` | Build and package the release folder |
| `make sim` | Run the simulation |
| `make overlay` | Compile the device tree overlay |
| `make new-project`, `make add-ip`, `make remove-ip` | Create or change a project |
| `make hdl-project HDL_BOARD=<board> HDL_PROJECT=<name>` | Build an example project |
| `make clean` | Delete build output |
| `make help` | List all targets and options |

`JOBS=<n>` sets the number of parallel Vivado jobs; the default is 4. `make build` only prints a message, and `make test` does nothing.

## Testing

`make check-boards` and `make ip-check` check the project data without Vivado. `make sim` needs Vivado. For a board test, follow the [verification checklist](docs/verification-checklist.md).

## Repository layout

| Path | Contents |
|---|---|
| `projects/` | Zion design and example projects |
| `ip/` | IP core catalog |
| `bdf/` | Board definition files |
| `templates/` | Template for new projects |
| `scripts/` | Build, check and packaging scripts |
| `docs/` | Guides, address map and the system diagram |

## How it fits

![How Zion-FPGA-Reference-Design fits in](docs/diagrams/system.drawio.svg)

Its block design provides the control and status register window that Zion-HAL expects at `0xA000_0000`.

## Documentation

- [Getting started](docs/getting-started.md)
- [Overview](docs/overview.md)
- [Project workflow](docs/project-workflow.md)
- [Address map](docs/address-map.md)
- [IP catalog](ip/README.md)
- [Example projects](projects/README.md)
- [Changelog](CHANGELOG.md)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). Report security problems as described in [SECURITY.md](SECURITY.md), not in a public issue.

## License

Dual licensed: AGPL-3.0-only ([LICENSE](LICENSE)) or a [proprietary license](LICENSE-PROPRIETARY.md). Third-party code keeps its own license.
