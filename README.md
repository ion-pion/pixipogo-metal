# Pixipogo Metal

**A bare-metal operating system written in Oberon-07 and built entirely on an Android phone.**

Pixipogo is a small operating system with a fairy-court theme. Its programs carry fairy names, serving King Oberon. It started as an Android app (Cubicum N, later renamed Pixipogo). **Pixipogo Metal** is the same system running directly on PC hardware, with no Linux, Windows or Android underneath. It boots from a USB stick.

The whole Metal track was written and built on a Samsung Galaxy A15 phone. That includes the compiler back-end, the start-up code, the drivers and the tool that writes the stick. It was tested first in QEMU on the phone and then on a real 2016 laptop.

## Try it

You don't need the phone or Panou Pixipogo to run it. Any PC with UEFI can boot the ready-made stick image.

1. Download `Pixipogo-Metal-20-img.zip` from this repository and unzip it. You get `Pixipogo-Metal-20.img` (128 MB).
2. Write the `.img` to a USB stick with [balenaEtcher](https://etcher.balena.io/) (Windows, macOS, Linux) or [Rufus](https://rufus.ie/) (Windows; choose DD mode if it asks). Everything on the stick is erased.
3. Plug the stick into the PC, open the UEFI boot menu (often F12, F8, Esc or F9 at power-on) and choose the USB stick. Secure Boot must be off.
4. The Limine menu appears. The first entry starts Pixipogo; the others are hardware tests (keyboard, network, sound, PCI inventory).

To try it without a stick, in QEMU with OVMF:

```
qemu-system-x86_64 -machine q35 -m 2G -bios OVMF.fd -drive format=raw,file=Pixipogo-Metal-20.img
```

The stick uses an MBR partition table with one FAT32 partition, so Pixipogo can also save its files to it (in the `PIXIPOGO/` folder). The clock shows UTC for now.

## What works on real hardware

Test machine: ASUS X540YA-XX146D (2016), booting from a Netac USB stick.

- **Boot:** UEFI through the Limine bootloader. The kernel is an ELF file built from the unchanged Pixipogo 53 modules (31 Oberon modules).
- **Screen:** the Pixipogo home screen, with the rotating Z7 cube, the PIXIPOGO card and the fairy dock, drawn by a software GL renderer.
- **USB:** an xHCI host-controller driver written in Oberon, plus mass-storage sector reads and writes.
- **Files:** FAT32 read and write on the USB stick, in Oberon.
- **Keyboard and touchpad:** through the 8042 controller.
- **Network (cable):** a driver for the Realtek 10ec:8136 Ethernet card, with DHCP, ping, DNS and HTTP.
- **Web:** Nora, Pixipogo's browser fairy, opened ro.wikipedia.org over HTTPS on bare metal (Pixipogo Metal 20, December 8, 2026). Nora's HTTPS is her own: TLS 1.2 written in Oberon.
- **Sound:** an HD Audio test (SunetProba1).
- **Hardware inventory:** a PCI device list (Inventar1).

## Known limits

- The frame rate is about 4 FPS on the laptop, because the GL renderer runs in software.
- The Synth program fills the screen with a continuous buzz on the laptop and can't be used yet.
- There is no Wi-Fi yet. The laptop's Atheros 168c:0036 card has no driver.
- The standalone network tool Retea6 sometimes gets no DHCP answer. The cause is still open.
- The system has been tested on one laptop model only.

## How it is built

1. **OLL / OLLX** is an Oberon-07 compiler that produces LLVM IR. It runs on the phone inside the Byz7 environment. The OLLX versions target x86_64 and add SYSTEM (GET, PUT, ADR, IN, OUT) for hardware access.
2. **metal\*.S and metal0.ld** hold the start-up code and the linker script: memory, heap, clock, and the bridge between Pixipogo's screen and input modules and the hardware.
3. **The Pixipogo modules are compiled unchanged.** The same Oberon sources run as the Android app and as the bare-metal kernel.
4. **Panou Pixipogo**, an Oberon app on the phone, writes the kernel, the Limine files and the boot menu to the USB stick. Each version is packed as a single `.pxp` file.

The development path ran stage by stage, each tested in QEMU on the phone: a text kernel, then the screen, the 3D home screen, mouse, keyboard, files, the whole of Pixipogo 53, booting from the stick, USB/FAT32, the real laptop, the network, and finally HTTPS.

## Contents of this archive

- `Pixipogo-Metal-20-img.zip`: the stick image for anyone (see Try it above)
- `Pixipogo-Metal-20.pxp`: a ready-to-write version (Limine UEFI loader, boot menu and kernels), the file Panou Pixipogo writes to a stick
- `src/`: the bare-metal track
  - `OLLX1`–`OLLX10.Mod`: the compiler versions targeting x86_64, one per stage
  - `metal0.S`–`metal17.S`, `metal0.ld`: start-up code and linker script for each stage
  - `Sys1.zip` + `SysKit1.Mod`: OLLX11 (OLL v9.1 with SYSTEM GET/PUT/ADR/IN/OUT), metal9.S and the Sistem1 test
  - `Usb1`, `Disc1`, `Fat1`, `Fat2`: xHCI USB, mass storage and FAT32 in Oberon
  - `Retea6`, `Retea6b`, `Taste1`, `Sunet`: network, keyboard and sound
- `pixipogo/`
  - `pixipogo-surse.tar`: the Pixipogo modules (CubN, Boot, Desk, Shell, the fairies and the rest)
  - `Nora1`–`Nora49.Mod`: every version of Nora, the browser fairy, with her own HTTP/TLS
- `panou/Stick1.Mod`: the first stick-writer app

Some of the laptop test kernels mentioned above (Retea2, Taste2, Inventar1, SunetProba1, Fat3) and the later Panou app are not in this archive.

## Related work

- Cubicum N, a small operating system in Oberon written and built on a phone (Zenodo, November 2026): the Android version of this system.
- Source of the Android version: https://github.com/ion-pion/cubicum-n

## Authors

Ion Paraschiv (Pion), Jahbalon Research, Iași, Romania · Claude Opus 5.5

*"Construiesc mai întâi, demonstrez după." (Build first, demonstrate after.)*
