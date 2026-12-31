# AGENTS.md

- Tests need a MicroPython with tsmux in it, built from v1.29.0 with `USER_C_MODULES=<this folder>` and `MODULE_API_DIR` ([README](README.md#build-it-into-firmware)). Run `tests/test_tsmux.py --out DIR`, then `python3 tests/check_tsmux_ffmpeg.py DIR` (needs ffmpeg). `tests/check_api.py` checks the `_api` table's header.
- `tests/compare_castio.c` builds with gcc and no MicroPython, with the kit's `natmod/include` on the include path: the command is in `.github/workflows/ci.yml`. `tests/castio_ref.inc` is generated, and `tests/extract_castio_ref.py` only regenerates it from an omnipython-builds checkout, which holds castio's history.
- Run `examples/tsmux_canned.py` from the repository root: it reads `tests/`.
- A folder named `tsmux` in the current directory imports as an empty package, so run tests from somewhere that has none.
- `src/mod_tsmux.c` is both the firmware binding and the native module's: keep what only firmware has (`_api`) under `#if !MICROPY_ENABLE_DYNRUNTIME`, and see the [kit's traps](https://github.com/PyDevices/micropython-natmod) before adding statics. `src/tsmux_core.c` has no MicroPython in it; keep it that way, castio links it.

- On a board, a frozen `tsmux` wins over `/lib` on MicroPython.
- Releases are tagged `vX.Y.Z` and each new one is marked latest.

