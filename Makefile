# Makefile — standard fleet entry point.
#
# By default (USE_DOCKER=1), `make build` and the Vivado targets run inside the
# Docker image `gusanagy/xilinx-vivado:2024.1-x11`, pulling it automatically if
# it is not present locally. Pass `USE_DOCKER=0` to run against a local Vivado
# 2025.2 installation on PATH instead.
#
# Usage (no sudo anywhere):
#   make build                        default build: bitstreams for both boards (via Docker)
#   make project   BOARD=kr260        create build/kr260/project/zion_kr260.xpr
#   make bitstream BOARD=kv260        project + synth/impl -> build/kv260/zion_kv260.{bit,bit.bin,xsa}
#   make bitstream                    both boards
#   make sim                          run the synchronizer testbench in XSim
#   make lint                         static checks that work without Vivado

BOARDS                  := kr260 kv260
BOARD                   ?= $(BOARDS)
JOBS                    ?= 4
VIVADO                  ?= vivado
VIVADO_VERSION          := 2025.2
USE_DOCKER              ?= 1
DOCKER                  ?= docker
DOCKER_IMAGE            ?= gusanagy/xilinx-vivado:2024.1-x11
DOCKER_WORKDIR          ?= /workspace
DOCKER_EXTRA_ARGS       ?=
VIVADO_SETTINGS         ?=
VIVADO_VERSION_OVERRIDE ?= $(if $(filter 1,$(USE_DOCKER)),1,0)
FORCE                   ?= 0
LINT_SOURCES            := $(wildcard scripts/*.tcl bd/*.tcl constraints/*.xdc)

HOST_UID := $(shell id -u)
HOST_GID := $(shell id -g)
DOCKER_LOCALE_MOUNT := $(if $(wildcard /usr/lib/locale),-v /usr/lib/locale:/usr/lib/locale:ro,)

# Inside the container, locate and source Vivado's settings64.sh when `vivado`
# is not already on PATH, and fall back to HOME=/tmp if $HOME is not writable.
DOCKER_VIVADO_SH = \
	[ -w "$$HOME" ] || export HOME=/tmp; \
	if [ -n "$(VIVADO_SETTINGS)" ]; then \
		. "$(VIVADO_SETTINGS)"; \
	elif ! command -v $(VIVADO) >/dev/null 2>&1; then \
		for s in \
			/home/*/Vivado/*/settings64.sh \
			/tools/Xilinx/Vivado/*/settings64.sh \
			/opt/Xilinx/Vivado/*/settings64.sh \
			/home/*/Xilinx/Vivado/*/settings64.sh \
			/usr/local/Xilinx/Vivado/*/settings64.sh \
			/Xilinx/Vivado/*/settings64.sh; do \
			if [ -f "$$s" ]; then . "$$s"; break; fi; \
		done; \
	fi; \
	if ! command -v $(VIVADO) >/dev/null 2>&1; then \
		echo "ERROR: $(VIVADO) not found in $(DOCKER_IMAGE) (set VIVADO_SETTINGS=<path>)" >&2; \
		exit 1; \
	fi; \
	exec $(VIVADO) "$$@"

ifeq ($(USE_DOCKER),1)
VIVADO_EXEC = $(DOCKER) run --rm \
	-u $(HOST_UID):$(HOST_GID) \
	-e DISPLAY= \
	-e LD_PRELOAD=/lib/x86_64-linux-gnu/libudev.so.1 \
	-e VIVADO_VERSION_OVERRIDE=$(VIVADO_VERSION_OVERRIDE) \
	$(DOCKER_LOCALE_MOUNT) \
	-v "$(CURDIR):$(DOCKER_WORKDIR)" \
	-w "$(DOCKER_WORKDIR)" \
	$(DOCKER_EXTRA_ARGS) \
	$(DOCKER_IMAGE) \
	bash -c '$(DOCKER_VIVADO_SH)' --
VIVADO_PREREQ := docker-pull
else
VIVADO_EXEC   = env VIVADO_VERSION_OVERRIDE=$(VIVADO_VERSION_OVERRIDE) $(VIVADO)
VIVADO_PREREQ :=
endif

VIVADO_BATCH = $(VIVADO_EXEC) -mode batch -nojournal -nolog -notrace

.PHONY: all build docker-pull project bitstream sim lint check-vivado check-board clean help

.DEFAULT_GOAL := help

all: build

build: bitstream

docker-pull:
	@command -v $(DOCKER) >/dev/null 2>&1 || { \
		echo "ERROR: '$(DOCKER)' not found on PATH"; exit 1; }
	@if ! $(DOCKER) image inspect "$(DOCKER_IMAGE)" >/dev/null 2>&1; then \
		echo "==> Pulling $(DOCKER_IMAGE)"; \
		$(DOCKER) pull "$(DOCKER_IMAGE)"; \
	fi

check-vivado: $(VIVADO_PREREQ)
ifneq ($(USE_DOCKER),1)
	@command -v $(VIVADO) >/dev/null 2>&1 || { \
		echo "ERROR: '$(VIVADO)' not found on PATH (need Vivado $(VIVADO_VERSION))"; exit 1; }
endif
	@have=$$($(VIVADO_EXEC) -version 2>&1 | sed -n 's/^[Vv]ivado \(v[0-9][0-9.]*\).*/\1/p' | head -n 1); \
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

# Self-checking SystemVerilog RTL testbenches (zion_gpio_sync_tb + zion_pl_core_tb in XSim).
sim: check-vivado
	@echo "==> simulation (tb/zion_gpio_sync_tb.sv, tb/zion_pl_core_tb.sv)"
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
	@echo "  make build     [BOARD=kr260|kv260]  Default build: bitstreams via Docker ($(DOCKER_IMAGE))"
	@echo "  make docker-pull                    Pull $(DOCKER_IMAGE) if not present locally"
	@echo "  make project   [BOARD=kr260|kv260]  Create the Vivado project(s) (default: both)"
	@echo "  make bitstream [BOARD=kr260|kv260]  Build .bit + .bit.bin + .xsa into build/<board>/ (default: both)"
	@echo "  make sim                            Run the synchronizer testbench (needs Vivado XSim)"
	@echo "  make lint                           Static checks on the Tcl/XDC and herdr.sh (no Vivado)"
	@echo "  make clean                          Remove build/ and Vivado scratch files"
	@echo "  make help                           Show this help"
	@echo ""
	@echo "Defaults: USE_DOCKER=$(USE_DOCKER), DOCKER_IMAGE=$(DOCKER_IMAGE), JOBS=$(JOBS)."
	@echo "Set USE_DOCKER=0 to use a local Vivado $(VIVADO_VERSION) on PATH. Optional: VIVADO=<path>,"
	@echo "VIVADO_SETTINGS=<path>, DOCKER_EXTRA_ARGS=..., FORCE=1 (recreate existing project)."
