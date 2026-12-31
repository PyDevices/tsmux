# SPDX-FileCopyrightText: 2026 Brad Barnett
#
# SPDX-License-Identifier: MIT

"""Check the C function table tsmux publishes as `tsmux._api`.

Other C modules in the same firmware look the table up with the natmod kit's
module_api.h. It starts with that header's magic, the table's version and its
size in bytes. Run it on a MicroPython with tsmux built in: the native .mpy
has no table.
"""

import struct

import tsmux

VERSION = 1  # TSMUX_API_VERSION in src/tsmux_core.h

magic, version, size = struct.unpack_from("<IHH", tsmux._api)
assert magic == 0x4950414D, hex(magic)
assert version == VERSION, version
assert size == len(tsmux._api), (size, len(tsmux._api))
print("tsmux._api: version %d, %d bytes" % (version, size))
