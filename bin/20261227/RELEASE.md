# modus 20261227: a later release, built by the same builder

> **Note, 2026-12-28.  These reports should not be relied on against someone who controls the machine that made
> them.**  Its processor firmware predates AMD's fixes for known attacks on SEV-SNP (it runs microcode `0x0A0011D5`;
> AMD's fix for [loading malicious microcode](https://www.amd.com/en/resources/product-security/bulletin/amd-sb-3019.html)
> starts at `0x0A0011DB`), and a review found weaknesses in the builder.  We know of no forged report.  The
> programs are byte for byte SBCL's builds of the published source, which you can check without trusting the
> reports.  [`20261228`](../20261228/) has a new builder; the firmware can't be updated for now, as the board has no newer
> BIOS, so the same caveat holds there.  How the earlier releases came to be withdrawn is in [This Week in Modus No. 42](https://modus-lisp.github.io/issues/2026-12-26/).

Source: `modus-lisp/modus` commit `9027c593d1fc3d39415b2610d501eae8143b41c3`.  Build ID `151157849` (`$((16#9027c59))`).

Nine files.  Each was built inside an AMD SEV-SNP confidential VM by a bare-metal modus with no operating
system under it, and comes with a report signed by the CPU.  Each is also byte for byte what plain SBCL
builds from the same source.

| file | what it is |
|---|---|
| `modus-20261227.zip` | **start here**: the three programs for Linux, Windows and macOS, launchers for a REPL and a desktop, and the source of every modus-lisp repository but the website |
| `modus-linux-x64`, `modus-linux-arm64` | modus for Linux |
| `modus-windows-x64.exe` | modus for Windows |
| `modus-macos-arm64` | modus for macOS, Apple silicon |
| `modus.mvmw` | the web image |
| `modus-builder-linux-x64`, `modus-builder-windows-x64.exe` | modus with the tools that build modus |
| `modus-kiln-windows-x64.exe` | the Windows builder with kiln in it |

## New since 20261224

- **The zip is back, and attested.**  It was the one file made outside the confidential VM, and `20261224` left
  it out.  Now a guest builds the three programs itself, from source, and zips them with the sources.
- **Compiling on any thread.**  `compile`, `lambda`, `flet` and `macrolet` work on threads other than the main one.
  (`defun`, `defvar` and `defmacro` on another thread are still refused.)  A thread the heap has
  no room for is an error that says so.
- **A closure that changes a variable through a local macro** crashed, or kept the old value.  Fixed.
- **A function redefined later** is seen by code that had already taken `#'name`.
- **Values are not lost**: `unwind-protect` keeps more than five through its cleanup, and up to 20 survive a
  garbage collection wherever it falls.
- **On arm64, running out of memory** stops with a message.  It could write past the end of the heap.
- **Faster second start with ASDF** and the `sb-` packages: 0.5 s where it was 1.8 (Linux x64), from a cache made at
  first use.  `typep` and `subtypep` no longer slow down with the number of structures defined.
- `typep` answers compound types as SBCL does, and -2^62 is a fixnum however it is made.

The source also has machine-checked proofs, in Lean, that the x86-64 and arm64 translators' code does what modus's
bytecode means (`proof/`).  They were made at commits a few days older than this release, so they are not
a proof of these files.

## The builder is the same one

This release was built by the builder of [`20261224`](../20261224/), unchanged: the same image, ROM and launch
measurement.

```
MEASUREMENT  30b7f65c2f9ae3bed1cfe71c71c9a6f7bfdbb23b13a6527e1a7a691f9c6f510df98e5d05e04e93582056038dc02540bf
H            4a89eb3e2eb4a61d2909fd87fb4065dc5c8ba4e755acc44b1838b9b072063482
```

What that shows: the builder is not tied to the source it came from.  Modus, compiler included, has changed since (157 commits,
the proofs not counted), and the old builder still makes exactly what SBCL makes, because it loads the release's
own compiler and builds with that.  So **if you checked the builder for `20261224`, you need not check it again**:
only H, the hash of what went in, is new.  [Its notes](../20261224/RELEASE.md) describe the builder, what a hostile
host can still do, and what was argued but not tested.  All of that holds here.

## Check it

**1. The signature and the reports** (a minute), from a modus checkout, never with a script that came with a release:

```sh
git clone https://github.com/modus-lisp/modus     # a current checkout: an older one cannot read this release's line
modus/scripts/release-fetch.py SERVER 20261227 release.sig DIR      # from any Blossom server, or download DIR as usual
modus/scripts/release-verify.sh DIR 20261227
```

`release.sig` covers every file here, and `scripts/release-pins.txt` in the checkout holds the H and measurement to
expect.  Both are signed by `npub1xthgtlmzyzdr47q0uc3vwje2epnj79kxfnclfjmrfsdmey2jcqmqyv9t4t`; compare that with a copy from
somewhere other than this site and our GitHub.  The check also opens the zip: its programs must be the three
beside it.

**2. The archive is the source you audited.**  `scripts/make-release-archive.py OUT.tar`, with `--repo REPO=GITDIR@COMMIT`
for each line of `attest/repos.txt` and `--src REPO=GITDIR@COMMIT` for the lines only `attest/src-repos.txt` has.  Its
SHA-256 is H.  (It needs SBCL, which packs the zip's sources, for two minutes.)

**3. The builder is what its source says.**  Step 3 of the [20261224 notes](../20261224/RELEASE.md).  Take the commits from
there, not from here: the builder contains natrium `d0b1b4c8`, and this release's archive has a newer one.

**4. Without trusting AMD.**  Build any file with SBCL: `sbcl --dynamic-space-size 16384 --script SCRIPT` in the archive's
`modus/`, with `MODUS_FASL=0` and the environment in its `attest/TARGET/manifest.txt`.  The zip can also be made from
the three programs and fresh checkouts, with `scripts/make-release-zip.lisp --release 20261227`.

## Tested

Logs are in `attest/checks/`.

- **The round**: nine guests at once on an EPYC 7C13, 443 to 674 s for eight of them and 1601 s for the zip.  Every
  output equals SBCL's, both report verifiers pass, and all nine reports carry one MEASUREMENT and one HOST_DATA.  In every
  guest the scan found the keys before the erase and none after.
- **The zip**: its programs are the three beside it, and `make-release-zip.lisp` makes the same bytes, on SBCL and on
  this release's modus.
- **The programs were run**, on one test script whose answers SBCL also gave: Linux x64, Linux arm64 (under `qemu-user`),
  the three Windows programs (under Wine), the Linux builder, and the web image (under Node, without the parts that use threads
  or files).  `modus-windows-x64.exe` passes the 19 checks of `test/win64/run-wine.sh`.  From the zip, `repl.sh` starts, and
  loads cram, json-simple and natrium from the zip's own `src/`; `desk.sh` starts, and answers a web browser's request and
  a VNC viewer's.
- **`modus-linux-x64`** passes the upstream ANSI test suite: 21,944 of 21,944 (`scripts/ansi-sweep.sh`).
- **The verifier** refuses altered copies of this release, each for its own reason.
- **natrium moved** (from `d0b1b4c8` to `79d44b6c`).  The tests of natrium and of twelve repositories that use it
  pass with the new one (`natrium-dependents.txt`).

## Open

- **`modus-macos-arm64` has not been run.**  We had no Mac for this round.  Its structure and signature were checked as it
  was written.
- The Windows programs ran under Wine, not on Windows, and the arm64 one under emulation, not on a board.
- The launchers for Windows (`.cmd`) and macOS (`.command`) were not run.
- `modus.mvmw` has no threads: starting one stops it with a fault, as in `20261224`.
- What `20261224` lists as open about the builder is still open, above all a host that watches the encrypted memory.
- A report says these files are this source.  It does not say the source is free of bugs or malice.

## Source

`attest/repos.txt` has the nine repositories the programs are built from; `attest/src-repos.txt` has all 74 in the zip:
every repository of modus-lisp but `dist`, which holds the releases, and `modus-lisp.github.io`, the website.
Each is at the commit named.
