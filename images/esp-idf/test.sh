#!/bin/bash
# Runs inside the image: are the tools there and does a firmware build?
set -euo pipefail
claude --version; gh --version | head -1; idf --version
work=$(mktemp -d)
cp -r "$IDF_PATH/examples/get-started/hello_world" "$work/"; cd "$work/hello_world"
idf set-target esp32s3 > /dev/null
idf build | tail -3
test -s build/hello_world.bin
echo "esp-idf image OK"
