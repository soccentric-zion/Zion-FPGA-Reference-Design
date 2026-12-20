# Zion project

The original Kria K26 reference design for the `kr260` and `kv260` carriers.
Sources live under this directory so the reusable IP catalog in `../ip/` is
kept separate from any individual project.

- `bd/zion_bd.tcl` — block design Tcl
- `constraints/` — shared and per-board XDC
- `rtl/` — project-specific RTL (`zion_gpio_sync.v`)
- `tb/` — testbenches
- `ip.list` — optional catalog IP selected by this project (currently none)
