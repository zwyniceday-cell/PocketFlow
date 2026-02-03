# PocketFlow Zig (minimal)

This directory contains a minimal Zig implementation that mirrors PocketFlow's
flow control, logging, and checkpoint recovery patterns.

## Run the example

```bash
zig run zig/example/main.zig
```

The example uses a simple checkpoint file (`checkpoint.txt`). Delete it to
start fresh, or keep it to resume after a failure.
