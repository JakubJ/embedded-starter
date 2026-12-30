# Shared Pico image (RP2040 and RP2350 Arm). The SDK version is changed here and nowhere else.
FROM ubuntu:24.04
ARG SDK_VERSION=2.3.1

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl git sudo jq python3 picocom \
      build-essential cmake ninja-build ccache pkg-config libusb-1.0-0-dev \
      gcc-arm-none-eabi libnewlib-arm-none-eabi libstdc++-arm-none-eabi-newlib gdb-multiarch \
 && rm -rf /var/lib/apt/lists/*

ENV PICO_SDK_PATH=/opt/pico-sdk
RUN git clone --depth 1 --recurse-submodules --shallow-submodules \
      -b "$SDK_VERSION" https://github.com/raspberrypi/pico-sdk.git "$PICO_SDK_PATH"

# Without an installed picotool the SDK rebuilds it inside every project.
RUN git clone --depth 1 -b "$SDK_VERSION" https://github.com/raspberrypi/picotool.git /tmp/picotool \
 && cmake -S /tmp/picotool -B /tmp/picotool/build -G Ninja -DCMAKE_BUILD_TYPE=Release \
 && cmake --build /tmp/picotool/build && cmake --install /tmp/picotool/build \
 && rm -rf /tmp/picotool

# Rename the stock "ubuntu" user (UID 1000) to "dev".
RUN usermod -l dev -d /home/dev -m ubuntu && groupmod -n dev ubuntu \
 && usermod -aG dialout,plugdev dev \
 && echo 'dev ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/dev && chmod 0440 /etc/sudoers.d/dev \
 && mkdir -p /home/dev/.claude /ccache && chown -R dev:dev /home/dev /ccache

ENV CMAKE_GENERATOR=Ninja CMAKE_C_COMPILER_LAUNCHER=ccache CMAKE_CXX_COMPILER_LAUNCHER=ccache
