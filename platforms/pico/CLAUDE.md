# Environment
- Everything runs in the dev container. Never install the Pico SDK or a toolchain.
- Configure with `cmake -B build`, build with `cmake --build build`. The board comes from `PICO_BOARD`.
- The container has no access to USB. Flash over a Debug Probe whose OpenOCD runs on `PROBE_HOST`:
  `gdb-multiarch -batch -ex "target extended-remote $PROBE_HOST:3333" -ex "monitor reset init" -ex load -ex "monitor reset run" build/<app>.elf`

# Process
- The specification is in `docs/`. Do not write code that no requirement covers.
- A missing tool or package is a change to the shared image. Report it, do not install it by hand.
