# The modus desk on a PC or an Intel Mac: a proof of concept (2026-12-17)

`modus-pc-x64.img.gz` is a bootable disk: modus, a Common Lisp, on the bare machine, with the
glass desk over it. There is no other operating system under it. One image for every machine.

**This is a proof of concept.** Use it to look around, not to keep anything.

## Write it

It erases the USB stick or SD card it is written to. 512 MB or more.

```sh
gunzip modus-pc-x64.img.gz
sudo dd if=modus-pc-x64.img of=/dev/YOUR-DISK bs=4M conv=fsync    # bs=4m, no conv, on macOS
```

balenaEtcher writes the `.gz` as it is. The disk's one partition is FAT32 and holds four files:
`EFI/BOOT/BOOTX64.EFI` (a 6 KB loader), `MODUS.EFI` (the kernel), `CORE.BIN` (the desk) and
`MODUS.SUM` (a check word for each megabyte of those two, which the loader checks).

## Boot it

- **PC:** 64-bit, UEFI, about 2 GB of memory or more, Secure Boot off. Choose the disk in the
  firmware's boot menu.
- **Intel Mac:** hold Option at power-on and choose "EFI Boot". The Mac needs a 64-bit processor and
  64-bit EFI, so the first Intel MacBooks (2006 to 2007) do not boot it.

## What has been tried

| machine | result |
|---|---|
| MacBook Air 11" (late 2010), MacBook Pro 15" (about 2009) | an earlier build with the same loader and kernel reached the desk, at about 60 frames a second |
| QEMU with OVMF (UEFI) | this image: the desk, the network, and the checks below |
| anything else | not tried |

Built-in WiFi does not work, and Ethernet only with some Intel chips. There is no sound on most
machines, and nothing is saved.

## What it does not do

- **Nothing controls it from outside.** Built with `kiln t420 --public`: no remote desktop, no
  command channel, no log sent over the network. In QEMU, 16 common TCP ports went unanswered and
  the only packets it sent on its own were DHCP and one of IPv6.
- **It names no server.** The clock is the machine's own.
- **It does not write to your disks.** It writes a log only to a disk that kiln prepared for that,
  and this image is not one. In QEMU, another USB disk was unchanged after a session.
- **Its random numbers are weak**: timing jitter alone, with no seed. The Terminal has an SSH client;
  do not trust it with a key or a password that matters.

## Source

| repository | commit |
|---|---|
| modus | `09f21f287f09dd63dbf7adab73442480ce5d108c` |
| vessel | `99664a2641cbf62a22f8d61aeda50e54fde0566e` |
| kiln | `ac2c358b43e1540a7977b4afd29c8fa71984b264` (its `repos.lock` names the rest) |

```sh
kiln t420 --x64 --peas --public --sd-image=modus-pc-x64.img
```

The desk and its libraries go in as 24 peas (modus `lib/pea.lisp`). The result is the saved memory of
a running system, so two builds are not the same bytes, and unlike `bin/20261216/` this image is
**not attested**.

The uncompressed image's SHA-256 is `cb47ff3597448998f031c2d74b38c08f436959a9507be9ef186e7e17d0f79bcc`.

The fonts are Liberation (`LICENSE-Liberation.txt`).
