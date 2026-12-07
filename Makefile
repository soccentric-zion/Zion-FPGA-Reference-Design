# Makefile — standard fleet entry point.
#
# `make build` is what CI runs. Vivado is not installed in CI, so it only
# prints a message; bitstreams are built locally with the targets below.
#
# Local use (needs Vivado 2025.2 on PATH; no sudo anywhere):
#   make project   BOARD=kr260        create build/kr260/project/zion_kr260.xpr
#   make bitstream BOARD=kv260        project + synth/impl -> build/kv260/zion_kv260.{bit,xsa}
#   make bitstream                    both boards

BOARDS          := kr260 kv260
BOARD           ?= $(BOARDS)
JOBS            ?= 4
VIVADO          ?= vivado
VIVADO_VERSION  := 2025.2
VIVADO_BATCH    := $(VIVADO) -mode batch -nojournal -nolog -notrace

.PHONY: all build project bitstream check-vivado check-board clean help

.DEFAULT_GOAL := help

all: build

build:
	@echo "Zion-FPGA-Reference-Design: no CI build (Vivado is not available in CI)."
	@echo "Build locally with Vivado $(VIVADO_VERSION): make bitstream BOARD=kr260|kv260"

check-vivado:
	@command -v $(VIVADO) >/dev/null 2>&1 || { \
		echo "ERROR: '$(VIVADO)' not found on PATH (need Vivado $(VIVADO_VERSION))"; exit 1; }
	@have=$$($(VIVADO) -version | head -n 1 | awk '{print $$2}'); \
	if [ "$$have" != "v$(VIVADO_VERSION)" ]; then \
		echo "ERROR: Vivado $(VIVADO_VERSION) required, found $$have"; exit 1; \
	fi

check-board:
	@for b in $(BOARD); do \
		case "$$b" in kr260|kv260) ;; \
		*) echo "ERROR: unknown BOARD '$$b' (expected: $(BOARDS))"; exit 1 ;; \
		esac; \
	done

project: check-board check-vivado
	@for b in $(BOARD); do \
		echo "==> project $$b"; \
		$(VIVADO_BATCH) -source scripts/create_project.tcl -tclargs $$b || exit 1; \
	done

bitstream: project
	@for b in $(BOARD); do \
		echo "==> bitstream $$b"; \
		$(VIVADO_BATCH) -source scripts/build.tcl -tclargs $$b $(JOBS) || exit 1; \
	done

clean:
	rm -rf ./build ./.Xil
	rm -f ./*.jou ./*.log ./*.str ./vivado_pid*.zip

help:
	@echo "Zion-FPGA-Reference-Design — available targets:"
	@echo "  make build                          Print a message (no Vivado in CI; build locally)"
	@echo "  make project   [BOARD=kr260|kv260]  Create the Vivado project(s) (default: both)"
	@echo "  make bitstream [BOARD=kr260|kv260]  Build .bit + .xsa into build/<board>/ (default: both)"
	@echo "  make clean                          Remove build/ and Vivado scratch files"
	@echo "  make help                           Show this help"
	@echo ""
	@echo "Local targets need Vivado $(VIVADO_VERSION) on PATH. Optional: JOBS=$(JOBS), VIVADO=<path>."
