# Local test image derived from the fleet's Vivado 2024.1 image.
#
# The upstream image ships Vivado but no C compiler, no generated UTF-8
# locale, and no tclsh/make. Vivado's launcher forces LC_ALL=en_US.UTF-8, so
# without the locale it aborts at startup; XSim's elaborate step needs gcc.
#
# Built automatically by scripts/vivado-docker.sh on first use.
ARG BASE_IMAGE=gusanagy/xilinx-vivado:2024.1-x11
FROM ${BASE_IMAGE}

USER root

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        gcc \
        libc6-dev \
        locales \
        make \
        tcl \
    && sed -i 's/^# *en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen \
    && locale-gen en_US.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

USER vivadouser
