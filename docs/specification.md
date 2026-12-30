# Specification: development environment for ESP32 and Raspberry Pi Pico

## 1. Purpose

One project definition that opens unchanged on a Mac (`arm64`) and in a Linux VM on Proxmox (`amd64`), with no repeated setup per project.

## 2. Environment

| ID | Requirement | Verified by |
|---|---|---|
| ENV-1 | Each platform has one shared image. The SDK version is set in one place and is the image tag. | `images/version.sh` prints the tag CI publishes |
| ENV-2 | CI builds each image natively for `amd64` and `arm64` and publishes both under one tag. | `docker buildx imagetools inspect` lists both |
| ENV-3 | The shared tag is published only after the images of both architectures have built a firmware. | `images/<platform>/test.sh` in CI |
| ENV-4 | A project holds only its board, its port and its image tag. Everything else comes from the image. | review of the project's `devcontainer.json` |
| ENV-5 | The Claude sign-in and the compiler cache survive a container rebuild. | rebuild, then run `claude` and `ccache -s` |
| ENV-6 | The container is not privileged and mounts neither the host's `/dev` nor the user's own SSH keys. VS Code can still forward a running SSH agent; that is a setting of the machine, not of the project. | review of `devcontainer.json` |

## 3. Access to boards

The container never opens a USB device. A board is reached over the network, by a path that depends on its type.

| Board | Default | Fallback |
|---|---|---|
| ESP32 with a USB-serial converter | RFC2217 | bench |
| ESP32 with native USB (S3, C3 and similar) | RFC2217 | bench, see HW-4 to HW-6 |
| Pico, Pico 2 (RP2040, RP2350) | bench | Debug Probe, or copying the `.uf2` by hand |

"Bench" is [esp-codex-platform](https://github.com/flavio-fernandes/esp-codex-platform) by Flavio Fernandes. The ESP32 testbench by Andreas Spiess is a different system and does not support the Pico.

### 3.1 Raspberry Pi Pico

| ID | Requirement | Verified by |
|---|---|---|
| HW-1 | Flashing and reading the log of a Pico go through the bench (`flash-pico`, `serial-wait`). | bench `history` shows the write, `serial-wait` finds the marker |
| HW-2 | The USB log of a Pico is never read over RFC2217. | review of the project configuration |
| HW-3 | A Pico firmware enables USB output and repeats a marker that is new for every build. | `serial-wait` for that marker after flashing |

Reason for HW-2: the bench's design notes report that the earlier network proxy held the DTR line low. The Pico SDK then discards its USB output, so a working firmware looks dead.

### 3.2 ESP32 with native USB

| ID | Requirement | Verified by |
|---|---|---|
| HW-4 | If the chip stays in the ROM bootloader after a network monitor closes, it is treated as a fault of the connection, not of the firmware. The board moves to the bench. | the same firmware runs after a reset without a monitor attached |
| HW-5 | On the bench such a firmware is flashed as one merged image (`idf.py merge-bin`) at offset `0x0`. | bench `history` |
| HW-6 | A project that uses such a board on the bench has a proof of life that does not need USB: UDP log, HTTP or MQTT. | the proof arrives after flashing |

Reason for HW-4: the same design notes report an ESP32-S3 left in ROM after a network monitor was closed.
Reason for HW-6: the bench does not read the log of native-USB ESP32 boards by default, and `serial-wait` refuses. An administrator may turn it on for a slot (`monitor=on`) after proving that it is safe for that board.

### 3.3 The bench

| ID | Requirement | Verified by |
|---|---|---|
| HW-7 | The bench runs on Debian 13 with the boards on a self-powered USB hub. The first one is a Raspberry Pi 3 booted from a microSD card, built by [the guide](testbench-raspberry-pi.md). The author of the bench supports only a Raspberry Pi 4 booted from an SSD; that is the replacement if the USB controller of the Pi 3 proves unreliable. | installer `--check` reports `NO DRIFT`; `fiq_fsm_enable` is `N` |
| HW-8 | One Raspberry Pi runs one bench. The Spiess testbench needs its own, because both take over the serial ports. | inventory |
| HW-9 | Each client machine has its own restricted key, limited to the bench command and to that machine's address. The user's own key is never used. | `ssh bench-agent 'status; id'` is refused |
| HW-10 | A slot is reserved for the whole job and released at the end, also after a failure. | `status` shows no hold left |
| HW-11 | An unknown board is backed up before the first write. Backups never go to Git. | backup file exists before the first `history` entry |
| HW-12 | "Written" is not "works". A result counts only with a fresh marker or another proof from HW-6. | the evidence is attached to the test result |

RFC2217 has no password. It is used only on a trusted network.

## 4. Process

Idea, `/grill-me`, `/define` (functional specification including architecture), implementation. `/harness`, `/commission` and `/build` with hardware tests apply to ESP32 on the Spiess testbench only.

## 5. Status

| Part | State |
|---|---|
| ENV-1, ENV-3, ENV-4 | implemented; Pico tested on `amd64`, without Node, `gh` and Claude Code |
| ENV-2 | implemented; first CI run pending |
| ENV-5 | cache tested; sign-in pending |
| ENV-6 | implemented |
| RFC2217 for ESP32 | implemented; not tested on hardware |
| HW-1 to HW-12 | specified; the bench is being built, the starter does not automate flashing through it yet |

The `CLAUDE.md` for Pico projects still names the Debug Probe as the way to flash. It changes together with the bench automation.

HW-2, HW-4 and HW-6 rest on the documentation of esp-codex-platform (state of 7 December 2026), not on our own measurement.
