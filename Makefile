# Makefile — standard fleet entry point.
#
# `make build` is what CI runs. Vivado is not installed in CI, so it only
# prints a message; bitstreams are built locally with the targets below.
#
# Local use (needs Vivado 2025.2 on PATH; no sudo anywhere):
#   make project   BOARD=kr260        create build/kr260/project/zion_kr260.xpr
#   make bitstream BOARD=kv260        project + synth/impl -> build/kv260/zion_kv260.{bit,bit.bin,xsa}
#   make bitstream                    both boards
#   make sim                          run the synchronizer testbench in XSim
#   make hdl-project HDL_BOARD=<b> HDL_PROJECT=<v>  build one migrated HDL project
#   make hdl-all                      build every migrated HDL board/variant
#   make all-boards                   build Zion carriers + every migrated HDL project
#   make all                          same as all-boards (build every board/project)
#   make boards                       list every buildable board/project
#   make check-boards                 validate all board/project definitions
#   make lint                         static checks that work without Vivado

# The recipes are POSIX sh today, but hdl-all needs pipefail to notice a failed
# Vivado run while still teeing its log to the console.
SHELL           := /bin/bash
.SHELLFLAGS     := -o pipefail -c

BOARDS          := kr260 kv260
BOARD           ?= $(BOARDS)
JOBS            ?= 4

# Prefer a native Vivado on PATH. When none is installed but Docker is
# available, fall back to the 2024.1 test-container wrapper. Its artifacts are
# for testing only (the version gate still warns), so enable the documented
# override automatically for that fallback.
ifeq ($(origin VIVADO), undefined)
  ifneq ($(shell command -v vivado 2>/dev/null),)
    VIVADO := vivado
  else ifneq ($(shell command -v docker 2>/dev/null || command -v podman 2>/dev/null),)
    VIVADO := $(CURDIR)/scripts/vivado-docker.sh
    VIVADO_VERSION_OVERRIDE ?= 1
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
# Every migrated HDL project under projects/<board>/<variant>/ with a
# create_project.tcl is buildable via scripts/create_hdl_project.tcl.
HDL_PROJECTS    ?= $(sort $(patsubst projects/%/create_project.tcl,%,$(wildcard projects/*/*/create_project.tcl)))
LINT_SOURCES    := $(shell find scripts ip projects -type f \( -name '*.tcl' -o -name '*.xdc' \) | sort)

export VIVADO_VERSION_OVERRIDE

.PHONY: all build project bitstream sim lint check-vivado check-board check-boards check-hdl-project boards hdl-project hdl-all all-boards clean help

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
		case "$$b" in kr260|kv260) ;; \
		*) echo "ERROR: unknown BOARD '$$b' (expected: $(BOARDS))"; exit 1 ;; \
		esac; \
	done

# Validate every board/project definition without needing Vivado.
check-boards:
	@$(PYTHON) scripts/check_boards.py

# List every buildable board/project.
boards:
	@echo "Zion carrier boards: $(BOARDS)"
	@echo "Migrated HDL projects ($(words $(HDL_PROJECTS))):"
	@for p in $(HDL_PROJECTS); do echo "  $$p"; done

# Creating a project with -force throws away the existing one, and with it any
# synth/impl result, so an existing project is reused unless FORCE=1.
project: check-board check-vivado
	@for b in $(BOARD); do \
		xpr=build/$$b/project/zion_$$b.xpr; \
		if [ -f "$$xpr" ] && [ "$(FORCE)" != "1" ]; then \
			echo "==> project $$b: reusing $$xpr (FORCE=1 to recreate)"; \
			continue; \
		fi; \
		echo "==> project $$b"; \
		$(VIVADO_BATCH) -source scripts/create_project.tcl -tclargs $$b || exit 1; \
	done

bitstream: project
	@for b in $(BOARD); do \
		echo "==> bitstream $$b"; \
		$(VIVADO_BATCH) -source scripts/build.tcl -tclargs $$b $(JOBS) || exit 1; \
	done

# Testbench for the input synchronizer (needs Vivado's XSim, so it runs locally).
sim: check-vivado
	@echo "==> simulation (projects/zion/tb/zion_gpio_sync_tb.v)"
	@$(VIVADO_BATCH) -source scripts/sim.tcl || exit 1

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
	@echo "==> hdl project $(HDL_BOARD)/$(HDL_PROJECT)"
	@$(VIVADO_BATCH) -source scripts/create_hdl_project.tcl -tclargs $(HDL_BOARD) $(HDL_PROJECT) || exit 1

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
		if $(VIVADO_BATCH) -source scripts/create_hdl_project.tcl -tclargs $$board $$project 2>&1 | tee $$log; then \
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

# Static checks that do not need Vivado: this is what CI can actually run.
lint:
	@echo "==> board/project definitions"
	@$(PYTHON) scripts/check_boards.py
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
		echo "==> shellcheck not installed, skipping herdr.sh"; \
	fi

clean:
	rm -rf ./build ./.Xil ./.vscode ./.idea
	rm -f ./*.jou ./*.log ./*.str ./*.rpt ./vivado_pid*.zip \
	  ./hs_err_pid*.log \
	  ./*.bit ./*.bit.bin ./*.xsa ./*.hwh ./*.dcp \
	  ./webtalk* ./usage_statistics_webtalk.* ./vivado*.bak
	rm -rf ./*.cache ./*.hw ./*.ip_user_files ./*.runs ./*.sim ./*.gen ./*.srcs

help:
	@echo "Zion-FPGA-Reference-Design — available targets:"
	@echo "  make build                          Print a message (no Vivado in CI; build locally)"
	@echo "  make project   [BOARD=kr260|kv260]  Create the Vivado project(s) (default: both)"
	@echo "  make bitstream [BOARD=kr260|kv260]  Build .bit + .bit.bin + .xsa into build/<board>/ (default: both)"
	@echo "  make sim                            Run the synchronizer testbench (needs Vivado XSim)"
	@echo "  make hdl-project HDL_BOARD=<b> HDL_PROJECT=<v>  Build a migrated hdl reference project"
	@echo "  make hdl-all                        Build every migrated HDL project (all boards/variants)"
	@echo "  make all-boards                     Build both Zion carriers and all migrated HDL projects"
	@echo "  make all                            Same as all-boards (build every board/project)"
	@echo "  make boards                         List every buildable board/project"
	@echo "  make check-boards                   Validate all board/project definitions (no Vivado)"
	@echo "  make lint                           Static checks on all boards, Tcl/XDC and herdr.sh (no Vivado)"
	@echo "  make clean                          Remove build/ and Vivado scratch files"
	@echo "  make help                           Show this help"
	@echo ""
	@echo "Local targets need Vivado $(VIVADO_VERSION) on PATH. If no native Vivado is present and"
	@echo "Docker is available, the 2024.1 test container is used automatically (test artifacts only)."
	@echo "Optional: JOBS=$(JOBS), VIVADO=<path>, FORCE=1 (recreate an existing project instead of reusing it)."
	@echo "          REQUIRE_LICENSES=1 (fail instead of skipping projects with a missing AMD IP license)."
