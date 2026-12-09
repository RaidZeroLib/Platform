# Platform

Toolchain, runtime and tools for building VEX V5 programs with [pixi](https://pixi.sh).

| Package      | Contents                                                              |
| ------------ | --------------------------------------------------------------------- |
| `v5-sysroot` | newlib, libstdc++, libgcc and crt files for the V5 (Cortex-A9, Thumb, hard float) |
| `v5-gcc`     | Arm GNU toolchain (`arm-none-eabi-*`) for the host                    |

## Building

```sh
pixi run build
```

Packages land in `output/`, which works as a local channel:

```toml
channels = ["file:///path/to/Platform/output", "conda-forge"]
```

## Licenses

The files in this repository are MIT licensed. The packages they build carry their upstream licenses:
the GNU toolchain is GPL-3.0 with the GCC runtime library exception for libgcc and libstdc++, and newlib
is under its own collection of BSD-style licenses. Each package includes the upstream license text.
