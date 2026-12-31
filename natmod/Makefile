# Build tsmux as a native .mpy: make MPY_DIR=<micropython checkout> ARCH=x64
# SPDX-License-Identifier: MIT

# `make clean` needs MPY_DIR too: the build rules come from MicroPython.
ifeq ($(strip $(MPY_DIR)),)
$(error Set MPY_DIR to a MicroPython v1.29.0 checkout: make MPY_DIR=/path/to/micropython ARCH=x64)
endif

ARCH ?= x64
MOD = tsmux
SRC = tsmux_natmod.c tsmux_core.c
vpath tsmux_core.c ../src

# The shared build kit, fetched here at the pinned commit on the first build.
# It also has module_api.h, which publishes tsmux._api. NATMOD_KIT_REF takes a
# tag or a commit. Set NATMOD_DIR to use a checkout of your own.
NATMOD_KIT_REF ?= d931d6cc649eabf1f828e357f450aba696562671
NATMOD_DIR ?= $(CURDIR)/.natmod-$(NATMOD_KIT_REF)/natmod
NATMOD_BINDINGS = ../src/mod_tsmux.c
NATMOD_BINDING_OBJ = tsmux_natmod.o
TSMUX_REVISION := $(shell git -C .. describe --always --dirty --abbrev=7 2>/dev/null || echo unknown)
CFLAGS += -I../src -DTSMUX_REVISION='"$(TSMUX_REVISION)"'
CFLAGS += -Wno-unused-function -Wno-sign-compare

# The fetch rule below must not become the default goal.
.DEFAULT_GOAL := all

$(NATMOD_DIR)/natmod.mk:
	git init --quiet $(dir $(NATMOD_DIR))
	git -C $(dir $(NATMOD_DIR)) fetch --quiet --depth 1 https://github.com/PyDevices/micropython-natmod $(NATMOD_KIT_REF)
	git -C $(dir $(NATMOD_DIR)) checkout --quiet FETCH_HEAD
include $(NATMOD_DIR)/natmod.mk
