# Known issues — Zion-FPGA-Reference-Design

Findings from a full review of the repository (single commit `7e398f9`), cross-checked
against AMD/Kria public references and against the consumers of this repo
(`meta-zion`'s `zion-fpga-loader`, `Zion-HAL`'s PS-PL backend). Each issue is fixed in
its own commit; the commit hash is recorded in the issue when it lands.

**Legend:** P0 = produces a wrong or unusable artifact · P1 = correctness/robustness ·
P2 = integration/maintenance · P3 = cosmetic or fleet-level.

Status: `fixed (<commit>)` · `deferred` (with reason). Every finding is closed:
15 issues fixed here and verified with `make lint`, ISSUE-15 handed to the fleet
tooling owner because it cannot be fixed from a single repository.

## Summary

| ID | Sev | Area | Title | Status |
|---|---|---|---|---|
| ISSUE-01 | P0 | `scripts/create_project.tcl` | Board-part selection drops carrier PS config; board-part list parsing is not robust | fixed (696f204) |
| ISSUE-02 | P0 | `constraints/` | `kr260.xdc` is a byte copy of `kv260.xdc`; no shared source of truth | fixed (ab0cac3) |
| ISSUE-03 | P0 | `constraints/`, `README.md` | Pin mapping unverified/undocumented against public references | fixed (bd9e6d1) |
| ISSUE-04 | P1 | `bd/zion_bd.tcl` | `validate_bd_design` / `generate_target` / `make_wrapper` results are ignored | fixed (c070469) |
| ISSUE-05 | P1 | `bd/zion_bd.tcl` | Unconnected `gpio_io_i` and a redundant single-input `xlconcat` | fixed (d24e880) |
| ISSUE-06 | P1 | `scripts/` | Version gate and failure handling duplicated; no shared Tcl helper | fixed (0fc4c0e) |
| ISSUE-07 | P1 | `scripts/build.tcl` | `impl_1` never reset, timing probe can throw, no error gate on bitstream | fixed (61ba62a) |
| ISSUE-08 | P1 | `scripts/build.tcl`, `README.md` | No `-bin_file`, so no `zion.bit.bin` for the on-device loader | fixed (59e3c48) |
| ISSUE-09 | P1 | `bd/`, new `rtl/` | Async PMOD inputs drive the AXI GPIO change-detect without synchronizers | fixed (d45d940) |
| ISSUE-10 | P2 | `bd/`, `docs/` | `0xA000_0000` collides with Kria PL nodes and with Zion-HAL's ZION window | fixed (274a659) |
| ISSUE-11 | P2 | `Makefile` | Brittle Vivado version parse; `project` always recreates; no `lint` target | fixed (3b08f79) |
| ISSUE-12 | P2 | `docs/address-map.md` | AXI INTC register map missing; DT sketch incomplete; addresses to refresh | fixed (dd2a7e9) |
| ISSUE-13 | P2 | `README.md` | Feature table/limitations out of date after the fixes above | fixed (62bd920) |
| ISSUE-14 | P3 | `.gitignore` | Stray `NA/` entry; build artifacts not ignored outside `build/` | fixed (eddce83) |
| ISSUE-15 | P3 | `herdr.sh` | Managed-copy invariant already broken fleet-wide; sync script missing | deferred (fleet tooling) |
| ISSUE-16 | P3 | repo-wide | No simulation/testbench; no cheap static check | fixed (d7e4dec) |

---

## ISSUE-01 — Board-part selection drops carrier PS config (P0)

**Problem.** `scripts/create_project.tcl` selects the *generic production SOM* part
(`*:k26c:*`) for both carriers and only adds `board_connections`. AMD documents that the
K26/K24 board file "does not contain any information specific to a carrier card", so the
carrier-dependent PS MIO (USB on MIO52-77, GEM3, SD, DP, I2C1, ...) that the KV260/KR260
Kria BSP device trees expect is never enabled in the exported XSA. The helper also
returns the raw `get_board_parts` list (multi-match ⇒ `lassign [split ...]` in the caller
silently mis-parses) and sorts versions with `lsort -dictionary` (`1.10` < `1.9`).

**Impact.** The XSA's PS block disagrees with the PS configuration the board actually
boots; `lopper`/HSI and any Vitis consumer see a platform that does not match the BSP.
KR260/KV260 carrier peripherals missing from the hardware handoff.

**Fix.** Per-board Kria SOM board part first (`*:kv260_som:*`, `*:kr260_som:*`) with an
explicit, loud fallback to the generic `k26c` SOM part; single-element selection; version
sort that is numeric-safe.

**Verification.** Static: `tclsh` completeness check; review of the emitted
`INFO:` lines. Runtime: first `make project BOARD=kr260|kv260` run must print the Kria
SOM part, not the fallback.

---

## ISSUE-02 — `kr260.xdc` is a byte copy of `kv260.xdc` (P0)

**Problem.** The two constraint files are identical except for comments. Any later fix
to one silently drifts from the other, and the KR260 values are unverified guesses.

**Fix.** Move the shared PMOD constraints into `constraints/pmod_common.xdc`, added to
`constrs_1` by `create_project.tcl` for both boards; the per-board files keep only
board-specific content and the verification warnings.

**Verification.** `diff` of the board files shows only intentional lines; both XDCs are
still added to the project.

---

## ISSUE-03 — Pin mapping unverified/undocumented (P0)

**Problem.** The KV260 pin *set* (`H12 E10 D10 C11 B10 E12 D11 B11`, LVCMOS33, bank 45)
matches AMD's published KV260 constraints and the Kria-PYNQ base overlay, but the repo
does not record which reference the mapping came from, so the "TBD, unverified" note
cannot be closed or checked by a reviewer. The KR260 mapping remains an assumption.

**Fix.** Record the verified mapping (PMOD index → package pin → SOM240 signal) and its
sources in `constraints/pmod_common.xdc`; state clearly that only the physical header
pin order and the KR260 pins are still open.

**Verification.** Read the comment block next to the pins; it must match the pins.

---

## ISSUE-04 — Block-design command results ignored (P1)

**Problem.** `validate_bd_design`, `generate_target all` and `make_wrapper` are called
without checking their outcome, so a design that fails validation or fails to generate
still reaches `close_project` and looks like success.

**Fix.** Add a shared `vz_*` helper (ISSUE-06) and abort with a non-zero exit when new
Vivado `ERROR` messages appear or a command throws.

**Verification.** Static review only; the guard is exercised on the first real Vivado run.

---

## ISSUE-05 — Unconnected `gpio_io_i`, redundant `xlconcat` (P1)

**Problem.** Channel 1 of the AXI GPIO is output-only, so `gpio_io_i` is dangling (DRC
critical warning). The GPIO interrupt goes through `xlconcat_irq` configured with
`NUM_PORTS 1`, which adds a cell for nothing.

**Fix.** Tie `gpio_io_i` to `xlconstant` and drive `axi_intc_0/intr` directly from the
GPIO interrupt output.

**Verification.** Static review; `validate_bd_design` on the first build must be clean.

---

## ISSUE-06 — Duplicated version gate / no shared Tcl helper (P1)

**Problem.** The `2025.2` version gate and board argument parsing are duplicated in
`create_project.tcl` and `build.tcl`, and `bd/zion_bd.tcl` has no way to fail the build.

**Fix.** New `scripts/vivado_common.tcl` with `vz_require_version`,
`vz_error_count`, `vz_assert_no_new_errors`, `vz_die`; sourced by both entry scripts.

**Verification.** `tclsh` completeness check on all Tcl files; no behaviour change other
than the shared error handling.

---

## ISSUE-07 — `build.tcl` has weak failure detection (P1)

**Problem.** `impl_1` is launched without being reset, the timing probe
(`get_property SLACK [get_timing_paths ...]`) throws on designs with no timing paths, and
`PROGRESS == 100%` is accepted even if `write_bitstream` reported DRC errors.

**Fix.** Reset `impl_1`, guard the timing probe, require the run status to report
`write_bitstream Complete`, and fail when the run emitted errors.

**Verification.** Static review; first real build must stop on a failed bitstream step.

---

## ISSUE-08 — No `.bit.bin` artifact (P1)

**Problem.** Releases are planned as `.bit` + `.xsa` only, but `meta-zion`'s
`zion-fpga-loader` loads `/lib/firmware/zion.bit.bin` through `fpgautil`, and the Kria
dfx-mgr/SDT flow also wants the `.bin`. Nothing in this repo produces it.

**Fix.** Enable `BIN_FILE` on `write_bitstream` and publish
`build/<board>/zion_<board>.bit.bin` next to the `.bit`; update README/docs.

**Verification.** Static review; first real build must produce the three files.

---

## ISSUE-09 — No synchronizer on async PMOD inputs (P1)

**Problem.** `gpio_in[3:0]` are asynchronous package pins feeding the AXI GPIO
change-detect logic directly. `set_false_path -from` hides the CDC from timing analysis,
so metastability can reach the interrupt logic.

**Fix.** New `rtl/zion_gpio_sync.v` (2-FF synchronizer per bit, ASYNC_REG), added to the
project and instantiated in the block design between `gpio_in` and `gpio2_io_i`.

**Verification.** Static review (no simulator is available in this environment; the
module is deliberately trivial). Remove `set_false_path -from gpio_in` only if the
synchronizer flops are properly constrained — the false path stays because the pins
remain asynchronous.

---

## ISSUE-10 — PL address window collides with Kria PL nodes (P2)

**Problem.** `0xA000_0000`/`0xA001_0000` are the most frequently used PL base addresses in
AMD's Kria examples, and `Zion-HAL` hardcodes `a0000000.csi` / `a0010000.audio` node names
(`Zion-HAL/src/platform_zynq.h`) while its ZION contract block is also defined at
`0xA000_0000`. Overlaying this design on a device tree that still declares those nodes
gives address conflicts and wrong HAL probes.

**Fix.** Reserve `0xA000_0000` (ZION ctrl) and `0xA001_0000` (ZION DMA) for the future
HAL contract block and move the reference peripherals to `0xA002_0000` (GPIO) and
`0xA003_0000` (INTC). Update `docs/address-map.md` and the device-tree sketch.

**Follow-up (other repo).** `Zion-HAL` should stop hardcoding the Kria `a0000000.csi` /
`a0010000.audio` nodes once the Zion overlay replaces the Kria PL design.

---

## ISSUE-11 — Makefile robustness and missing lint target (P2)

**Problem.** `check-vivado` takes `head -n 1 | awk '{print $2}'`, so any banner line
before `Vivado v2025.2 (64-bit)` produces a misleading error. `project` always
re-creates with `-force`, so `make bitstream` is never incremental. There is no static
check at all (`make build` is a no-op by design).

**Fix.** Parse the version with `sed`, add `FORCE=1` to opt into project recreation, and
add `make lint` (Tcl completeness + brace balance, `shellcheck herdr.sh`).

**Verification.** `make lint` must pass in this environment; `make help` lists the target.

---

## ISSUE-12 — `docs/address-map.md` gaps (P2)

**Problem.** No AXI INTC register offsets (only the AXI GPIO ones), the DT sketch omits
`xlnx,interrupt-present` / `interrupt-names` / the `xlnx,axi-gpio-2.0` compatible, and the
base addresses change with ISSUE-10.

**Fix.** Refresh the document: register tables, reserved windows, updated overlay sketch.

---

## ISSUE-13 — README out of date (P2)

**Problem.** After the fixes above the feature table, artifact list, and limitations no
longer describe the repository; the HAL contract gap is only mentioned in the docs.

**Fix.** Refresh the feature status table, releases/Yocto sections, and limitations.

---

## ISSUE-14 — `.gitignore` nits (P3)

**Problem.** Stray `NA/` entry; `*.xsa` / `*.bit` / `*.bit.bin` are only ignored via
`build/`.

**Fix.** Remove `NA/`, ignore the build artifacts explicitly.

---

## ISSUE-15 — Managed `herdr.sh` copy invariant (P3)

**Problem.** The header claims a byte-identical copy in every fleet repo, regenerated by
`project-managers/script/sync_herdr.sh`; that script is not present in the workspace and
2 of 13 repos carry a different copy (`Zion-Client`, `Zion-Instrumentation`).

**Fix.** Deferred — the file is a fleet-managed copy; editing it here would break the
byte-identity invariant it documents. This repository carries the majority version
(11 of 13 repos); `Zion-Client` and `Zion-Instrumentation` differ. The actual fix is
to land `project-managers/script/sync_herdr.sh` and re-run it across the fleet, which
is out of scope for this repository.

**Status.** deferred (fleet tooling), no code change here.

---

## ISSUE-16 — No simulation/testbench (P3)

**Problem.** The design has no testbench and no self-checking test, so every change is
verified by reading Tcl.

**Fix.** `make lint` (ISSUE-11) is the cheap static gate for the scripts, and
`tb/zion_gpio_sync_tb.v` + `scripts/sim.tcl` + `make sim` cover the only logic that
exists outside the PS/IP (the input synchronizer, 2-FF latency, value propagation).
A testbench for the rest of the design is deferred: a PS + soft-IP block design has
nothing to simulate without the PS simulation models, and the ZION register block
does not exist yet.

**Caveat.** `make sim` has not been run: no simulator is installed in the
environment where this issue was fixed. Same status as the rest of the repository,
which has not been through Vivado yet.

---

## Follow-ups in other repositories

These are consequences of the fixes above that live outside this repository. They do
not block anything here, but they are what keeps the pieces consistent:

1. **`Zion-HAL`** — `src/platform_zynq.h` hardcodes the Kria base-design PL nodes
   `a0000000.csi` and `a0010000.audio`, and documents the ZION contract window at
   `0xa0000000`. This design now reserves `0xA000_0000`/`0xA001_0000` for that ZION
   block and moved the reference peripherals to `0xA002_0000`/`0xA003_0000`, so
   nothing overlaps, but the HAL probes should be revisited when the ZION block lands.
2. **`meta-zion`** — the `zion-fpga-loader` recipe still has to be written. It no
   longer needs to convert `.bit` to `.bit.bin` (that is a release artifact now); it
   only has to install `zion.bit.bin` plus the overlay built from the `.xsa`.
3. **`meta-zion` / device tree** — confirm whether the Kria base device tree carries
   PL nodes in the `0xA000_0000`/`0xA001_0000` windows; if it does, the base tree
   should drop them for a Zion image, since those windows are reserved for the ZION
   register block.

## Verification performed for this close-out

- `make lint` — Tcl/XDC completeness, line endings and tab check over
  `scripts/*.tcl`, `bd/*.tcl`, `constraints/*.xdc`; `shellcheck -S warning herdr.sh`.
- `make check-vivado` exercised against a stub `vivado` printing a banner line
  before `Vivado v2025.2 (64-bit)`, and against a `v2024.2` stub (must fail).
- `vz_error_count` / `vz_assert_no_new_errors` exercised under `tclsh` with a stubbed
  `get_msg_config`.
- `board_version_key` exercised under `tclsh` (`1.9 < 1.10`).
- Not verified at the time of this close-out: anything that needs Vivado
  (`make project`, `make bitstream`, `make sim`) — no Vivado or HDL simulator was
  installed in this environment. A later end-to-end `make all` run in the 2024.1
  test container produced both carrier bitstreams/XSAs and 23 of the 25 migrated
  HDL projects (see README); the `hdmi`/`hdmi_v` projects were skipped for a
  missing HDMI IP license.

---

## Follow-up fixes (second review pass)

A second review pass over the fixed tree found three items the close-out above
did not cover; each is fixed in its own commit:

1. **`PULLDOWN TRUE` is not a valid XDC property** (`constraints/pmod_common.xdc`) —
   fixed (968f083): the property is `PULLTYPE` (PULLUP/PULLDOWN/KEEP/NONE);
   as written the input pulls were never applied.
2. **KV260 carrier board-part name** (`scripts/create_project.tcl`) — fixed
   (cc4a405): the board store does not publish `kv260_carrier`; the carrier
   appears as `kv260` / `kv260_som`. The look-up now tries candidate names in
   order and derives the connection strings from the installed part.
3. **Incomplete `make clean`** (`Makefile`) — fixed (5f7e1ae): clean now
   removes every scratch category `.gitignore` anticipates outside `build/`
   (`.rpt`, bit/bit.bin/xsa/hwh/dcp, webtalk, `*.cache`/`*.runs`/... dirs).

Still open (needs 2025.2 and/or hardware, cannot be fixed from here): a
Vivado 2025.2 `make project` / `make bitstream` / `make sim` run, the licensed
`uz7ev_evcc/hdmi` and `uz7ev_evcc/hdmi_v` builds, KR260 PMOD pin verification,
physical PMOD header order, KV260 connector list completeness, and the
cross-repo follow-ups listed above. The 2024.1 end-to-end `make all` run
(recorded in README) covers both carrier artifacts and 23 migrated projects.


---

## Third review pass — task.md (current)

A further static review of the full tree (scripts, Zion design, IP catalog, migrated
HDL projects and docs) is tracked item-by-item in [`task.md`](task.md). The
statically actionable findings were fixed in follow-up commits; see `task.md` for the
per-item status and verification notes.

Items that still require hardware, Vivado 2025.2, licensed IP, or another repository:

- Real Vivado 2025.2 `make project` / `make bitstream` / `make sim` / `make ip-package`
  run and hardware smoke tests for KR260/KV260 PMOD GPIO/INTC and the new `zion_ctrl`
  block.
- KR260 PMOD pin mapping/header order verification and electrical bank assumptions.
- `uz7ev_evcc/hdmi` and `uz7ev_evcc/hdmi_v` licensed HDMI RX/TX builds.
- `meta-zion` `zion-fpga-loader` recipe installation of `zion.bit.bin` + `zion.dtbo`,
  and confirmation of the authoritative SDT/lopper overlay.
- RPU-side (`Zion-RPU`) interrupt ownership/firmware hand-off for the PL block.
- `herdr.sh` fleet sync (ISSUE-15, external fleet tooling).
