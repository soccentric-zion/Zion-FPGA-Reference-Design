# Projects

Every Vivado project lives in its own directory here, separate from the reusable
IP catalog in `../ip/`.

## Zion project

`zion/` holds the Kria K26 reference design used by `make project BOARD=kr260|kv260`:

- `bd/zion_bd.tcl`
- `constraints/`
- `rtl/`
- `tb/`
- `ip.list` (currently empty; only AMD catalog IP is used)

## Migrated hdl projects

`<board>/<variant>/` matches the hdl `boards/<board>/<variant>/` layout. Each
directory contains:

- `<board>_<variant>.tcl` — block design / project helper procedures
- `<board>_<variant>.xdc` and any additional board XDC files
- `create_project.tcl` — project creation/build script adapted from the hdl
  `project_scripts` flow
- `ip.list` — catalog IP this project uses (one name per line; comments start
  with `#`)

Build one with:

```sh
make hdl-project HDL_BOARD=u96v2_sbc HDL_PROJECT=base
```

or directly:

```sh
vivado -mode batch -source scripts/create_hdl_project.tcl -tclargs u96v2_sbc base
```

The migrated hdl designs rely on the `custom-tria` board definition files from
the original hdl flow; install those board files in Vivado before building them.
