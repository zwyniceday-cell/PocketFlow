# PocketFlow Go (minimal)

This directory contains a minimal Go implementation that mirrors PocketFlow's
control flow, logging, and checkpoint recovery patterns.

## Run the example

```bash
go run ./example
```

The example uses a JSON checkpoint file (`checkpoint.json`). Delete it to start
fresh, or keep it to resume after a failure.
