# Template project template — board uz3eg_pciec

Generated from `templates/project/` by `make new-project` / `make project`.

- `project.meta` — board, part, board part and PS family (read by
  `scripts/create_generic_project.tcl`)
- `bd.tcl` — baseline block design (zynq_ultra_ps_e PS + `proc_sys_reset` and one
  instance of every catalog IP in `ip.list`; AXI4-Lite slaves are connected
  through a SmartConnect with automatic address assignment, scalar inputs are
  tied off because a generic template has no board pin map), customized per
  project
- `constraints.xdc` — project-local constraints added to `constrs_1`
- `ip.list` — catalog IP selection; every entry is added as IP repository path
  (packaged IP) or RTL source (plain RTL) and instantiated in the block design
  by `bd.tcl`
- `create_project.tcl` — documentation/entry note for the generated project

## Workflow

```sh
make project   BOARD=uz3eg_pciec PROJECT=template
make add-ip    BOARD=uz3eg_pciec PROJECT=template IPS="<ip> [<ip> ...]"
make bitstream BOARD=uz3eg_pciec PROJECT=template
make ship      BOARD=uz3eg_pciec PROJECT=template
```

`make ship` stages the bitstream, XSA, manifest/checksums and the C firmware
drivers (`ip/<ip>/src/`) for every IP in `ip.list` under
`build/release/uz3eg_pciec/template/`.
