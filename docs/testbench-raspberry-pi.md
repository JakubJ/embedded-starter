# Build the testbench on a Raspberry Pi 3

The testbench holds the boards and lets the dev container flash them and read their log over SSH.
It is the `bench` from [esp-codex-platform](https://github.com/flavio-fernandes/esp-codex-platform) by Flavio Fernandes, for the Pico, Pico 2 and ESP32.

## Before you start

**Use the Raspberry Pi 3, not the 2.** There is no record of this bench on a Raspberry Pi 2.

**A Raspberry Pi 3 is outside what the author supports.** He ran his first bench on a Pi 3B and replaced it with a Pi 4 in November 2026, because the USB controller of the Pi 3 can hang, and the Ethernet port hangs with it. Step 3 contains his fix. Even with it he once saw a USB port that only a reboot brought back. For a few boards on a desk that is acceptable; for unattended runs plan a Pi 4. Steps 1, 2 and 4 to 9 stay the same there; ports have other numbers.

These steps are assembled from his documentation (commit `38678d2`) and his Pi 3 notes. They have not been run on a Pi 3 with the current version of the bench. Note what differs, so that this page can be corrected.

You need:

- Raspberry Pi 3B or 3B+, its own power supply, a microSD card
- Ethernet cable
- USB 2.0 hub **with its own power supply**; the boards go into the hub, not into the Pi
- short USB data cables, a Pico or an ESP32 for the first test

The author boots from an SSD. On a Pi 3 the SSD would share the USB controller with the boards, so this guide uses the microSD card.

Commands marked **Pi** run on the Raspberry Pi, **client** on the Mac and then again in the Proxmox VM.

## 1. System

1. In Raspberry Pi Imager choose **Raspberry Pi OS Lite (64-bit)**. Set hostname `bench`, your own user, and SSH with your public key.
2. Reserve an IP address for it in the router. Containers do not resolve `.local` names, so use the address everywhere.
3. **Pi**

       sudo apt update && sudo apt full-upgrade -y && sudo reboot

4. Check that it is Debian 13:

       grep VERSION_CODENAME /etc/os-release      # trixie

## 2. Keep the address

    BENCH_IP=192.168.1.50                         # yours, on the client

## 3. USB fix, Raspberry Pi 3 only

Do not skip this. **Pi**

    sudo cp -n /boot/firmware/cmdline.txt /boot/firmware/cmdline.txt.bak
    grep -q fiq_fsm_enable /boot/firmware/cmdline.txt || \
      sudo sed -i '1 s/$/ dwc_otg.fiq_fsm_enable=0/' /boot/firmware/cmdline.txt
    cat /boot/firmware/cmdline.txt                # must still be a single line
    sudo reboot

After the reboot:

    cat /sys/module/dwc_otg/parameters/fiq_fsm_enable      # N

## 4. Find the ports

A slot is a physical port of the hub, not a board. Plug the hub into the Pi and label its ports.

**Pi**, without a board:

    ls /sys/bus/usb/devices > /tmp/before

Plug one board into the first port of the hub, then:

    ls /sys/bus/usb/devices | diff /tmp/before -

The new entry without a colon is the port, for example `1-1.2.1`. The part before the last dot, `1-1.2`, is the hub. Repeat for every port.

On the author's Pi 3B the Ethernet adapter was `1-1.1`. Never use that one as a slot. A Pi 3B+ numbers its ports differently.

## 5. Get the bench

**Pi**

    sudo apt install -y git
    git clone https://github.com/flavio-fernandes/esp-codex-platform.git
    cd esp-codex-platform
    git checkout 38678d2e09abc5754606262d99ae730455022eb5

## 6. Configure it, then install

Write the configuration first; the installer keeps it. Replace the port numbers with yours from step 4. **Pi**

    sudo mkdir -p /etc/bench
    sudo tee /etc/bench/slots.conf > /dev/null <<'EOF'
    SLOT1 1-1.2.1
    SLOT2 1-1.2.2
    SLOT3 1-1.2.3
    SLOT4 1-1.2.4
    EOF
    sudo tee /etc/bench/bench.env > /dev/null <<'EOF'
    BENCH_HUB_PATHS=1-1.2
    BENCH_POWER_CYCLE=0
    EOF

    sudo bash bench/install.sh
    sudo bash bench/install.sh --check

Expected: `INSTALL OK`, then `NO DRIFT`. Leave `BENCH_POWER_CYCLE=0`: on a Pi 3 switching USB power can cut off the network.

After every change of these two files run `sudo bash bench/install.sh` again.

## 7. Give each client its own key

The key can run only the bench commands, and only from that client's address. Do not use your normal SSH key.

**Client**

    ssh-keygen -t ed25519 -f ~/.ssh/bench_agent -C "bench $(hostname)"
    cat ~/.ssh/bench_agent.pub

**Pi**: add one line per client. Replace the address, the name (`mac`, `vm`) and the public key.

    sudo nano /home/wbagent/.ssh/authorized_keys

    restrict,from="192.168.1.20",command="/usr/local/bin/bench-agent-shell mac" ssh-ed25519 AAAA... mac

A container on the Mac reaches the bench from the address of the Mac, a container in the VM from the address of the VM.

**Pi**: show the fingerprint of the host key:

    ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub

**Client**: add to `~/.ssh/config`:

    Host bench-agent
        HostName 192.168.1.50
        User wbagent
        IdentityFile ~/.ssh/bench_agent
        IdentitiesOnly yes
        RequestTTY no

Connect once and compare the fingerprint before you confirm it:

    ssh bench-agent status

## 8. Check the bench

**Client**

    ssh bench-agent status                # your slots and the plugged-in board
    ssh bench-agent health                # see below
    ssh bench-agent 'status; id'          # must be refused
    ssh bench-agent help

Without a camera `health` reports `camera missing` and ends as DEGRADED. That is expected, and it must be the only problem.

## 9. First flash

**Pico in SLOT1.** The firmware must have USB output on (`pico_enable_stdio_usb`) and print the marker again and again, here `HELLO 1234`.

    ssh bench-agent hold SLOT1 30 first-test
    ssh bench-agent pico-save SLOT1 > before.uf2        # backup, never commit it
    ssh bench-agent flash-pico SLOT1 < build/app.uf2
    ssh bench-agent serial-wait SLOT1 30 'HELLO 1234'
    ssh bench-agent release SLOT1

**ESP32 in SLOT2.** Build one merged image first: `idf merge-bin`.

    ssh bench-agent hold SLOT2 30 first-test
    ssh bench-agent flash-esp SLOT2 flash-id
    ssh bench-agent esp-save SLOT2 > before.bin
    ssh bench-agent flash-esp SLOT2 write-flash 0x0 < build/merged-binary.bin
    ssh bench-agent serial-wait SLOT2 30 'HELLO 5678'
    ssh bench-agent release SLOT2

On an ESP32 with native USB (S3, C3) the last check is refused as `not-monitored`. That is the default, not a fault; see the [specification](specification.md), section 3.2.

Then check that the USB controller is healthy. **Pi**

    journalctl -k -b | grep -c "FSM NP"                       # 0, or a handful
    journalctl -k -b | grep -c "hub_ext_port_status failed"   # must be 0

The bench is ready when step 8 passes from both clients and one board of each kind passes step 9.

## Problems

| Sign | Cause | What to do |
|---|---|---|
| `ping` answers as slowly as you send it, SSH ends with `banner exchange` | the USB controller hangs and Ethernet with it | keep `ping -i 0.02 <bench-ip>` running (needs `sudo` on a Mac), log in, save `journalctl -k -b`, reboot; then check step 3 |
| One slot shows `error -71` in the kernel log, the others work | the port is stuck | replugging did not help the author, a reboot did |
| `Permission denied (publickey)` | wrong address in `from=`, or wrong permissions | compare with `journalctl -u ssh`; run `install.sh --check` |
| Exit 66 | no board in the slot | check the cable and the port number |
| Exit 67 | the Pico did not enter its bootloader | the running firmware has no USB; hold BOOTSEL while plugging it in |
| Exit 69 | another client reserved the slot | `ssh bench-agent status` shows who |
| Exit 70 | the slot holds another kind of board | check the slot |

Save and flash as often as you need, but not in a loop: every restart into the bootloader loads the USB controller of the Pi 3.

All commands: [cheatsheet](https://github.com/flavio-fernandes/esp-codex-platform/blob/38678d2e09abc5754606262d99ae730455022eb5/docs/bench-cheatsheet.md).
Full administrator guide: [build from scratch](https://github.com/flavio-fernandes/esp-codex-platform/blob/38678d2e09abc5754606262d99ae730455022eb5/docs/bench-build-from-scratch.md).

## The other testbench

The testbench by Andreas Spiess runs the automatic Wi-Fi, MQTT and BLE tests of the `/commission` and `/build` skills. It is for ESP32 only.
It needs onboard Wi-Fi and Bluetooth, so a Raspberry Pi 2 cannot run it; a 3B+ is tested by its author.
It also needs its own Raspberry Pi: both benches take over the serial ports.

Do steps 1 to 3, then on the **Pi**:

    git clone https://github.com/SensorsIot/Embedded-AI-Harness.git
    cd Embedded-AI-Harness
    git checkout db6a0933075bb9ff5a99bb8e307a54b6a01af57d
    cd pi && sudo bash install.sh

It takes over Wi-Fi for the tests, so connect it by cable. Its HTTP interface has no password; keep it on a trusted network.
Check it from a client with `curl http://<ip>:8080/api/devices`.
