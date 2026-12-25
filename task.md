# Review task list — Zion-FPGA-Reference-Design

Deep static review of this repository only (baseline `07c5ccb`). No sibling repository was
modified; cross-repo consequences are recorded as follow-ups, not fixed here.

Baseline checks run before writing this list:

- `make lint` — passes (`scripts/check_boards.py` reports 25 HDL projects + 13 BDF parts valid;
  Tcl/XDC brace/line-ending lint passes; shellcheck is skipped because it is not installed).
- Static scan of `scripts/`, `projects/`, `ip/`, `bdf/`, docs and `issues.md`.
- No Vivado 2025.2, XSim, or hardware was available, so items marked **verify in Vivado/hardware**
  are evidence-backed findings that still need the first real run to classify the final failure
  mode.

Legend: **P0** wrong/unusable artifact or build-blocking · **P1** correctness/robustness ·
**P2** integration/maintenance · **P3** documentation/cosmetic.
Every item below has a status in the summary table and a resolution note in the
"Resolution summary" section; the detailed sections keep the original evidence and
verification steps.

## Summary

| ID | Sev | Area | Finding | Status |
|---|---|---|---|
| TASK-01 | P0 | `projects/zion/bd/zion_bd.tcl` | IRQ net connects a 1-bit controller output to the 8-bit `pl_ps_irq0` bus instead of bit 0 | fixed |
| TASK-02 | P1 | `projects/zion/` | No ZION register/DMA block, no DT overlay generation, and no RPU/APU ownership implementation | partially fixed — control block/overlay/docs fixed; DMA window + RPU firmware deferred (external) |
| TASK-03 | P1 | `scripts/`, release flow | Built artifact names do not match the firmware/overlay contract; no release packaging or checksums | fixed in repo — release staging/overlay added; meta-zion recipe deferred (cross-repo) |
| TASK-04 | P1 | `ip/` | `microphone_PDM` package is broken: `component.xml` references 28 excluded/missing files | fixed — broken microphone_PDM package removed |
| TASK-05 | P1 | `ip/v_osd_v6_0/` | IP-XACT model name (`v_osd`) does not match the shell module (`v_osd_v6_0`); cmodel files missing; shell has no logic | fixed — metadata aligned; shell remains documented black-box |
| TASK-06 | P1 | `ip/` packaging Tcl | `makeip` packaging is broken by missing logo paths, wrong `led_mgr` IP name, and wrong `hdmi_720p` top | fixed |
| TASK-07 | P1 | `scripts/ip_common.tcl` | `ip/interfaces` (IP-XACT interface metadata) cannot be selected through `ip.list`; non-HDL/non-component entries abort | fixed — ip_common handles interface XML and appends repo paths |
| TASK-08 | P1 | `projects/*/*/create_project.tcl` | `clean=yes` branch opens the wrong block-design filename in all 25 projects | fixed |
| TASK-09 | P1 | `projects/*/*/*.tcl` | 23 `current_proj` typos in Vitis directives; verify against the claimed 2024.1 successful run | fixed |
| TASK-10 | P1 | `scripts/create_project.tcl` | Generic K26 SOM fallback still requires a carrier board part; fallback is not self-sufficient | fixed |
| TASK-11 | P2 | `Makefile`, `scripts/vivado-docker.sh` | Podman is detected by the Makefile but the wrapper hard-requires Docker; license files outside the repo are not mounted | fixed |
| TASK-12 | P2 | `Makefile`, `scripts/create_hdl_project.tcl` | `JOBS` is ignored by migrated HDL builds; no incremental/reuse or HDL clean/hdl-force path | fixed |
| TASK-13 | P2 | `ip/` catalog | Catalog is largely disconnected from every project (`ip.list` empty except one IP); no `makeip`/package-validation target and no Vivado regression for 22+ cores | fixed tooling — ip-check/ip-package wired; Vivado package run pending |
| TASK-14 | P2 | `ip/` RTL conversions | Unverified ported behaviour: async sampler in `debounce`, width-gated video ports, carried HDMI decode note | fixed — video_d2 bug + width tie-offs + docs; no per-core simulation regression yet |
| TASK-15 | P2 | `scripts/check_boards.py`, lint | Static validation misses BDF interface names, IP package completeness, duplicate modules, orphan files, `bdf/*.xdc` | fixed — check_boards/check_ip/Makefile lint extended |
| TASK-16 | P2 | `projects/uz7ev_evcc/` | Orphan/inconsistent files: unused `uz7ev_evcc_factest.xdc`, unused duplicate `vcu_scd.tcl` | fixed |
| TASK-17 | P2 | `projects/k24_iocc/` | Dead `bdf_path` code and wrong relative fallback path in `custom_import_constraints` | fixed |
| TASK-18 | P2 | `scripts/validate_ip_licenses.tcl` | License check is regex/table brittle and cannot distinguish all report statuses; skipped projects can mask real errors | fixed |
| TASK-19 | P2 | `scripts/check_boards.py` | BDF name comparison is case-insensitive while BDF XML names are mixed-case (`Ultra96v2`, `ZUBoard_1CG`); confirm Vivado behaviour | fixed |
| TASK-20 | P2 | `projects/`, docs | KR260 PMOD mapping/header order and 2025.2/hardware validation remain unverified; `issues.md` carries known-open items | deferred — needs Vivado 2025.2/hardware/licenses; checklist added |
| TASK-21 | P3 | `ip/hdmi_720p`, `ip/zed_hdmi_out` | Width-gated `generate` leaves outputs undriven for non-16-bit `C_DATA_WIDTH`; document/packaging supported widths | fixed — unmatched widths tied off and documented |
| TASK-22 | P3 | `docs/`, `README.md`, `issues.md` | Documentation drift: duplicate `## Summary`, missing `ISSUE-17` entries, stale entity name, artifact-name mismatch in DT sketch | fixed |
| TASK-23 | P3 | `scripts/vivado_common.tcl`, `scripts/build.tcl` | Error counter unavailable (`-1`) silently disables error gates; timing gate also skips when no paths | fixed |
| TASK-24 | P3 | `Makefile` | `shellcheck` quietly skipped when absent; no Python/script regression tests in CI | fixed |
| TASK-25 | P3 | `ip/interfaces`, `ip/README.md` | IP-XACT interface files have no owner/registration path and no doc explaining how a project consumes them | fixed |
| TASK-26 | P3 | `scripts/ip_common.tcl` | `set_property ip_repo_paths $repos` overwrites existing repository paths instead of appending | fixed |
| TASK-27 | P3 | `projects/zion/constraints/` | `IOSTANDARD`/`DRIVE`/`SLEW` and bank-voltage assumptions are not checked for KR260 (still unverified) | deferred — needs KR260 hardware verification; checklist added |

---

## Resolution summary

All statically actionable items were implemented in this tree and covered by
`make lint` (`check_boards.py`, `check_ip.py`, Python syntax, Tcl/XDC). No Vivado,
XSim or hardware was available in the working environment, so runtime verification
still follows `docs/verification-checklist.md`.

- **TASK-01** — `zion_bd.tcl` now connects `axi_intc_0/irq` to
  `zynq_ultra_ps_e_0/pl_ps_irq0[0]`.
- **TASK-02** — added `projects/zion/rtl/zion_ctrl.v` (AXI4-Lite v1.0 control block:
  MAGIC/VERSION/SCRATCH/CAPS/IRQ_STATUS/IRQ_ENABLE at `0xA000_0000`), wired through
  the SmartConnect with 3 MI, added `zion_ctrl_tb.v`, reference overlay
  `projects/zion/overlay/zion-overlay.dts`, and updated `docs/address-map.md`.
  DMA window (`0xA001_0000`) and RPU firmware hand-off remain explicitly scoped out
  for the external `Zion-RPU`/HAL work.
- **TASK-03** — added `scripts/stage_release.sh` and `make release` staging
  `zion.bit.bin`, `zion.bit`, `zion.xsa`, `zion-overlay.dts`/`zion.dtbo`,
  `manifest.txt` and `SHA256SUMS`; DT sketch now matches. meta-zion recipe remains a
  cross-repo follow-up.
- **TASK-04/05** — removed the broken `microphone_PDM` package; aligned
  `v_osd_v6_0` component/model naming and removed missing cmodel entries; documented
  the remaining black-box shell.
- **TASK-06** — fixed all packaging Tcl logo paths, `led_mgr` name, `hdmi_720p` top;
  `makeip.tcl` supports `--temp` scratch builds and `make ip-package`.
- **TASK-07/26** — `ip_common.tcl` accepts XML-only interface directories, appends to
  existing `ip_repo_paths`, and `ip/README.md` documents `ip/interfaces` selection.
- **TASK-08/09/10** — fixed all 25 `clean=yes` `.bd` paths, all 23 `current_proj`
  typos, exact BDF board-part casing, and the generic K26 SOM fallback path.
- **TASK-11** — `vivado-docker.sh` supports Docker or Podman and mounts existing
  external license files read-only.
- **TASK-12** — `create_hdl_project.tcl` honors `JOBS`/optional jobs arg and
  `HDL_CLEAN=yes`; Makefile passes them.
- **TASK-13/15/24** — added `scripts/check_ip.py`, extended `check_boards.py`, wired
  both into `make lint`/`make check` with Python syntax checks and `ip-check` /
  `ip-package` targets; `make lint` scans `bdf` XDC too.
- **TASK-14/21** — fixed `custom_hdmi_in` `video_d1` decode bug and undriven
  non-16-bit outputs in `custom_hdmi_in`/`custom_hdmi_out`/`zed_hdmi_out`; documented
  width limits.
- **TASK-16/17** — removed orphaned `uz7ev_evcc_factest.xdc`, dead `vcu_scd.tcl` and
  unused dualcam base XDC; removed K24 dead `bdf_path` fallback code.
- **TASK-18/19/23** — rebuilt `validate_ip_licenses.tcl` table parsing/whitelist and
  added guards to migrated project flows; exact-case BDF validation; loud warnings
  when Vivado error counter is unavailable.
- **TASK-22/25** — refreshed README, address map, SV port map, projects/IP/BDF READMEs
  and `issues.md`; added `docs/verification-checklist.md`.
- **TASK-20/27** — deferred to real Vivado 2025.2 / licensed-HDMI / hardware runs;
  captured as an explicit checklist and in `issues.md`.

---

## Detailed findings

### TASK-01 — `pl_ps_irq0` bus is connected without bit index (P0)

**File:** `projects/zion/bd/zion_bd.tcl:143-144`

```tcl
connect_bd_net [get_bd_pins axi_gpio_0/ip2intc_irpt] [get_bd_pins axi_intc_0/intr]
connect_bd_net [get_bd_pins axi_intc_0/irq] [get_bd_pins zynq_ultra_ps_e_0/pl_ps_irq0]
```

The header and `docs/address-map.md` both document the path as `pl_ps_irq0[0]` (SPI 89 /
GIC ID 121), but the Tcl connects the scalar `axi_intc_0/irq` to the whole 8-bit
`pl_ps_irq0` port. On a real BD this is at best a width/bus mismatch DRC and at worst
an unintended vector connection. The INTC input is also connected as the whole `intr`
pin; confirm whether that pin is `intr[0:0]` or `intr[0:0]` scalar in the installed
`axi_intc` version.

**Impact:** first `make project`/`validate_bd_design` can fail, or the GIC sees the
wrong interrupt line. Cannot be caught by `make lint`.

**Suggested fix:** connect `pl_ps_irq0[0]` explicitly (and `axi_intc_0/intr[0]` if that
is the bus pin) and update the header comment only if the actual connection differs.

**Verify:** run `make project BOARD=kr260 FORCE=1` and inspect the BD validation log;
then inspect the generated `.hwh`/XSA interrupt line.

---

### TASK-02 — ZION contract block, overlay generation, and RPU path are missing (P1)

**Files:** `docs/address-map.md:22-25,169-171`, `README.md:103`,
`projects/zion/bd/zion_bd.tcl` (no ZION cell), `scripts/` (no overlay/export script)

- `0xA000_0000` / `0xA001_0000` are reserved in the BD and docs for the Zion control
  and DMA windows, but no RTL/IP exists in this repo, so `Zion-HAL` UIO/magic-register
  probes have nothing to bind to.
- No device-tree overlay is generated or validated from the XSA; only a sketch exists
  in `docs/address-map.md`. The `firmware-name = "zion.bit.bin"` in that sketch does not
  match the build output names.
- `docs/address-map.md` says the RPU path (`M_AXI_HPM0_LPD`, `0x8000_0000`) is not used
  and the RPU currently drives MIO GPIO. There is no RPU firmware hand-off, XPPU/XMPU
  protection, or IRQ-ownership automation for the PL interrupt.

**Impact:** the Zion product's main on-device contract is absent from the reference
design; the only usable peripherals are generic AXI GPIO and AXI INTC.

**Suggested fix (split if needed):** implement the ZION register block + DMA window
(or explicitly scope it out with a versioned HAL contract), add an XSA-to-DT overlay
script/validate target, and document/implement the APU-vs-RPU interrupt owner.

**Verify:** `make project` produces an XSA whose `lopper`/SDT overlay includes the ZION
nodes; `Zion-HAL` probe succeeds against the built XSA.

---

### TASK-03 — Artifact naming and release packaging mismatch (P1)

**Files:** `scripts/build.tcl:47-50`, `Makefile:bitstream`, `README.md:103`,
`docs/address-map.md:121,163-164`

`build.tcl` writes `build/<board>/zion_<board>.{bit,bit.bin,xsa}`, while the docs say
the loader loads `/lib/firmware/zion.bit.bin` and the DT sketch sets
`firmware-name = "zion.bit.bin"`. There is no target that stages/renames the per-board
artifacts to `zion.bit.bin` + `zion.dtbo`, no checksums, no release manifest, and no
board metadata. The meta-zion recipe is explicitly unwritten.

**Impact:** release artifacts cannot be consumed directly by `zion-fpga-loader`; a
user must know to rename KR260/KV260 files by hand.

**Suggested fix:** add a `release`/`stage` target producing a per-board directory (or
`zion.bit.bin` + board-specific manifest) with checksums and deterministic names, and
sync the DT sketch/docs. Follow-up in meta-zion: actually install/verify the recipe.

**Verify:** `make release BOARD=kr260` produces files matching the loader contract.

---

### TASK-04 — `ip/microphone_PDM/component.xml` references missing files (P1)

**File:** `ip/microphone_PDM/component.xml`

A static component-file check finds 28 referenced paths under `products/` and
`products/ip_catalog/` that do not exist in the repo (the README says generated
products were excluded). The package cannot be opened/elaborated as-is.

**Suggested fix:** regenerate/package the core from the retained sources, or move the
referenced sources into a tracked `hdl/` layout and update `component.xml`; if the core
is intentionally retained only for provenance, mark/remove it from the usable catalog.

**Verify:** `tclsh`/Vivado IP catalog check that every `<spirit:name>*.sv|*.v|*.xdc|<spirit:name>`
file in every `component.xml` exists.

---

### TASK-05 — `v_osd_v6_0` is a non-functional shell with mismatched model name (P1)

**Files:** `ip/v_osd_v6_0/hdl/sv_forge/chromatic_overlay_v6.sv:11`,
`ip/v_osd_v6_0/component.xml:962,981,3389,3393`,
`docs/systemverilog-port.md:73`

- `component.xml` declares `<spirit:modelName>v_osd</spirit:modelName>`, while the SV
  file defines `module v_osd_v6_0`. The catalog top name and HDL module disagree.
- The SV file is explicitly a port-compatible black-box shell with no logic
  (`// intentionally contains no logic implementation`), and the licensed cmodel
  `.lna` files referenced by `component.xml` are absent.
- `docs/systemverilog-port.md` calls the original entity `v_osd_v6_0_vh_rfs`; neither
  the module name nor the documented source path matches the actual package metadata.

**Impact:** the IP cannot elaborate/implement as packaged; if it is meant to be
documentation-only, the catalog must say so rather than presenting it as reusable.

**Suggested fix:** either restore a real implementation/packaging (with licensed
cmodel handled at install time) and align the module/model name, or remove the core
from the catalog and mark it unsupported.

---

### TASK-06 — IP packaging Tcl files cannot repackage via `scripts/makeip.tcl` (P1)

**Evidence (all under `ip/`):**

- `led_mgr/led_mgr.tcl:18` sets `set_property name {microphone_mgr}` — copy/paste bug;
  the core is named `led_mgr`.
- `led_mgr/led_mgr.tcl:40-42`, `microphone_mgr/microphone_mgr.tcl:40-42`,
  `PWM_w_Int/PWM_w_Int.tcl:43-45` reference `misc/custom_logo.png`, but the tracked
  files are `misc/logo.png`.
- `debounce/debounce.tcl:40-42`, `hdmi_720p/hdmi_720p.tcl:45-47`,
  `vtiming_gen/vtiming_gen.tcl:41-43`, `zed_ali3_controller/zed_ali3_controller.tcl:44-46`
  reference `misc/CUSTOM_EM_sRGB_150x53px.png`, but the tracked files are
  `misc/logo_150x53.png`.
- `hdmi_720p/hdmi_720p.tcl` sets top to `$ip_name` (`hdmi_720p`), while the top module
  in `hdl/sv_forge/hdmi_720p_weaver.sv` is `hdmi`; packaging will fail to find the top.

`scripts/makeip.tcl` sources each packaging script and calls `make_ip`; it is not
wired into the Makefile and is not covered by `make lint`/`check-boards`.

**Suggested fix:** fix the names/paths/top module in each packaging script, add a
`make ip-<name>`/`make ip-check` target and a static check for referenced logo/top
module paths.

**Verify:** run `makeip` for every catalog core that has a `*.tcl` packaging script in a
Vivado session.

---

### TASK-07 — `ip/interfaces` cannot be consumed by any project (P1)

**Files:** `scripts/ip_common.tcl:44-80`, `ip/interfaces/*.xml`

`vz_apply_project_ips` only distinguishes:
1. directory with `component.xml` → add to `ip_repo_paths`;
2. otherwise → collect `.v`/`.sv` files, and error if none.

`ip/interfaces` contains only IP-XACT interface XML (no `component.xml`, no HDL).
Listing it in an `ip.list` errors with "has no component.xml and no HDL sources", and
there is no other registration path for those interface definitions. Custom cores
that reference `custom.com:interface:custom_ali3_*` / `custom_hdmi_*` therefore cannot
resolve their interfaces from this catalog alone.

**Suggested fix:** add explicit handling for the `interfaces` catalog (add its XML
files to `ip_repo_paths` or an IP-XACT interface repository path), and validate that a
project declaring such a core also declares `interfaces`.

---

### TASK-08 — `clean=yes` branch references the wrong `.bd` filename (P1)

**Files:** all 25 `projects/<board>/<variant>/create_project.tcl:12`

```tcl
reset_target all [get_files ${projects_folder}/${board}_${project}.srcs/sources_1/bd/${board}_${project}/${project}.bd]
```

The block design is created as `${board}_${project}.bd` (e.g. `u96v2_sbc_base.bd`),
but the clean branch looks for `${project}.bd` (e.g. `base.bd`) inside the
`${board}_${project}` directory. Every clean invocation resolves an empty file list
and fails or is a no-op.

`scripts/create_hdl_project.tcl:45` also hardcodes `set clean "no"` and does not expose
a Makefile variable, so this branch is currently unreachable through normal targets —
which hides the bug.

**Suggested fix:** use `${board}_${project}.bd` in all 25 scripts and add a
`make clean-hdl`/`CLEAN=yes` path (or remove the dead branch).

---

### TASK-09 — `current_proj` typo in Vitis directives (P1, verify why 2024.1 passed)

**Files:** 23 occurrences across `projects/*/*/*.tcl` (for example
`projects/u96v2_sbc/base/u96v2_sbc_base.tcl:549`,
`projects/zub1cg_sbc/base/zub1cg_sbc_base.tcl:642`,
`projects/uz7ev_evcc/hdmi/uz7ev_evcc_hdmi.tcl:572`).

`set_property platform.design_intent.datacenter "false" [current_proj]` should use
`current_project`. If the installed Vivado rejects the unknown command, every
non-factest migrated project fails while creating Vitis directives. The README claims
a 2024.1 container `make all` built 23 projects, so this needs a check of whether the
container/Vivado provided an alias or whether that run predates these files in their
current form.

**Suggested fix:** replace all `[current_proj]` with `[current_project]` and re-run the
2024.1 build to confirm no other latent abbreviation is being relied on.

---

### TASK-10 — Generic K26 SOM fallback still hard-requires a carrier part (P1)

**File:** `scripts/create_project.tcl:90-125`

The comments/ISSUE-01 claim a loud fallback to the generic `k26c` SOM part, but after
selecting `som_part` the script still fails unless `carrier_part` matches
`kr260_carrier`/`kr260_som` or `kv260`/`kv260_som`/`kv260_carrier`. On a minimal
Vivado board store with only the generic K26 part there is no fallback, so the
"fallback" path aborts at the next check. Also, when the fallback carrier is
`kr260_som` (same family as the SOM part), `board_connections` is derived from the
SOM part itself — verify this self-reference is valid for Vivado.

**Suggested fix:** either provide a carrier-less board_connections fallback with a
clear warning, or fail before claiming generic-SOM support and document the required
board files. Add a guard if `carrier_part == som_part`.

---

### TASK-11 — Podman/Docker wrapper mismatch and license mount gap (P2)

**Files:** `Makefile:35`, `scripts/vivado-docker.sh:27,54-56`

- The Makefile selects `scripts/vivado-docker.sh` when either `docker` or `podman`
  exists, but the script hard-fails unless `docker` exists and calls `docker`/`docker
  build`/`docker run` directly. A Podman-only host gets a misleading failure.
- `vivado-docker.sh` mounts only `$repo_root`. License env vars are passed through,
  but a license file path outside the repo (common `/opt/Xilinx.lic`) is not mounted,
  so Vivado cannot see it inside the container.

**Suggested fix:** support `docker` or `podman` (or an explicit `DOCKER` variable),
and bind-mount license files (or document that licenses must live under the repo /
use a license server).

---

### TASK-12 — `JOBS` ignored for migrated HDL projects; no reuse/clean UX (P2)

**Files:** `scripts/create_hdl_project.tcl:50-53`,
`projects/*/*/create_project.tcl` (`custom_create_project` always `-force`),
`Makefile:hdl-project,hdl-all`

`create_hdl_project.tcl` ignores the Makefile's `JOBS` variable and derives
`numberOfCores` from `nproc`. `make hdl-project`/`make hdl-all` always recreate the
project (`create_project ... -force`) and have no `FORCE`/incremental/clean contract
like the Zion targets.

**Suggested fix:** pass `JOBS` through (`tclargs <board> <variant> [jobs]` or env),
honor `FORCE`, and document/expose clean behavior.

---

### TASK-13 — IP catalog is mostly untested/unconsumed; no package regression (P2)

**Files:** `ip/README.md`, `projects/*/*/ip.list`, `Makefile`

Only `u96v2_sbc/base` lists one catalog IP (`PWM_w_Int`); every other project's
`ip.list` is empty. `make all` therefore builds none of the other ~21 catalog cores
through a project, and there is no target that packages (`makeip`) or elaborates each
core. The catalog's README rule "keep IP packaging Tcl and metadata with the core so
it can be repackaged independently" is not exercised.

**Suggested fix:** add `make ip-check` (static: file/module/logo/component checks) and
`make ip-package ALL=1` (Vivado `ipx::package_project` per core, using a minimal
wrapper/test), and wire at least one project or a smoke elaboration per core.

---

### TASK-14 — Ported RTL behaviour needs explicit verification/waivers (P2)

**Files/evidence:**

- `ip/debounce/hdl/sv_forge/glitch_tamer.sv` samples the asynchronous `signal_in`
  directly into a shift register with no 2-FF synchronizer (unlike
  `projects/zion/rtl/zion_gpio_sync.v`), and `signal_out` has no reset/initial value.
  Verify this is acceptable for the original use and document the CDC assumption.
- `ip/custom_hdmi_in/hdl/sv_forge/hdmi_ingress_sculptor.sv:183` deliberately preserves
  a VHDL bug (`video_d2` tested twice instead of `video_d1`) and lines 238+ only drive
  the video output registers for `C_DATA_WIDTH == 16` — outputs are undriven for other
  widths.
- `ip/zed_hdmi_out/hdl/sv_forge/zed_hdmi_egress.sv` similarly has a width-gated video
  path; confirm the IP package only exposes supported `C_DATA_WIDTH` values.
- `ip/hdmi_720p/hdl/sv_forge/hue_alchemist.sv` and the DSP48 cascade should be
  exercised in simulation; there is no testbench for any catalog RTL.

**Suggested fix:** add per-core smoke tests or at minimum a documented supported-width
matrix and explicit "preserves upstream behaviour" notes; fix the duplicated
`video_d2` test if it is a real bug, or open an issue for upstream.

---

### TASK-15 — Static checks miss several classes of broken project/IP data (P2)

**File:** `scripts/check_boards.py` and `scripts/lint.*`

Currently validated: required Zion files, `ip.list` directory existence, local XDC
references with simple substitution, `custom-tria:...:part0:<ver>` BDF references,
VHDL-absence, Tcl/XDC brace/line endings.

Not validated, so the issues above escape CI:

- `apply_board_connection -board_interface "<name>"` names against the resolved BDF
  (and the SOM connector prefix convention).
- That an `ip.list` entry is actually usable: has `component.xml` with existing
  referenced files, or has HDL sources, or is recognized interface metadata.
- Duplicate module/package names across catalog files (`adv7511_embed_syncs` is defined
  in both `custom_hdmi_out` and `hdmi_720p`, which would collide if both are ever added
  to one project).
- `component.xml` `<spirit:modelName>` vs top HDL module name (would catch TASK-05).
- IP packaging Tcl logo paths and top-module properties (would catch TASK-06).
- Orphan XDC/`.tcl` files and unused duplicate procedures (TASK-16).
- `bdf/**/*.xdc` files are not in `LINT_SOURCES` (only `scripts`, `ip`, `projects` are
  scanned).
- Duplicate or commented-out `import_files` consistency.

**Suggested fix:** extend `check_boards.py` with the above checks (or add a separate
`check_ip.py`) and make `make lint` fail on them.

---

### TASK-16 — Orphaned/inconsistent files in `uz7ev_evcc` (P2)

- `projects/uz7ev_evcc/base/uz7ev_evcc_factest.xdc` is never imported:
  `custom_import_constraints` in `uz7ev_evcc_base.tcl:8` is commented out, and there
  is no other reference. Either it is dead or the base project is missing its
  constraints.
- `projects/uz7ev_evcc/hdmi_v/vcu_scd.tcl` defines the same `create_hier_cell_vcu`
  procedure as `vcu.tcl` and is never sourced by `uz7ev_evcc_hdmi_v.tcl` (which
  sources `vcu.tcl` only). If both are sourced in any future flow, the second
  definition silently overwrites the first.

**Suggested fix:** delete/rename or wire up the orphan files and make the import
intent explicit.

---

### TASK-17 — Dead `bdf_path` code and wrong fallback path in K24 project (P2)

**File:** `projects/k24_iocc/base/k24_iocc_base.tcl:7-13` (and the identical factest
copy)

`custom_import_constraints` computes `bdf_path`, but never uses it. The fallback
`[file normalize [pwd]/../../bdf]` is also wrong when invoked directly from the
repository root (it resolves two levels above the repo). Compare with the `zub1cg`
scripts, which actually use `${bdf_path}/zub1cg/1.2/ZUBoard_temp.xdc`.

**Suggested fix:** remove the dead variable or use it consistently; for the fallback,
resolve relative to `[info script]`/the repository root (`$repo_root`), not `pwd`.

---

### TASK-18 — License validation is brittle (P2)

**File:** `scripts/validate_ip_licenses.tcl`

- The parser matches `Instance Name` and `$project_name` against the text table from
  `report_ip_status -license_status`; project names with regex metacharacters or
  renamed instances would silently not match, and new status strings (e.g.
  `Design_Linking` / evaluation / standalone) are treated as invalid without an
  explicit mapping.
- It reports a count but doesn't print the project name it matched or the exact failed
  row; combined with the `hdl-all` grep on `"Detected missing license"`, a formatting
  change in the error text or Vivado table changes the classify result.
- Callers in every migrated project run `validate_bd_design` (result unchecked),
  `make_wrapper` (result unchecked), `write_hw_platform` (result unchecked), and
  `validate_hw_platform` (return unchecked) — the Zion scripts got guards in
  ISSUE-04/07, but the migrated scripts did not.

**Suggested fix:** make the license check parse structured output or use a documented
Tcl API, return/print explicit statuses, and apply the same `vz_assert_no_new_errors`
gate used by the Zion flow to the migrated projects.

---

### TASK-19 — Case-insensitive BDF validation may hide a Vivado board-part mismatch (P2)

**Files:** `scripts/check_boards.py:59-60,85-96`, `bdf/*/*/board.xml`

`board.xml` names include `Ultra96v2` and `ZUBoard_1CG`, while project scripts use
`custom-tria:ultra96v2` and `custom-tria:zuboard_1cg`. `check_boards.py` lowercases both
sides. If Vivado board-part lookup is case-sensitive on a given install, the project
fails only at Vivado runtime. Keep case-insensitive matching only if Vivado is known
to accept it; otherwise normalize the board names/scripts or report a warning.

---

### TASK-20 — Known-open verification and hardware risks (P2, partially carried from README/issues)

These remain open because they need Vivado 2025.2, licenses, or hardware:

- `make project`/`make bitstream`/`make sim` have not been run with **Vivado 2025.2**;
  the recorded successful run is the 2024.1 test container (README/Status, issues.md).
- KR260 PMOD pin assignment is an unverified assumption (`constraints/kr260.xdc`);
  physical PMOD header row/order is still TBD (`pmod_common.xdc:30-31`).
- `uz7ev_evcc/hdmi` and `hdmi_v` require the licensed HDMI RX/TX subsystem and are
  skipped unless `REQUIRE_LICENSES=1`.
- `zion-fpga-loader` recipe in `meta-zion` is not written; ZION block / DT overlay
  follows TASK-02/03.
- `herdr.sh` managed-copy invariant is deferred (ISSUE-15); do not edit it here.

**Suggested action:** keep an explicit release checklist requiring a real 2025.2
build of kr260/kv260 + both HDMI projects, a hardware smoke test of GPIO/INTC, and
sign-off of the KR260 pin mapping.

---

### TASK-21 — Width-gated outputs for non-16-bit video IP configurations (P3)

**Files:** `ip/custom_hdmi_in/hdl/sv_forge/hdmi_ingress_sculptor.sv:238-252`,
`ip/zed_hdmi_out/hdl/sv_forge/zed_hdmi_egress.sv:83-93`

Both cores leave video output registers/ports undriven when `C_DATA_WIDTH != 16`.
`component.xml` may expose wider parameter ranges; confirm the package restricts the
user parameter to the supported value or generate an error/default assignment.

---

### TASK-22 — Documentation and traceability drift (P3)

- `README.md` has two `## Summary` headings (summary section and boards section).
- `issues.md` has no `ISSUE-17`, but `ISSUE-17` is cited in
  `projects/zion/bd/zion_bd.tcl:21`, `scripts/build.tcl:61`,
  `scripts/vivado_common.tcl:24`, and both `uz7ev_evcc/hdmi*` scripts. Either add the
  missing issue entry or remove the references.
- `docs/systemverilog-port.md:73` documents the `v_osd_v6_0_vh_rfs` entity but the
  actual SV file/module is `v_osd_v6_0` / `chromatic_overlay_v6.sv`, and the IP-XACT
  model name is `v_osd` (TASK-05).
- `docs/address-map.md` DT sketch uses `firmware-name = "zion.bit.bin"` and
  `&fpga_full`; match this to the actual release layout and confirm SDT/lopper output
  wins as the doc states.
- `ip/README.md` says each core is "self-contained" and "nothing here references a
  board or a project", but `ip/microphone_PDM` and `ip/v_osd_v6_0` are broken as
  packaged and `ip/interfaces` has no described consumer; refresh after TASK-04/05/07.

---

### TASK-23 — Error gates can silently degrade (P3)

**Files:** `scripts/vivado_common.tcl:38-53`, `scripts/build.tcl:87-105`

`vz_error_count` returns `-1` when `get_msg_config` is unavailable/unparseable and
`vz_assert_no_new_errors` then skips the check (`$before >= 0`). Similarly `build.tcl`
skips the WNS gate when no timing path is returned. These are intentional fallbacks,
but should at least print a loud warning and/or be reflected in the final status so a
failed/unsupported Vivado release cannot look like a clean success.

---

### TASK-24 — CI/lint coverage gaps (P3)

- `.basecamp.yml` runs only `make build` (no-op) and `make lint`.
- `make lint` silently skips `shellcheck` when not installed; the environment used
  here has no shellcheck, so `herdr.sh` is effectively unchecked in CI unless the
  image installs it.
- No Python syntax/unit tests for `check_boards.py`/`lint.py` (e.g. `python3 -m py_compile`
  or pytest cases with synthetic bad projects).
- No check of `bdf/**/*.xdc` or `docker/Dockerfile`.
- `make sim` is local-only (needs XSim) and is not part of any target beyond manual
  invocation; add a clear `make check` aggregate and document what needs Vivado.

---

### TASK-25 — IP-XACT interface metadata needs an owner and consumer docs (P3)

**File:** `ip/interfaces/*.xml`, `ip/README.md`

`interfaces` is listed in the catalog table as "IP-XACT metadata | shared interface
definitions", but no README section says how a project adds it, what names it provides,
or which custom cores require it. Combined with TASK-07 this makes the directory
non-consumable.

---

### TASK-26 — `ip_repo_paths` overwrite (P3)

**File:** `scripts/ip_common.tcl:71`

`set_property ip_repo_paths $repos [current_fileset]` replaces any repository paths
already configured in the project (user IP, board-specific repos). Append to the
existing value if present and deduplicate; note `create_hdl_project.tcl` already uses
`bdf_root` via `board.repoPaths` (a different property), so a project that later adds
board repos would not interact here, but user IP repos would be lost.

---

### TASK-27 — KR260 electrical constraints remain an assumption (P3)

**Files:** `projects/zion/constraints/pmod_common.xdc`, `kr260.xdc`

The KR260 uses the KV260 bank-45 pin set by default; `IOSTANDARD LVCMOS33`, `DRIVE 4`,
`SLEW SLOW`, `PULLTYPE PULLDOWN`, and the bank-voltage/Vcco assumptions are only
verified for KV260. Even after TASK-01, a hardware test must confirm the KR260 header
mapping and that the chosen bank supports 3.3 V on that carrier.

---

## Suggested work order

1. **Unblock real Vivado 2025.2 run:** TASK-01 (IRQ index), TASK-09 (`current_proj`),
   TASK-08 (clean path), TASK-10 (fallback), TASK-23 (error gates).
2. **Make the IP catalog trustworthy:** TASK-04, TASK-05, TASK-06, TASK-07, TASK-13,
   TASK-14, TASK-15, TASK-21, TASK-25.
3. **Close the product contract:** TASK-02 (ZION block/overlay/RPU), TASK-03 (release
   artifact staging + meta-zion handoff), TASK-20 (hardware/license verification).
4. **Make tooling/CI boring:** TASK-11, TASK-12, TASK-16, TASK-17, TASK-18, TASK-19,
   TASK-24, TASK-26.
5. **Docs cleanup:** TASK-22, TASK-27.
