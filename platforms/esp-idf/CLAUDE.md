# Environment
- Everything runs in the dev container. Never install ESP-IDF or a toolchain.
- Build with `idf build`, set the chip once with `idf set-target esp32s3`. `idf` is a wrapper that loads the ESP-IDF environment.
- Flash and monitor with `idf flash` and `idf monitor`. The port comes from `ESPPORT` (serial over the network).
- Persistent configuration belongs in `sdkconfig.defaults`, never in `sdkconfig`.

# Process
- The specification is in `docs/`. Do not write code that no requirement covers.
- A missing tool or package is a change to the shared image. Report it, do not install it by hand.
