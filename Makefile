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
#   make lint                         static checks that work without Vivado

BOARDS          := kr260 kv260
BOARD           ?= $(BOARDS)
JOBS            ?= 4
VIVADO          ?= vivado
VIVADO_VERSION  := 2025.2
VIVADO_BATCH    := $(VIVADO) -mode batch -nojournal -nolog -notrace
FORCE           ?= 0
LINT_SOURCES    := $(wildcard scripts/*.tcl bd/*.tcl constraints/*.xdc)

.PHONY: all build project bitstream sim lint check-vivado check-board clean help

.DEFAULT_GOAL := help

all: build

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
	@echo "==> simulation (tb/zion_gpio_sync_tb.v)"
	@$(VIVADO_BATCH) -source scripts/sim.tcl || exit 1

# Static checks that do not need Vivado: this is what CI can actually run.
lint:
	@echo "==> tcl/xdc syntax (scripts/lint.tcl)"
	@tclsh scripts/lint.tcl $(LINT_SOURCES)
	@if command -v shellcheck >/dev/null 2>&1; then \
		echo "==> shellcheck herdr.sh"; \
		shellcheck -S warning herdr.sh; \
	else \
		echo "==> shellcheck not installed, skipping herdr.sh"; \
	fi

clean:
	rm -rf ./build ./.Xil ./.vscode ./.idea
	rm -f ./*.jou ./*.log ./*.str ./*.rpt ./vivado_pid*.zip \
	  ./*.bit ./*.bit.bin ./*.xsa ./*.hwh ./*.dcp \
	  ./webtalk* ./usage_statistics_webtalk.* ./vivado*.bak
	rm -rf ./*.cache ./*.hw ./*.ip_user_files ./*.runs ./*.sim ./*.gen ./*.srcs

help:
	@echo "Zion-FPGA-Reference-Design — available targets:"
	@echo "  make build                          Print a message (no Vivado in CI; build locally)"
	@echo "  make project   [BOARD=kr260|kv260]  Create the Vivado project(s) (default: both)"
	@echo "  make bitstream [BOARD=kr260|kv260]  Build .bit + .bit.bin + .xsa into build/<board>/ (default: both)"
	@echo "  make sim                            Run the synchronizer testbench (needs Vivado XSim)"
	@echo "  make lint                           Static checks on the Tcl/XDC and herdr.sh (no Vivado)"
	@echo "  make clean                          Remove build/ and Vivado scratch files"
	@echo "  make help                           Show this help"
	@echo ""
	@echo "Local targets need Vivado $(VIVADO_VERSION) on PATH. Optional: JOBS=$(JOBS), VIVADO=<path>,"
	@echo "FORCE=1 (recreate an existing project instead of reusing it)."
