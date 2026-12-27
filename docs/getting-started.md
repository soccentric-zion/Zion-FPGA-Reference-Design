# Getting started with Zion-FPGA-Reference-Design

## Prerequisites

- AMD Vivado 2025.2 for projects, bitstreams and simulation.
- Make and Python 3.

## Build

```bash
make bitstream BOARD=kr260   # or kv260
make release BOARD=kr260     # stage firmware artifacts under build/release/
```

## Run

Load the staged files on the board; the firmware names are described in [address-map.md](address-map.md).

## Test

```bash
make lint   # board and IP definition checks
make sim    # simulation (needs Vivado)
```

## Troubleshooting

- `make build` does nothing: Vivado is not available in CI.
- Review findings are tracked in [issues.md](../issues.md).
