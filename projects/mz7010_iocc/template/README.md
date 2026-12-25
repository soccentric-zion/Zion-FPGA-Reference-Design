# Template project template — board mz7010_iocc

Generated from `templates/project/` by `make new-project` / `make project`.

- `project.meta` — board, part, board part and PS family (read by
  `scripts/create_generic_project.tcl`)
- `bd.tcl` — baseline block design (processing_system7 PS + `proc_sys_reset` and one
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
make project   BOARD=mz7010_iocc PROJECT=template
make add-ip    BOARD=mz7010_iocc PROJECT=template IPS="<ip> [<ip> ...]"
make bitstream BOARD=mz7010_iocc PROJECT=template
make ship      BOARD=mz7010_iocc PROJECT=template
```

`make ship` stages the bitstream, XSA, manifest/checksums and the C firmware
drivers (`ip/<ip>/src/`) for every IP in `ip.list` under
`build/release/mz7010_iocc/template/`.
