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
