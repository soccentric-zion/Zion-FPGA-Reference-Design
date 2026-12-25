# bdf — board definition files for the migrated hdl projects

The migrated reference designs under `projects/<board>/<variant>/` target Avnet/Tria
boards. Vivado finds those boards through a board repository (`board.repoPaths`), so
the definitions are vendored here instead of relying on a manual copy into the Vivado
installation or on a sibling `bdf` checkout from the original hdl flow.

## Source and changes

- Upstream: [Avnet/bdf](https://github.com/Avnet/bdf) `master` (Avnet Board Definition
  Files, Apache-2.0; each board keeps its upstream `LICENSE` and `changelog.txt`).
- Only the board definitions used by this repository are kept:
  `k24_io_dk_som`/`k24_io_dk_carrier`, `microzed_7010`/`microzed_7020`,
  `picozed_{7010,7015,7020,7030}_fmc2`, `ultra96v2`, `ultrazed_3eg_iocc`,
  `ultrazed_3eg_pciecc`, `ultrazed_7ev_cc` and `zub1cg`.
- The board `vendor` attribute is rewritten from `Avnet-tria` to `custom-tria` so the
  board parts referenced by the migrated hdl scripts
  (`custom-tria:<board>:part0:<version>`) resolve unchanged. `scripts/check_boards.py`
  checks board-part names, connector names and `apply_board_connection` interface
  names against these definitions with exact case (`Ultra96v2`, `ZUBoard_1CG`).
  Nothing else in the upstream definitions is modified.

`scripts/create_hdl_project.tcl` adds this directory to `board.repoPaths`, so
`make hdl-project`, `make hdl-all`, `make all-boards` and `make all` work from a clean
checkout. If a native Vivado install already has these boards installed, the extra
repository path is harmless.
