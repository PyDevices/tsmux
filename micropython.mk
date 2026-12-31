# tsmux: portable C, built on every port. tsmux_core.c is the muxer with no
# MicroPython in it (castio links the same file on the P4); mod_tsmux.c is the
# Python binding.
TSMUX_DIR := $(USERMOD_DIR)/src
# The _api headers come from the natmod kit. Set MODULE_API_DIR to its
# natmod/include folder if the kit is not checked out beside this module.
TSMUX_API_DIR := $(MODULE_API_DIR)
ifeq ($(origin MODULE_API_DIR),undefined)
TSMUX_API_DIR := $(patsubst %/module_api.h,%,$(firstword $(wildcard \
    $(USERMOD_DIR)/../micropython-natmod/natmod/include/module_api.h \
    $(USERMOD_DIR)/../.micropython-natmod/natmod/include/module_api.h)))
ifeq ($(TSMUX_API_DIR),)
$(error tsmux: set MODULE_API_DIR to the kit's natmod/include or clone the kit beside tsmux. \
    Run 'git clone https://github.com/PyDevices/micropython-natmod' and \
    check out NATMOD_KIT_REF from natmod/Makefile)
endif
endif
CFLAGS_USERMOD += -I$(TSMUX_API_DIR)

CFLAGS_USERMOD += -I$(TSMUX_DIR)

# Which tsmux this firmware was built from: tsmux.__revision__.
TSMUX_REVISION := $(shell git -C $(USERMOD_DIR) describe --always --dirty --abbrev=7 2>/dev/null || echo unknown)
CFLAGS_USERMOD += -DTSMUX_REVISION='"$(TSMUX_REVISION)"'

SRC_USERMOD_C += $(TSMUX_DIR)/mod_tsmux.c

# No qstrs: it stays out of the QSTR scan.
SRC_USERMOD_LIB_C += $(TSMUX_DIR)/tsmux_core.c
