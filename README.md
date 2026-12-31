![A test-pattern frame with a timestamp, decoded by ffmpeg from tsmux's HLS segments](assets/frame.png)

# tsmux

tsmux is the part of OmniPython that wraps H.264 in MPEG-TS and cuts it into
HLS segments with a playlist, on MicroPython-compatible boards, so a board can
serve live video to anything that plays HLS: VLC, a browser with hls.js, or
any other HLS player.

OmniPython firmware has tsmux built in. On stock MicroPython 1.29:

```python
import omip
omip.install("tsmux")
```

`omip` installs the native `.mpy` that fits your board. Run
`mip.install("github:PyDevices/omnipython/lib/omip.py")` once to put it on the
board. Plain `mip` can't choose a native file.

See [tsmux in the native module catalogue](https://pydevices.github.io/native-modules/#tsmux)
for the boards and platforms it has been tested on.

This muxes the prerecorded video in [`tests/`](tests), run from a clone of
this repository:

```python
import sys

import tsmux

sys.path.insert(0, "tests")
from tsmux_fixture import access_units, is_key

# Cut 90 frames of 30 fps H.264 into segments of at least one second.
with open("tests/canned_160x96.h264", "rb") as f:
    units = access_units(f.read())
hls = tsmux.Segmenter(segments=3, target=1000)
for n, au in enumerate(units):
    hls.add(au, 90000 + n * 3000, is_key(au))

# Serve these as stream.m3u8 and seg<n>.ts; here they go to files.
with open("stream.m3u8", "w") as f:
    f.write(hls.playlist())
for n in range(hls.first, hls.first + hls.count):
    with open("seg%d.ts" % n, "wb") as f:
        f.write(hls.segment(n))
print(hls.playlist())
```

```text
#EXTM3U
#EXT-X-VERSION:3
#EXT-X-TARGETDURATION:1
#EXT-X-MEDIA-SEQUENCE:0
#EXTINF:1.000,
seg0.ts
#EXTINF:1.000,
seg1.ts
```

`ffplay stream.m3u8` plays it; the picture at the top of this page is its
46th frame.

[API](#api) · [Examples](examples/) · [Roadmap](ROADMAP.md)

On a board, the access units come from an encoder such as h264enc, one a
frame, and an HTTP server hands out the playlist and segments. A whole board
screen served as HLS, with the encoder and the server in a task of their own,
is `HlsDisplay` in the
[castdisplay](https://github.com/PyDevices/apps/tree/main/lib/castdisplay)
package. [`examples/tsmux_simpletest.py`](examples/tsmux_simpletest.py) does
that with the encoder on an ESP32-P4, and
[`examples/tsmux_canned.py`](examples/tsmux_canned.py) is the example above.

## API

### `tsmux.Segmenter(segments=3, target=1000)`

`add(au, pts, key)` takes one access unit (Annex B, as h264enc returns it),
its PTS in 90 kHz ticks, and whether it is a keyframe; it returns True when it
finished a segment. A segment starts at a keyframe, ends at the first keyframe
at least `target` ms later, and begins with the PAT and PMT, so each plays on
its own. The last `segments` finished ones are kept (1 to 16).

`playlist(prefix="seg")` is the HLS media playlist of the segments held, as a
str: `#EXT-X-MEDIA-SEQUENCE` counts up as old segments go, so a player
following it live sees a moving window. `segment(n)` is segment `n`'s bytes,
or None once it has gone (or before it exists). `first` and `count` say which
are held.

For the Roku, 1-second segments and 3 kept give the least delay that still
plays steadily, about 7-10 s (measured from a PC before the P4 could do it).

### `tsmux.Muxer(*, lpcm=False)`

The muxer underneath, one call at a time, each returning TS packets as bytes:
`tables()` (the PAT and PMT, before each keyframe), `video(au, pts, key=False)`,
`lpcm(pcm, pts)` (48 kHz stereo s16, native order; needs `lpcm=True`),
`pcr(pcr)` (a clock reference alone, for a tick with no frame) and `reset()`.

The stream is the one castio sends to Miracast receivers: program 1, the PMT
on PID 0x1000, H.264 on 0x100 (the PCR PID, the PCR 400 ms ahead of the PTS),
an access-unit delimiter before each frame, and LPCM on 0x101 as HDMV stream
type 0x83. LPCM is not an HLS audio format: a Roku plays it silent.

## For C

[`src/tsmux_core.h`](src/tsmux_core.h) is the muxer with no MicroPython in it, writing each
188-byte packet to a callback. castio uses the firmware-resident `tsmux_api_t`
through an optional accessor, so it still builds without tsmux. Other C modules
can look up `tsmux._api` with [`module_api.h`](https://github.com/PyDevices/micropython-natmod/blob/v0.2.0/natmod/include/module_api.h).

## Tests

[`tests/test_tsmux.py`](tests/test_tsmux.py) (unix MicroPython) muxes [`tests/canned_160x96.h264`](tests/canned_160x96.h264)
(90 frames from ffmpeg) into a stream and HLS, and [`tests/check_tsmux_ffmpeg.py`](tests/check_tsmux_ffmpeg.py)
has ffmpeg decode the stream, each segment alone and the playlist.
[`tests/compare_castio.c`](tests/compare_castio.c) builds castio's muxer as it was (extracted verbatim
from git by [`tests/extract_castio_ref.py`](tests/extract_castio_ref.py)) beside tsmux and checks they write
the same bytes: 86,000 packets, every packet-boundary size, with and without
LPCM. CI runs all three ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)).

## A native .mpy for stock MicroPython

[`natmod/`](natmod) builds `tsmux.mpy` from this repository's C, with
`Segmenter` and `Muxer` in it. It uses the
[native module build kit](https://github.com/PyDevices/micropython-natmod),
which the first build clones into `natmod/` at the tag `NATMOD_KIT_REF`
names (set `NATMOD_DIR` to use your own checkout). Point `MPY_DIR` at a
checkout of the MicroPython release the board runs, with `mpy-cross` built,
since a native file's format is tied to it:

```bash
git clone --branch v1.29.0 https://github.com/micropython/micropython
make -C micropython/mpy-cross
make -C natmod MPY_DIR="$PWD/micropython" ARCH=xtensawin
```

Copy `natmod/tsmux.mpy` onto the board as `/lib/tsmux.mpy`.

| `ARCH` | Chips | Size |
|---|---|---|
| `xtensawin` | ESP32, ESP32-S3 | 5.3 KB |
| `rv32imc` | ESP32-C3, ESP32-C6, ESP32-P4 | 5.2 KB |
| `armv6m` | RP2040 | 4.9 KB |
| `armv7emsp` | RP2350, STM32 | 4.3 KB |
| `x64` | the unix port on a PC | 5.7 KB |

The build needs pyelftools and `ar` in the Python that Make runs, and that
architecture's GCC on `PATH`: Espressif's `xtensa-esp-elf` for `xtensawin`,
`riscv64-unknown-elf-gcc` with picolibc for `rv32imc`, and `arm-none-eabi-gcc`
with newlib for `armv6m` and `armv7emsp`.

The native file leaves out `tsmux._api`, so a firmware that uses castio needs
tsmux built in. On MicroPython a package folder, or a `.py`, wins over a
`.mpy` of the same name in the same folder.

## Build it into firmware

tsmux is a MicroPython user C module, and this repository is its folder. It
publishes `tsmux._api` through two headers from the
[native module build kit](https://github.com/PyDevices/micropython-natmod),
`module_api.h` and `module_api_head.h` in its `natmod/include` folder. Clone
the kit beside tsmux, then put tsmux in `USER_C_MODULES`.

```bash
git clone https://github.com/PyDevices/tsmux
kit_ref=$(sed -n 's/^NATMOD_KIT_REF ?= //p' tsmux/natmod/Makefile)
git clone https://github.com/PyDevices/micropython-natmod
git -C micropython-natmod checkout "$kit_ref"
make -C micropython/ports/unix submodules
make -C micropython/ports/unix USER_C_MODULES="$PWD/tsmux"
```

The build also finds a sibling checkout named `.micropython-natmod`. If the
kit is elsewhere, set `MODULE_API_DIR` to its `natmod/include` folder. The
same settings apply to CMake ports such as `rp2` and `esp32`.

OmniPython is made by [PyDevices](https://pydevices.com).
