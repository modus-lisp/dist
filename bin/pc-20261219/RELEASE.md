# The modus desk on a PC or an Intel Mac: a proof of concept (2026-12-19)

`modus-pc-x64.img.gz` is a bootable disk: modus, a Common Lisp, on the bare machine, with the
glass desk over it. There is no other operating system under it. One image for every machine.

**This is a proof of concept.** Use it to look around, not to keep anything.

New since [`bin/pc-20261217/`](../pc-20261217/):

- **Media**: films and music from the disk's `MEDIA` folder.
- **The disk is files you can edit**: `CONFIG.TXT` and `PEAS`.
- **The desk is faster**: about 20% busy at 60 frames a second on a MacBook Air, where the
  earlier build managed 45 frames at full load.
- **Remote access** is there, off unless the person at the machine turns it on (below).

## Write it

It erases the USB stick or SD card it is written to. 512 MB or more.

```sh
gunzip modus-pc-x64.img.gz
sudo dd if=modus-pc-x64.img of=/dev/YOUR-DISK bs=4M conv=fsync    # bs=4m, no conv, on macOS
```

balenaEtcher writes the `.gz` as it is. The disk's one partition is FAT32, so any computer can
read and change it afterwards:

| file | what it is |
|---|---|
| `EFI/BOOT/BOOTX64.EFI` | a small loader, which reads everything below through the firmware |
| `MODUS.EFI`, `CORE.BIN` | the kernel and the desk |
| `MODUS.SUM` | a check word for each megabyte of those two, which the loader checks |
| `CONFIG.TXT` | settings: time zone, which windows open at the start, remote access. Each one is explained in the file |
| `PEAS/` | apps installed at the start (a `.pea` is a packaged Lisp program; `life.pea` is an example) |
| `MEDIA/` | make it yourself: the films and music Media shows. The loader reads up to 256 MB of it. WebM (VP8) films play |

## Boot it

- **PC:** 64-bit, UEFI, about 2 GB of memory or more, Secure Boot off. Choose the disk in the
  firmware's boot menu.
- **Intel Mac:** hold Option at power-on and choose "EFI Boot". The Mac needs a 64-bit processor and
  64-bit EFI, so the first Intel MacBooks (2006 to 2007) do not boot it.

## What has been tried

| machine | result |
|---|---|
| an Intel MacBook | a card built from the same commits, with three test films in `MEDIA/`: looked good |
| ThinkPad T420 | the same desk from the same commits, from its own disk. Films play on the GPU's video overlay |
| QEMU with OVMF (UEFI) | this image: the desk, and the checks below |
| anything else | not tried |

Built-in WiFi does not work, and Ethernet only with some Intel chips. There is no sound on most
machines. Nothing is saved, except settings on a disk kiln prepared for it, which this one is not.

## What it does not do

- **Nothing controls it from outside unless the person at it says so.** Built with
  `kiln t420 --public`: no command channel, and no log sent over the network. Remote access (seeing
  and using the desk from a browser elsewhere) is off. It goes on only from the Settings window's
  Remote tab, or from `remote-access = yes` in `CONFIG.TXT`, and then it also needs:
  - an owner, which this image does not name;
  - relays;
  - enough pointer movement to make its key from.

  In QEMU, 16 common TCP ports went unanswered, and the only packets it sent on its own were DHCP
  and one of IPv6.
- **It names no server.** The clock is the machine's own.
- **It does not write to your disks.** It writes a log only to a disk that kiln prepared for that,
  and this image is not one. In QEMU, another USB disk with a partition table was unchanged after a
  session, and a command planted on it was not run.
- **Its random numbers are weak**: timing jitter and the pointer, with no seed. The Terminal has an
  SSH client; do not trust it with a key or a password that matters.

## Source

| repository | commit |
|---|---|
| modus | `4c6b1f29a20c3384e29a54ebd3ae78a0d65f558e` |
| vessel | `84613a0fefe07e5823123c0e1170715080ad6112` |
| glass | `b5d243368cbfee5cf36d55ff186eca9be9fbe169` |
| warp | `2e0815d880c2b74a33e70d9f24b6f3158a035e2f` |
| kiln | `46cfaa83308df64a37da4859afaafe20c082691d` (its `repos.lock` names the rest) |

```sh
kiln t420 --x64 --peas --public --with=glass-webrtc/nostr-lean --sd-image=modus-pc-x64.img
```

The desk and its libraries go in as 47 peas (modus `lib/pea.lisp`). The result is the saved memory
of a running system, so two builds are not the same bytes. Unlike `bin/20261216/`, this image is
**not attested**.

The uncompressed image's SHA-256 is `e43bd9d18658043c7ffb23bb450afd83203a73ecf3b24a51104a2bca72724fff`.

The fonts are Liberation (`LICENSE-Liberation.txt`).
