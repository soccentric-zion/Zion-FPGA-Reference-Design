# Verification checklist

Static checks (`make lint`, `make check-boards`, `make ip-check`) run without Vivado.
The following steps require Vivado 2025.2, a license installation, or hardware and
must be completed before tagging a release.

## 1. Host/container tooling

- [ ] `make lint` passes on the release commit (includes board, IP catalog, Python
      syntax and Tcl/XDC checks).
- [ ] If using the container fallback, confirm `docker` or `podman` is selected
      (set `VIVADO_CONTAINER_ENGINE=podman` to force Podman) and that any external
      license file referenced by `XILINXD_LICENSE_FILE` / `LM_LICENSE_FILE` mounts.
- [ ] `make check-vivado` reports Vivado `v2025.2` (no override warning).

## 2. Zion projects (KR260 and KV260)

- [ ] `make project BOARD=kr260 FORCE=1` and `make project BOARD=kv260 FORCE=1`
      complete with no new Vivado `ERROR` messages.
- [ ] The log shows the Kria `kr260_som` / `kv260_som` board part, not the generic
      `k26c` fallback. If the fallback is used, record the warning and verify the
      exported XSA has the BSP-required PS peripherals.
- [ ] Open the block design: `pl_ps_irq0[0]` is connected to `axi_intc_0/irq`,
      `zion_ctrl_0` is at `0xA000_0000`, `axi_gpio_0` at `0xA002_0000`, and
      `axi_intc_0` at `0xA003_0000`.
- [ ] `make bitstream BOARD=kr260` and `make bitstream BOARD=kv260` produce
      `build/<board>/zion_<board>.{bit,bit.bin,xsa}`.
- [ ] `make sim` runs both `zion_gpio_sync_tb` and `zion_ctrl_tb` and both report
      `TEST PASSED` (the `zion_gpio_sync_tb` checks the 2-cycle latency and
      `zion_ctrl_tb` checks `MAGIC`, `VERSION`, `CAPS`, byte-strobed scratch and IRQ
      registers).
- [ ] `make release BOARD=kr260` and `make release BOARD=kv260` stage
      `build/release/<board>/` with `zion.bit.bin`, `zion.bit`, `zion.xsa`,
      `zion-overlay.dts`, `manifest.txt` and valid `SHA256SUMS`. `zion.dtbo` is
      present if `dtc` was installed.
- [ ] `make overlay` compiles `projects/zion/overlay/zion-overlay.dts` with `dtc`
      without errors, and the generated overlay matches the XSA/SDT output (or the
      SDT/lopper overlay replaces it in meta-zion).

## 3. Hardware smoke test (Kria KV260 / KR260)

- [ ] Confirm the PMOD header pin order and KR260 package-pin assignment against
      the carrier documentation (`projects/zion/constraints/kr260.xdc` warning).
- [ ] On KV260 with a known-good PMOD loopback, verify `GPIO_DATA` drives
      `gpio_out[3:0]` and synchronized `GPIO2_DATA` reads `gpio_in[3:0]` with the
      documented 2-cycle latency.
- [ ] Confirm the GPIO channel-2 change interrupt reaches the APU GIC as SPI 89 /
      GIC ID 121 and is **not** enabled on the RPU GIC at the same time.
- [ ] On the APU, probe `/dev/uio*` or a platform driver and read `MAGIC`
      (`0x5A494F4E`), `VERSION` (`0x0001_0000`), `CAPS` (`0x1`) at `0xA000_0000` and
      exercise `SCRATCH` byte strobes.
- [ ] Load `zion.bit.bin` + `zion.dtbo` with the meta-zion `zion-fpga-loader` entry
      and confirm the UIO/GPIO/INTC devices enumerate. Record the result in
      `issues.md` if anything differs.

## 4. Migrated HDL projects

- [ ] `make hdl-project HDL_BOARD=u96v2_sbc HDL_PROJECT=base` succeeds; verify the
      PWM IP from `ip.list` and the board interfaces resolve.
- [ ] `make hdl-all` completes all 25 projects; `uz7ev_evcc/hdmi` and
      `uz7ev_evcc/hdmi_v` report `SKIP` only when the installation truly lacks the
      HDMI license (`make REQUIRE_LICENSES=1 hdl-all` makes that a hard error).
- [ ] `make HDL_CLEAN=yes hdl-project HDL_BOARD=u96v2_sbc HDL_PROJECT=base` resets
      the existing project without a missing-`.bd` error.
- [ ] `make ip-package` packages the implemented catalog cores and scaffold
      placeholders in `build/ip_package/` without dirtying `ip/`; any core that
      fails is either fixed or explicitly marked unavailable in `ip/README.md`.

## 5. Sign-off

- [ ] Update `task.md` item statuses, `README.md` status notes and `issues.md` with
      the 2025.2 build/hardware result, then commit and push the release commit.
