# platform

Toolchain, runtime and tools for building VEX V5 programs with [pixi](https://pixi.sh).

| Package      | Contents                                                              |
| ------------ | --------------------------------------------------------------------- |
| `v5-sysroot` | newlib, libstdc++, libgcc and crt files for the V5 (Cortex-A9, Thumb, hard float) |
| `v5-gcc`     | Arm GNU toolchain (`arm-none-eabi-*`) for the host                    |
| `v5-cmake`   | CMake functions for V5 programs and source libraries, the toolchain file and the library check |
| `rz-pros`    | CMake support for PROS 4 projects                                     |

## Building

```sh
pixi run build
```

Packages land in `output/`, which works as a local channel:

```toml
channels = ["file:///path/to/platform/output", "conda-forge"]
```

## Licenses

The files in this repository are MIT licensed. Each package includes its upstream license text, and the toolchain
packages link to their source.

`rz-pros` does not redistribute PROS: each machine downloads the kernel and LVGL from PROS's releases. It is
not affiliated with or supported by PROS.
