#!/bin/bash
# Runs inside the image: are the tools there and does a firmware build?
set -euo pipefail
claude --version; gh --version | head -1; picotool version
work=$(mktemp -d); cd "$work"
cat > CMakeLists.txt <<'C'
cmake_minimum_required(VERSION 3.13)
include($ENV{PICO_SDK_PATH}/external/pico_sdk_import.cmake)
project(smoke C CXX ASM)
pico_sdk_init()
add_executable(smoke main.c)
target_link_libraries(smoke pico_stdlib)
pico_add_extra_outputs(smoke)
C
printf '#include "pico/stdlib.h"\nint main(void) { stdio_init_all(); while (true) sleep_ms(500); }\n' > main.c
for board in pico_w pico2_w; do
  PICO_BOARD=$board cmake -B "build-$board" > /dev/null
  cmake --build "build-$board" | tail -1
  test -s "build-$board/smoke.uf2"
done
echo "pico image OK"
