# Sendspin on the Logitech Squeezebox Radio / UE Smart Radio

**English** · [Deutsch](README.de.md)

Turns an old Squeezebox Radio into a [Sendspin](https://github.com/Sendspin) player that plays **in
sync** with other Sendspin speakers in [Music Assistant](https://www.music-assistant.io/). The Linux
system on the device stays; only the Logitech user interface is replaced by a small C++ program with
display, buttons, wheels and a menu.

![Now playing](docs/screen-wiedergabe.png) ![Menu](docs/screen-menu-v6.png)

> Hobby project without any warranty, not affiliated with Logitech or the Sendspin project.
> Tested on **two** devices (**Squeezebox firmware 7.7.3 r16676**, Linux 2.6.26). Use at your own risk.
>
**Display switch in Home Assistant:** every radio gets a light "<radio> Display" (on, off, brightness) and a "Screen off" selection (never, 1, 5, 15, 60 minutes, same as in the menu).
`tools/ha_display.py` adds both to the radio's device page, the automation from `tools/ha_radio.py` receives the status
reports. For this the radio listens on port 8929 (only with `-H`/`-w`; commands need the webhook ID). A key on
the radio wakes the display even when HA switched it off.

> Display languages: English, German, French, Spanish, Dutch.

## The three projects

* **squeezebox-sendspin** (this project): the player: music, display, buttons and menu
* [ha-squeezebox-sendspin](https://github.com/olafkenfenheuer/ha-squeezebox-sendspin): the Home Assistant integration: installs player and kernel and controls the radio
* [squeezebox-kernel](https://github.com/olafkenfenheuer/squeezebox-kernel): the new Linux kernel 6.18, optional

## Contents
* [The three projects](#the-three-projects)
* [Features](#features)
* [Requirements](#requirements)
* [Step-by-step installation](#step-by-step-installation)
  * [1. Prepare the radio](#1-prepare-the-radio)
  * [2. Prepare Music Assistant](#2-prepare-music-assistant)
  * [Way A: from Home Assistant](#way-a-from-home-assistant)
  * [Way B: from a Linux machine](#way-b-from-a-linux-machine)
  * [Check that it works](#check-that-it-works)
  * [If something goes wrong](#if-something-goes-wrong)
  * [Updating](#updating)
  * [Build it yourself](#build-it-yourself)
  * [Options](#options-of-getsh-and-installsh)
* [Controls](#controls)
* [Music Assistant](#music-assistant)
* [Home Assistant: presets](#home-assistant-presets)
* [Uninstall and recovery](#uninstall-and-recovery)
* [Troubleshooting](#troubleshooting)
* [Internals](#internals)

## Features
* PCM or FLAC playback at 44.1 and 48 kHz, in sync groups, over LAN or Wi-Fi
* Volume, mute and output delay controllable from Music Assistant
* Display: cover art, title, artist, album, progress, clock, battery level, network icon, mute badge,
  shuffle and repeat icons
* Shuffle and repeat can be toggled on the device (press the large wheel)
* Brightness follows the light sensor, or set to a fixed level
* Headphones: plugging them in switches the speaker off
* Optional: your own logo as boot screen and below the clock (`tools/logo.py LOGO.png`, with an optional line of text above it; copy both files to `/etc`; no logo is included)
* Battery level and charging state are reported to Home Assistant
* Menu: network status, Wi-Fi scan and password entry, brightness, versions, reboot, power off, original interface, factory reset
* With Home Assistant: own presets 1-6 per radio, the Plus button adds the radio to a group
* Starts on power-up; if the program keeps crashing, the original interface comes back

## Requirements
* Logitech **Squeezebox Radio** or **UE Smart Radio** (model X-R0001) running **Squeezebox firmware 7.7.3**
  (other 7.x versions are untested; the UE firmware 8.x does not work)
* Music Assistant with the Sendspin provider enabled
* For way A: Home Assistant with [HACS](https://hacs.xyz/)
* For way B: a Linux machine with `curl`, `ssh`, `md5sum` and `sha256sum`
* Only for building it yourself: also `git`, `python3`, `python3-venv`
  (Debian/Ubuntu: `sudo apt install git python3-venv openssh-client`), about 1 GB of disk space and internet access

## Step-by-step installation
There are two ways. Both install the same player, and both need the radio prepared first.

| Way | For whom |
|---|---|
| **[A: from Home Assistant](#way-a-from-home-assistant)** (recommended) | you run Home Assistant with HACS. Presets, display and updates are then handled there |
| **[B: from a Linux machine](#way-b-from-a-linux-machine)** | without Home Assistant, or for your own builds |

The Logitech interface stays on the radio and can be [restored](#uninstall-and-recovery) at any time.

### 1. Prepare the radio
1. **Power:** keep the radio on its power supply during the whole installation.
2. **Check the firmware:** Squeezebox firmware **7.7.3** is required. A *UE Smart Radio* has to be migrated back to
   the Squeezebox firmware first, see the [Lyrion guide](https://lyrion.org/getting-started/migrate-from-uesr/).
3. **Leave the initial setup:** only choose the language, then **hold the left arrow (Back) for several seconds** until
   the main menu appears. The Home key is disabled during setup. If you follow the setup to the end, it gets stuck at
   mysqueezebox.com, because that service no longer exists. Holding the left arrow helps there as well.
4. **Connect to the network:** choose the network from the main menu, either Wi-Fi or cable. The radio, Music
   Assistant and the machine you install from must be able to reach each other.
5. **Enable SSH:** *Settings → Advanced → Remote Login → Enable SSH*.
6. **Write down the IP address:** it is shown on the same page, as is the password (factory default `1234`).

It is best to have your router always assign the same IP address to the radio. Cable and Wi-Fi share the same
hardware address. If they are in different networks, the radio still has two IP addresses.

### 2. Prepare Music Assistant
1. In Music Assistant, check under *Settings → Providers* that **Sendspin** is enabled.
2. Write down the IP address of the machine running Music Assistant. The radio connects to it on port **8927**; a
   firewall in between has to allow it.

### Way A: from Home Assistant
1. **Get the integration:** in HACS, add the custom repository
   `https://github.com/olafkenfenheuer/ha-squeezebox-sendspin` with type *Integration* and download
   **Squeezebox Sendspin Radio**.
2. **Restart Home Assistant.**
3. **Add the radio:** *Settings → Devices & Services → Add Integration → Squeezebox Sendspin Radio*. Often the
   radio is also discovered and offered there on its own.
4. **Fill in the dialog:**

   | Field | Value |
   |---|---|
   | Radio IP address | from step 1 |
   | Name | the player's name in Music Assistant, for example `Kitchen`; a different one for each radio |
   | Display heading | text in the top left corner of the display |
   | Display language | can be changed on the radio later |
   | Music Assistant host | IP address from step 2 |
   | Music Assistant port | leave unchanged |
   | Home Assistant host | only if Home Assistant runs on a different machine than Music Assistant |
   | Install the new Linux kernel | best left switched on; the original system is kept |
   | SSH password | leave empty if it is still `1234` |

5. **Confirm and wait:** the player is copied, then the radio restarts. Do not switch it off.

Continue with [Check that it works](#check-that-it-works).

### Way B: from a Linux machine
1. **Install the tools** (Debian/Ubuntu): `sudo apt install curl openssh-client`
2. **Download the install script:**

       curl -fsSLO https://github.com/olafkenfenheuer/squeezebox-sendspin/releases/latest/download/get.sh

3. **Run it** with your own addresses and name:

       sh get.sh -m 192.168.1.10 -n Kitchen -l en 192.168.1.50

   The IP of Music Assistant follows `-m`, the IP of the radio comes last. All other
   [options](#options-of-getsh-and-installsh) are listed below.
4. **Log in:** the first time, answer the question about the key with `yes`, then enter the radio's password.
5. **Wait** for `Done.` The script downloads the latest release, verifies the checksum, copies the files and
   restarts the radio. If it stops before that, just run it again.

### Check that it works
1. After one to two minutes the display shows the clock. The Logitech logo appears briefly before that, which is normal.
2. The radio shows up in Music Assistant under its name. Play a song there.
3. Press the **Home key** on the radio: *Info* shows the network and the version.
4. To be safe, change the factory password, which is publicly known: log in over SSH and enter `passwd`.

       ssh -o HostKeyAlgorithms=+ssh-rsa -o KexAlgorithms=+diffie-hellman-group14-sha1,diffie-hellman-group1-sha1 \
           -o Ciphers=+aes128-cbc -o MACs=+hmac-sha1 root@RADIO-IP

### If something goes wrong
| Problem | Solution |
|---|---|
| No connection to the radio | Check the IP address and that SSH is still enabled. After switching between cable and Wi-Fi the IP may be a different one |
| `REMOTE HOST IDENTIFICATION HAS CHANGED` | Happens if the radio was reset or the IP belonged to another device before: run `ssh-keygen -R RADIO-IP`, then try again |
| “Not a Squeezebox Radio” | The IP belongs to another device, or the login failed |
| The clock appears, but no player in Music Assistant | Is the Sendspin provider enabled? Is the Music Assistant IP correct? Is port 8927 open? |
| The Logitech interface comes back | Restart the radio once, otherwise repeat the installation |

See also [Troubleshooting](#troubleshooting).

### Updating
* **Way A:** on the radio's device page in Home Assistant, press *Install* on the *Firmware* entry. New versions of
  the integration arrive through HACS and should be installed first.
* **Way B:** download `get.sh` again and run it with the same options. Without `-n` the player is called `Radio`
  again afterwards.

Volume and language are kept.

### Build it yourself
Only needed if you don't use the prebuilt release.

    git clone https://github.com/olafkenfenheuer/squeezebox-sendspin
    cd squeezebox-sendspin
    ./setup.sh
    ./install.sh -m MUSIC-ASSISTANT-IP RADIO-IP

`setup.sh` fetches pinned versions of sendspin-cpp and stb, installs [Zig](https://ziglang.org/) as a
cross compiler into a local Python environment (`.venv`) and builds `build/sendspin-radio` (static,
ARMv5, about 1.5 MB). Nothing is installed system-wide.

### Options of get.sh and install.sh
| Option | Meaning | Default |
|---|---|---|
| `-m` | IP of Music Assistant (required) | |
| `-n` | player name in Music Assistant | `Radio` |
| `-l` | display language: `de`, `en`, `fr`, `es`, `nl` (also selectable in the menu) | `en` |
| `-t` | heading in the top left corner of the display | `Sendspin` |
| `-H`, `-w` | IP of Home Assistant and webhook ID (only for presets and the Plus button; choose any ID) | |
| `-u` | remove everything again | |

Example for a second device:

    ./install.sh -m 192.168.1.10 -n Kitchen 192.168.1.51

The script asks for the password once, checks that the target really is a Squeezebox Radio, copies
the files with checksum verification and reboots the radio. It mostly
adds new files, and replaces one factory script:

| File on the radio | Purpose |
|---|---|
| `/usr/bin/sendspin-radio` | the program |
| `/etc/init.d/rcS.local` | autostart in place of the original interface |
| `/etc/init.d/sendspin-radio.sh` | launcher (network, mixer, restart after a crash) |
| `/etc/sendspin-url`, `-name`, `-titel` | settings |
| `/etc/sendspin-ha` | Home Assistant (only with `-H`/`-w`) |
| `/etc/sendspin-mixer.sh` | audio mixer settings as used by the original interface |
| `/etc/network/wpa_action` | replaces the factory script; fixes a boot-time Wi-Fi/DHCP race (see Troubleshooting) |
| `/etc/network/interfaces` | enables cable and Wi-Fi together (factory setup only auto-starts whichever one you chose) |

Running it again updates the installation.

## Controls
| Control | Function |
|---|---|
| Volume wheel | louder / quieter, press = mute |
| Play, Pause | start and pause playback |
| Rewind, Forward | previous / next track |
| Power | mute and display off, press again to wake up; hold 3s to reboot (with confirmation) |
| Home | open / close the menu |
| Large wheel | turn: choose a preset, press = start it; press without turning: shuffle / repeat; in the menu: select and confirm |
| Arrow left | back; deletes a character during password entry |
| Preset 1-6 | via Home Assistant |
| Plus | add the radio to / remove it from the selected group (chosen on its device page in Home Assistant) |
| Bell | reported to Home Assistant |

**Menu:** Network (Wi-Fi name, IP addresses, connection) · Choose Wi-Fi · Brightness · Screen off (never, 1, 5, 15, 60 minutes without playback; any key wakes it) · Language ·
Info (player and kernel version, battery) · Restart · Power off (power key turns it on again) · Original interface (until the next reboot) ·
Factory reset (asks first; erases the player, Wi-Fi and all settings, only the original interface remains).

**Icons top right:** network plug = cable, bars = Wi-Fi signal; battery with charge level
(coloured = charging, red = almost empty). Without a battery nothing is shown.

**Now-playing screen:** a red *muted* badge stays while muted. Bottom right are the icons for
shuffle and repeat (with a small 1 for repeat one).

**Shuffle / repeat:** press the large wheel, turn to select, press to toggle (off → all → one). Arrow
left closes it, otherwise it disappears after 8 seconds.

**Cable and Wi-Fi:** when the cable is pulled, the player switches to Wi-Fi after a few seconds. If it
is plugged in again while running, the player stays on Wi-Fi without interruption until the connection
is set up anew (for example at the next power-on).

## Music Assistant
The radio appears under its name as a Sendspin player and can be added to sync groups. The
connection is encrypted but not paired (*unpaired access*). If you hear an offset between rooms,
compensate it with the static delay in the player settings: a higher value makes the player play
earlier.

## Home Assistant: presets
> **Easier alternative:** [ha-squeezebox-sendspin](https://github.com/olafkenfenheuer/ha-squeezebox-sendspin) is a HACS integration that installs the player via SSH and sets up presets, the group button and display control for you, through a config flow instead of the scripts below.

Every radio has its **own** presets 1-6. A preset button reports the radio name and the button to a
webhook (accepted from the local network only), and the automation *Squeezebox Radio Tasten* plays the
selected item on exactly that radio. Presets are assigned with drop-down fields on the radio's device page.

1. On your Linux machine, fetch stations and playlists and copy them to Home Assistant:
   `MA_HOST=... MA_TOKEN=... python3 tools/ma_library.py`, then `lib.json` to `/tmp/lib.json`.
2. On Home Assistant (for example in the SSH add-on, Python package `websockets`), **once per radio**:
   `WEBHOOK_ID=same-id-as-for--w RADIO="Kitchen Radio" python3 tools/ha_radio.py`
   With `COPY_FROM="other radio"` its presets are taken over as initial values.

The device page also has **"Gruppe (Plus-Taste)"** (group for the Plus button): Plus adds the radio to
this sync group or removes it.

All radio stations and your favourite playlists are offered. `RADIO` has to match the name given to
`install.sh -n` exactly; if you rename a radio, adjust `/etc/sendspin-name` and rename the entities in
Home Assistant accordingly.

## Uninstall and recovery
* **Remove cleanly:** `./install.sh -u RADIO-IP`
* **Only disable autostart:** `touch /etc/sendspin-aus` on the radio, then `reboot`
* **Original interface once:** menu → *Original interface*
* **Nothing works any more:** hold **ADD (plus)** while switching on. The factory reset removes all
  changes, including the SSH and Wi-Fi settings. Menu → *Factory reset* does the same.
* **After a factory reset** Logitech's setup gets stuck at mysqueezebox.com, a service that no longer exists. The
  Home key is disabled there: **hold the left arrow (Back) for several seconds** to reach the main menu. Then
  choose *Settings → Advanced → Remote Login → Enable SSH* and install again.

## Troubleshooting
* Log on the radio: `cat /var/log/sendspin.log` (empty after a reboot)
* Timestamped event log that survives reboots: `cat /etc/sendspin-ereignisse.log`
  (starts, crashes, connection losses with Wi-Fi state; entries are in German)
* After 3 minutes without the server the player restarts itself, then again every 5 minutes. If
  Wi-Fi is down (and no cable is plugged in) it reloads the Wi-Fi driver first, because the driver
  occasionally hangs. If that fails twice, the radio reboots (at most once an hour, and only if
  Wi-Fi has worked since power-on).
* **SSH refuses the connection:** the server is old. Connect manually like this:

      ssh -o HostKeyAlgorithms=+ssh-rsa -o KexAlgorithms=+diffie-hellman-group14-sha1 \
          -o Ciphers=+aes128-cbc -o MACs=+hmac-sha1 root@RADIO-IP

* **`REMOTE HOST IDENTIFICATION HAS CHANGED`:** a different device used this IP before:
  `ssh-keygen -R IP`
* **Player does not show up:** check the Music Assistant IP (`/etc/sendspin-url`), port 8927
* **Dropouts:** use a network cable if possible
* **No IP on Wi-Fi after the cable is pulled, or after a reboot with Wi-Fi only:** the factory
  setup only auto-starts the one interface you chose (cable or Wi-Fi), and its `wpa_action` script
  only renews an already-running DHCP client instead of starting one, so the other interface never
  gets an address. `install.sh` ships `/etc/network/interfaces` with both `eth0` and `eth1` set to
  auto-start, and replaces `/etc/network/wpa_action` with a version that starts the DHCP client
  itself once Wi-Fi associates. Radios installed before this change only have one interface
  auto-starting; run `install.sh` again to add the other one (Wi-Fi credentials set up via the menu
  are kept).
* **No sound:** does the display say *muted*? Press the volume wheel.
* **Home Assistant discovers a "squeezebox" / "Lyrion Music Server" integration:** the radio's MAC
  address (Slim Devices OUI) and hostname match Home Assistant's built-in `squeezebox` integration's
  discovery, even though no real Logitech/Lyrion Media Server is running - only the `sendspin-url`
  it was installed with. Safe to ignore; it can reappear whenever the radio gets a new DHCP lease
  (for example after a reboot).

## Internals
Hardware: i.MX25 (ARM926, 400 MHz, no FPU), 64 MB RAM, 128 MB flash, 320×240 display. The program
needs about 10-30 % CPU. Source comments are in German.

| File | Content |
|---|---|
| `app/main.cpp` | Sendspin client, button mapping, now-playing screen |
| `app/alsa_sink.h` | audio output via raw kernel ioctls, reports playback time for synchronisation |
| `app/ui.h` | framebuffer, fonts, cover art, input devices, brightness |
| `app/menu.h` | menu, Wi-Fi, battery and network indicators |
| `app/ha.h` | webhook and time from Home Assistant |
| `tc/atomics_armv5.c` | atomic operations for ARMv5 |

Pitfalls, in case you port something yourself:
* `echo 2 > /proc/cpu/alignment`, otherwise the Noise handshake fails with a MAC error
* The kernel has no `CLOCK_MONOTONIC_RAW` (patch in `patches/`)
* `struct input_event` is 16 bytes here, not 24
* The console screen blanker switches the display off when the program grabs the keys
* The panel is mounted in portrait (240×320) and rotated in software
* The tweeter is wired to the left channel and the woofer to the right. `app/weiche.h` mixes to mono, splits and limits like the original software (`babydsp`)

## License
Apache 2.0. Uses [sendspin-cpp](https://github.com/Sendspin/sendspin-cpp) (Apache 2.0) and
[stb](https://github.com/nothings/stb) (MIT / public domain).
