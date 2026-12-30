# Shared ESP-IDF image. The ESP-IDF version is changed here and nowhere else.
ARG SDK_VERSION=6.1.1
FROM espressif/idf:v${SDK_VERSION}

RUN apt-get update && apt-get install -y --no-install-recommends sudo jq picocom \
 && rm -rf /var/lib/apt/lists/*

# The base image runs as root. Rename the stock "ubuntu" user (UID 1000) to "dev".
RUN usermod -l dev -d /home/dev -m ubuntu && groupmod -n dev ubuntu \
 && usermod -aG dialout,plugdev dev \
 && echo 'dev ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/dev && chmod 0440 /etc/sudoers.d/dev \
 && mkdir -p /home/dev/.claude /ccache && chown -R dev:dev /home/dev /ccache

# "idf build" works in every shell, including the agent's non-interactive one.
RUN printf '%s\n' '#!/bin/bash' '. "$IDF_PATH/export.sh" >/dev/null 2>&1' 'exec idf.py "$@"' > /usr/local/bin/idf \
 && chmod +x /usr/local/bin/idf
