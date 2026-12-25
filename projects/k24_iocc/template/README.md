# Template project template — board k24_iocc

Generated from `templates/project/` by `make new-project` / `make project`.

- `project.meta` — board, part, board part and PS family (read by
  `scripts/create_generic_project.tcl`)
- `bd.tcl` — baseline block design (zynq_ultra_ps_e PS + `proc_sys_reset`),
  customized per project
- `constraints.xdc` — project-local constraints added to `constrs_1`
- `ip.list` — catalog IP selection; every entry is added as IP repository path
  (packaged IP) or RTL source (plain RTL) by `scripts/ip_common.tcl`
- `create_project.tcl` — documentation/entry note for the generated project

## Workflow

```sh
make project   BOARD=k24_iocc PROJECT=template
make add-ip    BOARD=k24_iocc PROJECT=template IPS="<ip> [<ip> ...]"
make bitstream BOARD=k24_iocc PROJECT=template
make ship      BOARD=k24_iocc PROJECT=template
```

`make ship` stages the bitstream, XSA, manifest/checksums and the C firmware
drivers (`ip/<ip>/src/`) for every IP in `ip.list` under
`build/release/k24_iocc/template/`.
