# Makefile — standard fleet entry point.
#
# `make build` is what CI runs. Vivado is not installed in CI, so it only
# prints a message; bitstreams are built locally with the targets below.
#
# Local use (needs Vivado 2025.2 on PATH; no sudo anywhere):
#   make boards / make ip-list        list every board/project and catalog IP
#   make new-project BOARD=u96v2_sbc PROJECT=demo IPS="debounce"  scaffold template project (no Vivado)
#   make add-ip BOARD=u96v2_sbc PROJECT=demo IPS="PWM_w_Int"      edit project ip.list
#   make project   BOARD=kr260        create build/kr260/project/zion_kr260.xpr (Zion reference)
#   make project   BOARD=u96v2_sbc PROJECT=demo  create template-project Vivado project
#   make ship      BOARD=u96v2_sbc PROJECT=demo   stage artifacts + firmware drivers + manifest
#   make bitstream BOARD=kv260        project + synth/impl -> build/kv260/zion_kv260.{bit,bit.bin,xsa}
#   make bitstream                    both boards
#   make sim                          run the Zion RTL testbenches in XSim
#   make release  BOARD=kr260         stage firmware-contract artifacts under build/release/<board>/
#   make overlay                      compile the reference device-tree overlay (needs dtc)
#   make hdl-project HDL_BOARD=<b> HDL_PROJECT=<v>  build one migrated HDL project
#   make hdl-all                      build every migrated HDL board/variant
#   make all-boards                   build Zion carriers + every migrated HDL project
#   make all                          same as all-boards (build every board/project)
#   make boards                       list every buildable board/project
#   make check-boards                 validate all board/project definitions
#   make ip-check                     validate the IP catalog metadata/packaging
#   make ip-package                   package every catalog core in a Vivado run
#   make lint                         static checks that work without Vivado

# The recipes are POSIX sh today, but hdl-all needs pipefail to notice a failed
# Vivado run while still teeing its log to the console.
SHELL           := /bin/bash
.SHELLFLAGS     := -o pipefail -c

ZION_BOARDS     := kr260 kv260
BOARDS          := $(ZION_BOARDS)
BOARD           ?= $(BOARDS)
PROJECT         ?=
IP              ?=
IPS             ?= $(IP)
JOBS            ?= 4

# Docker is the default build: use the 2024.1 test-container wrapper whenever
# Docker or Podman is available, even if a native Vivado is on PATH. Pass
# VIVADO=vivado (or a path) to opt into a native install. If no container
# engine is present, fall back to native Vivado. The container's artifacts are
# for testing only (the version gate still warns), so enable the documented
# override automatically for that path.
ifeq ($(origin VIVADO), undefined)
  ifneq ($(shell command -v docker 2>/dev/null || command -v podman 2>/dev/null),)
    VIVADO := $(CURDIR)/scripts/vivado-docker.sh
    VIVADO_VERSION_OVERRIDE ?= 1
  else ifneq ($(shell command -v vivado 2>/dev/null),)
    VIVADO := vivado
  else
    VIVADO := vivado
  endif
endif

# WebTalk's JVM crashes inside the test container and leaves the run stuck after
# write_bitstream (observed during open_run: hdl-all froze with an empty
# hs_err_pid log). WebTalk is optional, so disable it for every build.
XILINX_LOCAL_USER_DATA ?= no
export XILINX_LOCAL_USER_DATA

VIVADO_VERSION  := 2025.2
VIVADO_BATCH    := $(VIVADO) -mode batch -nojournal -nolog -notrace
PYTHON          ?= python3
TCLSH           ?= $(shell command -v tclsh 2>/dev/null)
FORCE           ?= 0
# Some migrated designs need a commercial AMD IP license (the HDMI RX/TX
# subsystem, for example). A development/CI install may only have a
# Design_Linking license, so hdl-all skips those projects with a warning
# instead of failing the whole fleet build. Set REQUIRE_LICENSES=1 to make a
# missing license a hard error again.
REQUIRE_LICENSES ?= 0
# Pass HDL_CLEAN=yes to hdl-project/hdl-all to open an existing project and
# reset it instead of recreating it.
HDL_CLEAN       ?= no
# Every migrated HDL project under projects/<board>/<variant>/ with a
# create_project.tcl is buildable via scripts/create_hdl_project.tcl.
ALL_HDL_PROJECTS := $(sort $(patsubst projects/%/create_project.tcl,%,$(wildcard projects/*/*/create_project.tcl)))
# Generated template projects carry project.meta and are built by the generic
# create_generic_project.tcl flow, not by the migrated hdl flow.
HDL_PROJECTS    ?= $(shell for d in $(ALL_HDL_PROJECTS); do [ -f "projects/$$d/project.meta" ] || printf '%s\n' "$$d"; done)
LINT_SOURCES    := $(shell find scripts ip projects bdf templates -type f \( -name '*.tcl' -o -name '*.xdc' \) | sort)

export VIVADO_VERSION_OVERRIDE
export JOBS
export HDL_CLEAN

.PHONY: all build project bitstream sim release overlay lint check check-vivado check-board check-boards check-hdl-project boards ip-list new-project create-project add-ip project-add-ip remove-ip ship release-project hdl-project hdl-all all-boards ip-check ip-package clean help

.DEFAULT_GOAL := help

# `make all` builds every board/project; `make build` stays the CI no-op.
all: all-boards

build:
	@echo "Zion-FPGA-Reference-Design: no CI build (Vivado is not available in CI)."
	@echo "Build locally with Vivado $(VIVADO_VERSION): make bitstream BOARD=kr260|kv260"

check-vivado:
	@command -v $(VIVADO) >/dev/null 2>&1 || { \
		echo "ERROR: '$(VIVADO)' not found on PATH (need Vivado $(VIVADO_VERSION))"; exit 1; }
	@have=$$($(VIVADO) -version 2>&1 | sed -n 's/^[[:space:]]*[Vv]ivado[[:space:]][[:space:]]*v\{0,1\}\([0-9][0-9.]*\).*/v\1/p' | head -n 1); \
	if [ -z "$$have" ]; then \
		echo "ERROR: could not parse '$(VIVADO) -version' (need Vivado $(VIVADO_VERSION))"; exit 1; \
	fi; \
	if [ "$(VIVADO_VERSION_OVERRIDE)" = "1" ]; then \
		echo "WARNING: VIVADO_VERSION_OVERRIDE=1 — using $$have instead of v$(VIVADO_VERSION); testing artifacts only."; \
	elif [ "$$have" != "v$(VIVADO_VERSION)" ]; then \
		echo "ERROR: Vivado $(VIVADO_VERSION) required, found $$have"; exit 1; \
	fi

check-board:
	@for b in $(BOARD); do \
		$(PYTHON) scripts/project_tool.py check-board --board "$$b" || exit 1; \
	done

# Validate every board/project definition without needing Vivado.
check-boards:
	@$(PYTHON) scripts/check_boards.py

# List every buildable board/project and every catalog IP.
boards:
	@echo "Zion carrier boards: $(BOARDS)"
	@echo "Migrated HDL projects ($(words $(HDL_PROJECTS))):"
	@for p in $(HDL_PROJECTS); do echo "  $$p"; done
	@echo "All boards (template-project capable):"
	@$(PYTHON) scripts/board_registry.py list
	@echo "Catalog IP ($(shell $(PYTHON) scripts/board_registry.py ips | wc -l) cores; run 'make ip-list' to list)"
	@echo "Template project: templates/project (make new-project BOARD=<board> PROJECT=<name> IPS=\"<ip> ...\")"

# List the reusable IP catalog.
ip-list:
	@$(PYTHON) scripts/board_registry.py ips

# Create a template project directory for any board (no Vivado needed).
new-project create-project:
	@test -n "$(BOARD)" || { echo "ERROR: set BOARD=<board>"; exit 1; }
	@for b in $(BOARD); do \
		pn="$(if $(PROJECT),$(PROJECT),template)"; \
		echo "==> new template project $$b/$$pn"; \
		$(PYTHON) scripts/project_tool.py new-project --board "$$b" --project "$$pn" \
			--ips "$(IPS)" $(if $(filter 1,$(FORCE)),--force,) || exit 1; \
	done

# Add (or remove with REMOVE=1) catalog IP in an existing project's ip.list.
add-ip project-add-ip remove-ip:
	@test -n "$(IPS)" || { echo "ERROR: set IP=<name> or IPS=\"<name> ...\""; exit 1; }
	@flag=""; \
	if [ "$(firstword $(MAKECMDGOALS))" = "remove-ip" ] || [ "$(REMOVE)" = "1" ]; then flag="--remove"; fi; \
	if [ -n "$(PROJECT_DIR)" ]; then \
		$(PYTHON) scripts/project_tool.py add-ip --project-dir "$(PROJECT_DIR)" \
			--ips "$(IPS)" $$flag || exit 1; \
	else \
		test -n "$(PROJECT)" || { echo "ERROR: set BOARD and PROJECT (or PROJECT_DIR=projects/zion)"; exit 1; }; \
		for b in $(BOARD); do \
			$(PYTHON) scripts/project_tool.py add-ip --board "$$b" --project "$(PROJECT)" \
				--ips "$(IPS)" $$flag || exit 1; \
		done; \
	fi

# Creating a project with -force throws away the existing one, and with it any
# synth/impl result, so an existing project is reused unless FORCE=1.
# Create Vivado projects. With no PROJECT (and a Kria carrier BOARD) this is
# the existing Zion reference design. With PROJECT=<name> it creates/uses the
# generic template project under projects/<board>/<project>/. For any other
# board with no PROJECT it creates the default "template" project. If IPS is
# set on a new project, those catalog IP are added to its ip.list.
project: check-board check-vivado
	@for b in $(BOARD); do \
		if { [ "$$b" = "kr260" ] || [ "$$b" = "kv260" ]; } && { [ -z "$(PROJECT)" ] || [ "$(PROJECT)" = "zion" ]; }; then \
			xpr=build/$$b/project/zion_$$b.xpr; \
			if [ -f "$$xpr" ] && [ "$(FORCE)" != "1" ]; then \
				echo "==> project $$b: reusing $$xpr (FORCE=1 to recreate)"; \
				continue; \
			fi; \
			echo "==> project $$b"; \
			$(VIVADO_BATCH) -source scripts/create_project.tcl -tclargs $$b || exit 1; \
		else \
			pn="$(if $(PROJECT),$(PROJECT),template)"; \
			if [ -f "projects/$$b/$$pn/create_project.tcl" ] && [ ! -f "projects/$$b/$$pn/project.meta" ]; then \
				echo "==> migrated hdl project $$b/$$pn"; \
				HDL_CLEAN="$(HDL_CLEAN)" $(VIVADO_BATCH) -source scripts/create_hdl_project.tcl -tclargs $$b "$$pn" $(JOBS) || exit 1; \
				continue; \
			fi; \
			if [ ! -f "projects/$$b/$$pn/project.meta" ]; then \
				echo "==> new template project $$b/$$pn"; \
				$(PYTHON) scripts/project_tool.py new-project --board "$$b" --project "$$pn" \
					--ips "$(IPS)" $(if $(filter 1,$(FORCE)),--force,) || exit 1; \
			elif [ -n "$(IPS)" ]; then \
				$(PYTHON) scripts/project_tool.py add-ip --board "$$b" --project "$$pn" --ips "$(IPS)" || exit 1; \
			fi; \
			echo "==> project $$b/$$pn"; \
			$(VIVADO_BATCH) -source scripts/create_generic_project.tcl -tclargs $$b "$$pn" || exit 1; \
		fi; \
	done

bitstream: project
	@for b in $(BOARD); do \
		if { [ "$$b" = "kr260" ] || [ "$$b" = "kv260" ]; } && { [ -z "$(PROJECT)" ] || [ "$(PROJECT)" = "zion" ]; }; then \
			echo "==> bitstream $$b"; \
			$(VIVADO_BATCH) -source scripts/build.tcl -tclargs $$b $(JOBS) || exit 1; \
		else \
			pn="$(if $(PROJECT),$(PROJECT),template)"; \
			if [ -f "projects/$$b/$$pn/create_project.tcl" ] && [ ! -f "projects/$$b/$$pn/project.meta" ]; then \
				echo "==> bitstream $$b/$$pn: already built by migrated hdl project flow"; \
				continue; \
			fi; \
			echo "==> bitstream $$b/$$pn"; \
			$(VIVADO_BATCH) -source scripts/build_project.tcl -tclargs $$b "$$pn" $(JOBS) || exit 1; \
		fi; \
	done

# Stage a shippable package (artifacts when built, project overlay, firmware C
# drivers for every selected IP, manifest + SHA256SUMS) under build/release/.
ship release-project:
	@for b in $(BOARD); do \
		if [ -n "$(PROJECT)" ]; then pn="$(PROJECT)"; \
		elif [ "$$b" = "kr260" ] || [ "$$b" = "kv260" ]; then pn="zion"; \
		else pn="template"; fi; \
		echo "==> ship $$b/$$pn"; \
		$(PYTHON) scripts/ship_project.py --board "$$b" --project "$$pn" \
			$(if $(filter 1,$(REQUIRE_ARTIFACTS)),--require-artifacts,) || exit 1; \
	done

# Run the self-checking Zion RTL testbenches (needs Vivado's XSim, so it runs locally).
sim: check-vivado
	@echo "==> simulation (projects/zion/tb/)"
	@$(VIVADO_BATCH) -source scripts/sim.tcl || exit 1

# Stage a board's build outputs under the /lib/firmware contract (zion.bit.bin,
# zion.xsa, reference overlay, checksums).
release: bitstream
	@for b in $(BOARD); do \
		echo "==> release $$b"; \
		scripts/stage_release.sh $$b || exit 1; \
	done

overlay:
	@command -v dtc >/dev/null 2>&1 || { \
		echo "ERROR: dtc not found (install device-tree-compiler)"; exit 1; }
	@mkdir -p build/overlay
	dtc -@ -I dts -O dtb -o build/overlay/zion.dtbo projects/zion/overlay/zion-overlay.dts
	@echo "INFO: wrote build/overlay/zion.dtbo"

# Create/build one of the hdl reference projects migrated under projects/<board>/<variant>/.
# Example: make hdl-project HDL_BOARD=u96v2_sbc HDL_PROJECT=base
HDL_BOARD   ?=
HDL_PROJECT ?=
check-hdl-project:
	@test -n "$(HDL_BOARD)" -a -n "$(HDL_PROJECT)" || { \
		echo "ERROR: set HDL_BOARD and HDL_PROJECT (e.g. HDL_BOARD=u96v2_sbc HDL_PROJECT=base)"; exit 1; }
	@test -f "projects/$(HDL_BOARD)/$(HDL_PROJECT)/create_project.tcl" || { \
		echo "ERROR: unknown HDL project '$(HDL_BOARD)/$(HDL_PROJECT)'; run 'make boards' to list them"; exit 1; }

hdl-project: check-hdl-project check-vivado
	@echo "==> hdl project $(HDL_BOARD)/$(HDL_PROJECT) (JOBS=$(JOBS), HDL_CLEAN=$(HDL_CLEAN))"
	@HDL_CLEAN="$(HDL_CLEAN)" $(VIVADO_BATCH) -source scripts/create_hdl_project.tcl -tclargs $(HDL_BOARD) $(HDL_PROJECT) $(JOBS) || exit 1

# Build every migrated HDL project discovered under projects/<board>/<variant>/.
# Each run is logged to build/hdl/<board>_<variant>.log so a failure can be
# classified. Projects that stop on a missing AMD IP license are reported as
# SKIP unless REQUIRE_LICENSES=1.
hdl-all: check-boards check-vivado
	@mkdir -p build/hdl
	@skipped=""; \
	for p in $(HDL_PROJECTS); do \
		board=$${p%/*}; project=$${p#*/}; \
		log=build/hdl/$${board}_$${project}.log; \
		echo "==> hdl project $$board/$$project"; \
		if HDL_CLEAN="$(HDL_CLEAN)" $(VIVADO_BATCH) -source scripts/create_hdl_project.tcl -tclargs $$board $$project $(JOBS) 2>&1 | tee $$log; then \
			continue; \
		fi; \
		if [ "$(REQUIRE_LICENSES)" != "1" ] && grep -q "Detected missing license" $$log; then \
			echo "SKIP: $$board/$$project needs an AMD IP license this installation does not provide"; \
			echo "      (see $$log; REQUIRE_LICENSES=1 turns this into an error)"; \
			skipped="$$skipped $$board/$$project"; \
			continue; \
		fi; \
		echo "FAIL: $$board/$$project (see $$log)"; \
		exit 1; \
	done; \
	if [ -n "$$skipped" ]; then \
		echo "==> skipped licensed projects:$$skipped"; \
	fi

# Build everything: both Zion carriers and every migrated HDL board/variant.
all-boards: bitstream hdl-all

# Validate the IP catalog metadata and packaging scripts.
ip-check:
	@$(PYTHON) scripts/check_ip.py

# Repackage every catalog core that has a packaging Tcl script, in a scratch
# copy under build/ip_package/ so the source catalog stays clean.
ip-package: check-vivado
	@for f in ip/*/*.tcl; do \
		d=$${f%%/*}; d=$${d##*/}; \
		n=$$(basename $$f .tcl); \
		[ "$$n" = "$$d" ] || continue; \
		echo "==> ip package $$d"; \
		$(VIVADO_BATCH) -source scripts/makeip.tcl -tclargs $$d --temp || exit 1; \
	done

# Static checks that do not need Vivado: this is what CI can actually run.
lint:
	@echo "==> board/project definitions"
	@$(PYTHON) scripts/check_boards.py
	@echo "==> IP catalog"
	@$(PYTHON) scripts/check_ip.py
	@echo "==> python syntax"
	@$(PYTHON) -c 'import ast, pathlib, sys; [ast.parse(p.read_text(), filename=str(p)) for p in sorted(pathlib.Path("scripts").glob("*.py"))]'
	@echo "==> tcl/xdc syntax"
	@if [ -n "$(TCLSH)" ]; then \
		$(TCLSH) scripts/lint.tcl $(LINT_SOURCES); \
	else \
		$(PYTHON) scripts/lint.py $(LINT_SOURCES); \
	fi
	@if command -v shellcheck >/dev/null 2>&1; then \
		echo "==> shellcheck herdr.sh"; \
		shellcheck -S warning herdr.sh; \
	else \
		echo "WARNING: shellcheck not installed; skipping herdr.sh (install shellcheck for full lint)"; \
	fi

# Aggregate static check target (kept separate from `make build`, which is CI's no-op).
check: lint

clean:
	rm -rf ./build ./.Xil ./.vscode ./.idea ./scripts/__pycache__
	rm -f ./*.jou ./*.log ./*.str ./*.rpt ./vivado_pid*.zip \
	  ./hs_err_pid*.log \
	  ./*.bit ./*.bit.bin ./*.xsa ./*.hwh ./*.dcp \
	  ./webtalk* ./usage_statistics_webtalk.* ./vivado*.bak
	rm -rf ./*.cache ./*.hw ./*.ip_user_files ./*.runs ./*.sim ./*.gen ./*.srcs

help:
	@echo "Zion-FPGA-Reference-Design — available targets:"
	@echo "  make build                          Print a message (no Vivado in CI; build locally)"
	@echo "  make project   [BOARD=<board>] [PROJECT=<name>] [IPS=\"...\"]  Create Zion (default carriers) or a template project for any board"
	@echo "  make bitstream [BOARD=kr260|kv260]  Build .bit + .bit.bin + .xsa into build/<board>/ (default: both)"
	@echo "  make sim                            Run the Zion RTL testbenches (needs Vivado XSim)"
	@echo "  make release [BOARD=kr260|kv260]    Stage zion.bit.bin/.xsa/overlay + checksums into build/release/<board>/"
	@echo "  make overlay                        Compile the reference overlay with dtc into build/overlay/"
	@echo "  make hdl-project HDL_BOARD=<b> HDL_PROJECT=<v>  Build a migrated hdl reference project"
	@echo "  make hdl-all                        Build every migrated HDL project (all boards/variants)"
	@echo "  make all-boards                     Build both Zion carriers and all migrated HDL projects"
	@echo "  make all                            Same as all-boards (build every board/project)"
	@echo "  make boards                         List every board (Zion + all BDF boards), projects and IP count"
	@echo "  make ip-list                        List every reusable IP in ip/"
	@echo "  make new-project BOARD=<b> PROJECT=<p> [IPS=\"<ip> ...\"]  Create a template project (no Vivado)"
	@echo "  make add-ip BOARD=<b> PROJECT=<p> IPS=\"<ip> ...\"         Add catalog IP to a project's ip.list"
	@echo "  make remove-ip BOARD=<b> PROJECT=<p> IPS=\"<ip> ...\"      Remove IP from a project's ip.list"
	@echo "  make project BOARD=<b> PROJECT=<p>  Create a template-project Vivado project for any board/IP set"
	@echo "  make bitstream BOARD=<b> PROJECT=<p>  Build that template project's bitstream/XSA"
	@echo "  make ship BOARD=<b> PROJECT=<p>     Stage artifacts + firmware drivers + manifest/checksums"
	@echo "  make check-boards                   Validate all board/project definitions (no Vivado)"
	@echo "  make ip-check                       Validate IP catalog metadata/packaging (no Vivado)"
	@echo "  make ip-package                     Repackage every catalog IP in a Vivado scratch copy"
	@echo "  make lint                           Static checks on boards, IP catalog, Python, Tcl/XDC and herdr.sh (no Vivado)"
	@echo "  make check                          Alias for lint (static checks)"
	@echo "  make clean                          Remove build/ and Vivado scratch files"
	@echo "  make help                           Show this help"
	@echo ""
	@echo "Local targets build in Docker by default via the 2024.1 test container (test artifacts only)."
	@echo "Pass VIVADO=vivado to use a native Vivado $(VIVADO_VERSION) install instead."
	@echo "Optional: JOBS=$(JOBS), VIVADO=<path>, FORCE=1 (recreate an existing project instead of reusing it)."
	@echo "          HDL_CLEAN=yes (reset an existing migrated HDL project instead of recreating it)."
	@echo "          REQUIRE_LICENSES=1 (fail instead of skipping projects with a missing AMD IP license)."

# Standard fleet targets: every repository exposes setup/build/test/lint.

.PHONY: setup
setup:
	@echo "Zion-FPGA-Reference-Design: not applicable: this repository has no setup step."

.PHONY: test
test:
	@echo "Zion-FPGA-Reference-Design: not applicable: this repository has no test step."

# Standard fleet target: run the same stages as .basecamp.yml locally.
.PHONY: ci
ci: ## Run the Basecamp pipeline stages locally (setup, build, test, lint)
	@./bootstrap.sh
