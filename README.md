# cmake-toolchains

Clang-based CMake toolchain definitions for easy cross compilation. Every toolchain uses the compiler from [`llvm-runtime`](https://github.com/holepunchto/llvm-runtime), so the same compiler builds for every target from every host.

```
npm i cmake-toolchains
```

## Usage

```js
const toolchains = require('cmake-toolchains')

toolchains['linux-arm64']
// /path/to/node_modules/cmake-toolchains/linux-arm64.cmake
```

Pass the path of a toolchain file to CMake when configuring a build:

```
cmake -S . -B build --toolchain <path>
```

Projects that are added with `ExternalProject_Add()` are configured with the same toolchain and minimum system version, unless they name a toolchain or compiler of their own.

### Minimum system version

The toolchains for Apple platforms and Android build for a minimum version of their system, which a build can raise or lower:

| Platform | Variable                      | Default                               | Example                              |
| :------- | :---------------------------- | :------------------------------------ | :----------------------------------- |
| macOS    | `CMAKE_OSX_DEPLOYMENT_TARGET` | `13.0`                                | `-DCMAKE_OSX_DEPLOYMENT_TARGET=14.4` |
| iOS      | `CMAKE_OSX_DEPLOYMENT_TARGET` | `15.0`                                | `-DCMAKE_OSX_DEPLOYMENT_TARGET=18.0` |
| watchOS  | `CMAKE_OSX_DEPLOYMENT_TARGET` | `10.0`, or `26.0` for `watchos-arm64` | `-DCMAKE_OSX_DEPLOYMENT_TARGET=11.0` |
| Android  | `ANDROID_PLATFORM`            | `android-29`                          | `-DANDROID_PLATFORM=android-31`      |

### Host toolchain

A build that also compiles tools to run on the build host can find the package to get the toolchain file of the host:

```cmake
find_package(cmake-toolchains REQUIRED PATHS node_modules/cmake-toolchains)
```

This writes the path of the host toolchain file to the `CMAKE_HOST_TOOLCHAIN_FILE` cache variable.

## Toolchains

| Platform | Variant          | Toolchains                                                                                                        |
| :------- | :--------------- | :---------------------------------------------------------------------------------------------------------------- |
| Android  |                  | `android-arm`, `android-arm64`, `android-ia32`, `android-x64`                                                     |
| macOS    |                  | `darwin-arm64`, `darwin-x64`                                                                                      |
| iOS      |                  | `ios-arm64`                                                                                                       |
| iOS      | Simulator        | `ios-arm64-simulator`, `ios-x64-simulator`                                                                        |
| watchOS  |                  | `watchos-arm64`, `watchos-arm64-32`                                                                               |
| watchOS  | Simulator        | `watchos-arm64-simulator`, `watchos-x64-simulator`                                                                |
| Linux    | glibc            | `linux-arm`, `linux-arm64`, `linux-ia32`, `linux-mips`, `linux-mipsel`, `linux-riscv64`, `linux-x64`              |
| Linux    | musl             | `linux-arm-musl`, `linux-arm64-musl`, `linux-ia32-musl`, `linux-mips-musl`, `linux-mipsel-musl`, `linux-x64-musl` |
| Linux    | musl, soft float | `linux-mips-muslsf`, `linux-mipsel-muslsf`                                                                        |
| Windows  | MSVC             | `win32-arm64`, `win32-x64`                                                                                        |
| Windows  | MinGW            | `mingw-arm64`, `mingw-x64`                                                                                        |
| WASI     |                  | `wasi-wasm32`                                                                                                     |
| FreeRTOS |                  | `freertos-armv8m`, `freertos-riscv32`                                                                             |

## Requirements

The toolchains resolve their tools from peer dependencies, which must be installed alongside `cmake-toolchains`:

- [`llvm-runtime`](https://github.com/holepunchto/llvm-runtime) for the compiler and linker. Node.js must be available to resolve it.
- [`nasm-runtime`](https://github.com/holepunchto/nasm-runtime) for the assembler on x64 and ia32 targets.
- [`musl-sysroot`](https://github.com/holepunchto/musl-sysroot) for the musl targets.
- [`wasi-sysroot`](https://github.com/holepunchto/wasi-sysroot) for the WASI target.
- [`picolibc-sysroot`](https://github.com/holepunchto/picolibc-sysroot) for the FreeRTOS targets.

The Android toolchains also need an Android NDK, which is found through the `ANDROID_HOME` environment variable. The macOS, iOS, and watchOS toolchains need the Apple SDKs that ship with Xcode.

### Running FreeRTOS tests under QEMU

The FreeRTOS toolchains can run executables under [QEMU](https://www.qemu.org) on top of the FreeRTOS kernel. Pass `-DFREERTOS_QEMU=ON` when configuring, and CTest will run each test on the `virt` machine for `freertos-riscv32` and on the `mps2-an505` machine for `freertos-armv8m`:

```
cmake -S . -B build --toolchain freertos-riscv32.cmake -DFREERTOS_QEMU=ON
```

Executables are linked with the startup code and memory layout of the machine instead of those of a board, and use semihosting for their console, command line and exit status. This requires `qemu-system-arm` or `qemu-system-riscv32` on `PATH`.

The kernel is downloaded when the project is configured. It provides the `freertos_kernel` target before the project adds any targets of its own. The `main()` of each executable runs as a task with a 64 KiB stack. The C library is thread-safe, and each task has its own `_Thread_local` storage.

### Running FreeRTOS tests on a board

The FreeRTOS toolchains can also run executables on a board, through a debug probe and [OpenOCD](https://openocd.org). Pass `-DFREERTOS_BOARD=<board>` in place of `-DFREERTOS_QEMU=ON`, and CTest will write each test to the flash of the board and run it there:

```
cmake -S . -B build --toolchain freertos-armv8m.cmake -DFREERTOS_BOARD=rp2350
```

| Toolchain          | Board     | Example             | Tick timer | Flash  | RAM     | Debug probe       | OpenOCD                                                   |
| :----------------- | :-------- | :------------------ | :--------- | :----- | :------ | :---------------- | :-------------------------------------------------------- |
| `freertos-armv8m`  | `rp2350`  | Raspberry Pi Pico 2 | 150 MHz    | 4 MiB  | 520 KiB | CMSIS-DAP         | [Raspberry Pi's](https://github.com/raspberrypi/openocd)  |
| `freertos-riscv32` | `esp32c5` | ESP32-C5            | 192 MHz    | 16 MiB | 377 KiB | Built-in USB JTAG | [Espressif's](https://github.com/espressif/openocd-esp32) |

As under QEMU, executables use semihosting for their console, command line and exit status, which OpenOCD provides. This requires `openocd` on `PATH`, built with support for the board. To run another OpenOCD than the one on `PATH`, such as Espressif's alongside Raspberry Pi's, pass its path with `-DFREERTOS_OPENOCD=<path>`.

When the probe is attached to another machine, pass its SSH destination with `-DFREERTOS_OPENOCD_HOST=<destination>`. Each test is then copied there with `scp`, and OpenOCD runs there through `ssh`, which must work without a password prompt. `FREERTOS_OPENOCD` is then a path on that machine. When more than one probe is attached, pass the serial number of the one to use with `-DFREERTOS_OPENOCD_SERIAL=<serial>`.

## License

Apache-2.0
