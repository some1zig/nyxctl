# vxprop

A fast, lightweight, libc-free `getprop` alternative for Android written in Zig.

`vxprop` reads Android system properties directly from `/dev/__properties__/` using raw Linux syscalls (`open`, `lseek`, `mmap`, `munmap`, `write`, `close`, `exit_group`) and a custom `_start` entry point, without linking `libc`.

## Features

- **No libc**: Zero dynamic dependencies, custom `_start` entry point (`vxrt.zig`).
- **Tiny binary**: ~8 KB stripped static binary (`-O small -fsingle-threaded -fno-unwind-tables -fstrip`).
- **Fast**: Direct `mmap` + trie lookup on `/dev/__properties__/property_info` and Bionic `prop_area` files.
- **Compatible**: Supports reading a single property (with optional default value) or listing all properties.

## Usage

```sh
# List all properties
./vxprop

# Get a single property
./vxprop ro.build.version.release

# Get a property with a fallback default value
./vxprop ro.nonexistent.prop "default_val"
```

## Architecture

- `main.zig` — Custom `_start` entry point, argument parsing, and output formatting.
- `vxrt.zig` — Minimal Linux syscall wrapper (`openRead`, `fileSize`, `mapShared`, `unmap`, `OutBuf` buffered stdout).
- `astprop/main.zig` — High-level `readProp` and `listAll` APIs.
- `astprop/astremap.zig` — Parses `/dev/__properties__/property_info` trie to map property names to SELinux context files.
- `astprop/propArea.zig` — Parses Bionic `prop_area` binary trees and `prop_info` records (skips 6 long props >92 chars to stay 8 KB).

## Building

```sh
zig build
```

This outputs the stripped binary to `zig-out/bin/vxprop`.

Or build manually with:

```sh
zig build-obj main.zig -O small -fsingle-threaded -fno-unwind-tables -fstrip -femit-bin=vxprop.o && \
zig ld.lld -s --gc-sections -e _start vxprop.o -o vxprop && \
rm -f vxprop.o
```

## Benchmarks

Reference device: **OnePlus Pad 4, Snapdragon 8 Elite Gen 5, ColorOS 17**

### Binary Size (`ls -ll`)

| Binary | Size | Notes |
| --- | --- | --- |
| `./vxprop` | 8,056 bytes | Static, no `libc` |
| `/system/bin/toolbox` (`/system/bin/getprop -> toolbox`) | 170,080 bytes | Dynamically linked |

### Speed & Memory (`hyperfine --warmup 5`)

**List all properties (no args):**

| Command | Mean ± σ | Min … Max | Memory | Relative |
| --- | --- | --- | --- | --- |
| `./vxprop` | `4.5 ± 1.8 ms` | `2.4 … 10.9 ms` | `1.8 ± 0.0 MiB` | **1.0x** |
| `/system/bin/getprop` | `9.2 ± 1.5 ms` | `6.3 … 14.9 ms` | `4.9 ± 0.1 MiB` | 2.1x slower (2.8x memory) |

**Single property (`ro.soc.model`):**

| Command | Mean ± σ | Min … Max | Memory | Relative |
| --- | --- | --- | --- | --- |
| `./vxprop ro.soc.model` | `1.3 ± 0.4 ms` | `0.3 … 6.2 ms` | `2.5 ± 0.3 MiB` | **1.0x** |
| `/system/bin/getprop ro.soc.model` | `4.9 ± 1.8 ms` | `2.9 … 11.6 ms` | `3.9 ± 0.1 MiB` | 3.7x slower (1.6x memory) |
