# embedded-starter

Shared dev container images for ESP-IDF and Raspberry Pi Pico, and a script that creates projects from them.
CI builds each image natively for `amd64` (Proxmox) and `arm64` (Mac) and publishes both under one tag.

| I want to | Go to |
|---|---|
| build the testbench on a Raspberry Pi | [docs/testbench-raspberry-pi.md](docs/testbench-raspberry-pi.md) |
| set up the images and start a project | [Set up once](#set-up-once), [Per project](#per-project) |
| know the requirements, reasons and open points | [docs/specification.md](docs/specification.md) |

## Set up once

1. Wait until the [images workflow](../../actions/workflows/images.yml) is green.
2. Open each package on GitHub, Package settings, and set its visibility to public. The images hold no secrets.
   To keep them private, run `docker login ghcr.io` on every machine with a classic token limited to `read:packages`.
3. Clone this repository on the machine where you create projects.

In a fork under another account change `REGISTRY` in `config.env`.

## Per project

    ./new-project.sh pico ~/dev/my-project
    code ~/dev/my-project        # then: Dev Containers: Reopen in Container

Push the project to GitHub. On the other machine only clone it and reopen it in the container.
Run `claude` and sign in once per machine. The sign-in stays in the `claude-code-config` volume.

## Proxmox

Use a normal x86-64 Linux VM with Docker. Connect with VS Code Remote - SSH, open the project, Reopen in Container.

## Where the board is

The project does not know. The machine that runs the container does, from two variables.
On a Mac leave them unset. In the VM put them in `/etc/environment`, then reconnect:

    ESP_HOST=192.168.1.50        # machine with the board
    ESP_TCP_PORT=4000
    PROBE_HOST=192.168.1.50      # machine with the Pico Debug Probe

| Board connected to | On that machine | `ESP_HOST` |
|---|---|---|
| Mac, container on the Mac | `esp_rfc2217_server -p 4000 /dev/cu.usbmodemXXXX` | unset |
| Mac, container in the VM | same | IP of the Mac |
| Proxmox, passed to the VM | `qm set <VMID> -usb0 host=303a:1001` on Proxmox, then `esp_rfc2217_server -p 4000 /dev/ttyACM0` in the VM | IP of the VM |
| Spiess testbench on a Raspberry Pi | nothing, ports start at 4001 | IP of the Pi |

This table is for ESP32 only. `esp_rfc2217_server` comes with `pip install esptool`. It has no password, so keep it on a trusted network.
`303a:1001` is the built-in USB of ESP32 chips; for a USB-serial converter take the ID from `lsusb`.

An ESP32 with native USB (S3, C3 and similar) can stay in the ROM bootloader after the network monitor closes.
Reset the board without a monitor attached. If it keeps happening, the board belongs on the bench: specification, section 3.2.

A Pico is not read over RFC2217, its log can stay silent. The target solution is the bench of
[esp-codex-platform](https://github.com/flavio-fernandes/esp-codex-platform), built by [this guide](docs/testbench-raspberry-pi.md).
Until it runs, use a Debug Probe:

    openocd -f interface/cmsis-dap.cfg -f target/rp2350.cfg -c "adapter speed 5000"

Add `-c "bindto 0.0.0.0"` in front when the container runs on another machine.

## Changing something

| Change | Where | Then |
|---|---|---|
| ESP-IDF or Pico SDK version | `SDK_VERSION` in `images/<platform>/.devcontainer/Dockerfile` | push; raise the tag in the projects that should move |
| System tool, Claude Code options, extensions | `images/<platform>/.devcontainer/` | push |
| Newer build of the same tag | nothing, CI rebuilds weekly | `docker pull <image>`, Rebuild Container |
| Image without CI | nothing | `images/build.sh pico` builds the same name locally |
| Skills version | `skills_commit` in `new-project.sh` | applies to new projects |

GitHub turns the weekly run off after 60 days without activity in a public repository. Turn it on again in Actions.

## Tests

`images/<platform>/test.sh` runs inside every image before it is published: it checks the tools and builds a firmware.
