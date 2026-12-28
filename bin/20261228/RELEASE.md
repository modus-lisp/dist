# modus 20261228: a new builder, and what its reports are worth

> **The reports here do not hold against whoever administers the machine that made them.**  Its processor runs old
> microcode (`0x0A0011D5`) with known, published weaknesses ([AMD-SB-3019](https://www.amd.com/en/resources/product-security/bulletin/amd-sb-3019.html)
> and later bulletins).  Someone with administrator's rights on that machine can use them to get a report over a program we never
> built.  It cannot be fixed for now: AMD's fixed microcode needs `0x0A0011D9` or later already running, and the
> board has no newer BIOS.  We know of no forged report.
>
> **What needs no trust in us, or in AMD: each program is byte for byte what SBCL builds from the published source.**  You can
> check that yourself (step 4).  What a report adds: nobody without administrator's rights on that machine changed a file on
> its way through our build.

Source: `modus-lisp/modus` commit `245b5e4f6c49a3aa4db512e00594835305f69151`.  Build ID `38122980` (`$((16#245b5e4))`).

| file | what it is |
|---|---|
| `modus-20261228.zip` | **start here**: the three programs for Linux, Windows and macOS, launchers for a REPL and a desktop, and the source of every modus-lisp repository but the website |
| `modus-linux-x64`, `modus-linux-arm64` | modus for Linux |
| `modus-windows-x64.exe` | modus for Windows |
| `modus-macos-arm64` | modus for macOS, Apple silicon |
| `modus.mvmw` | the web image |
| `modus-builder-linux-x64`, `modus-builder-windows-x64.exe` | modus with the tools that build modus |
| `modus-kiln-windows-x64.exe` | the Windows builder with kiln in it |

## New since 20261227, if you use the programs

- **Local time.**  `get-decoded-time`, and `decode-` and `encode-universal-time` without a zone, answer in the computer's own
  time zone, daylight time included.  They answered in GMT.  (On Windows they still do.)
- **Loading is faster**: natrium and cram from source in 10.7 s where it took 12.3, and from the compile cache in 1.1 s where it took
  1.5 (Linux x64).  Reading Lisp source takes about half the time, and finding a character in a string a quarter.
- **`#'(setf name)`** could be the wrong function, and calling it could end in "heap exhausted".  Fixed.  An undefined one is
  reported by its name.
- **`adjust-array`** of an array with two or more dimensions onto other storage works; it left the old array.
- **A method on `close`**, or on another standard function that takes methods, reaches code compiled before it (x64).
- **A rare loss of a global variable** in programs with threads that define or compile a great deal.  Fixed.

## New in how it is made

- **The firmware is proved.**  The builder starts from a new launch firmware, stage 0: about a hundred instructions and a small
  program.  A proof in Lean, checked by two independent checkers, says of the ROM's own bytes: whatever the host answers, writes or
  injects, the first instruction run outside the ROM is the first one of the file whose hash is in the ROM, in memory only the
  guest can read and write.
- **What the proof does not cover.**  It assumes a chip whose firmware is sound, which this one's is not.  It stops at that first
  instruction: what comes after it, the entry shim and the builder itself, is tested and reviewed, not proved.
- **The entry shim is reworked.**  A review found that a patient host, stopping the guest after every instruction, could learn part of
  the key of the builder of `20261224` and `20261227`.  In this one no small piece of a key stands where a host can watch it, and the
  tests look for that at every instruction of the code that handles keys.
- **Attacks were tried on it.**  Real exceptions and interrupts were injected into this builder as it ran on SEV-SNP, at ten points of its
  life.  In 66 runs the guest stopped for good or shut down, or the CPU itself refused the event, and no report or result came out that had not come out before.  In the controls, where the guest was made to go on, it did: the events do arrive.

So the software is harder to attack from its host than it was.  On this machine that does not change who can forge a report: its
administrator still can.

```
MEASUREMENT  8cb1b4e5db60a62e2f72106d11b68a75ef81bea81dcf07e1
             13162b22edea396be984b7a29635a278224407160abe64e1
             (1 vCPU EPYC-Milan, guest RAM 2800 MB, policy 0x30000)
H            55622cb7058b2b7d71a07c856e1f2e916cb547808acd525562dcba5ccad0091f
```

## Check it

**1. The signature and the reports** (a minute), from a modus checkout, never with a script that came with a release:

```sh
git clone https://github.com/modus-lisp/modus     # a current checkout
modus/scripts/release-fetch.py SERVER 20261228 release.sig DIR      # from any Blossom server, or download DIR as usual
modus/scripts/release-verify.sh DIR 20261228
```

It prints the caveat above with its PASS.  `release.sig` covers every file here; the measurement and H to expect are in the checkout's
`scripts/release-pins.txt`.  Both are signed by `npub1xthgtlmzyzdr47q0uc3vwje2epnj79kxfnclfjmrfsdmey2jcqmqyv9t4t`; compare
that with a copy from somewhere other than this site and our GitHub.

**2. The archive is the source you audited.**  `scripts/make-release-archive.py OUT.tar --release 20261228`, with `--repo REPO=GITDIR@COMMIT`
for each line of `attest/repos.txt` and `--src REPO=GITDIR@COMMIT` for the lines only `attest/src-repos.txt` has.  Its
SHA-256 is H.  (It needs SBCL.)

**3. The builder is what its source says** (about 25 minutes for three compilers):

```sh
# src/modus from 245b5e4, with vessel 1cb90960 and natrium 79d44b6c beside it
mkdir -p src/modus; git -C modus archive 245b5e4 | tar -x -C src/modus
TREE=$PWD/src/modus SOURCE_COMMIT=245b5e4f6c49a3aa4db512e00594835305f69151 \
  modus/scripts/ddc-builder.sh WORK
modus/stage0/test/proof.sh WORK2         # the proof of stage 0; needs Lean
```

SBCL, CCL and ABCL each make the builder, its entry shim and stage 0, down to the measurement above.

**4. Without trusting us or AMD.**  Build any file with SBCL: `sbcl --dynamic-space-size 16384 --script SCRIPT` in the archive's
`modus/`, with `MODUS_FASL=0` and the environment in its `attest/TARGET/manifest.txt`.  The zip can also be made from
the three programs and fresh checkouts, with `scripts/make-release-zip.lisp --release 20261228`.

## Tested

On an EPYC 7C13, with exactly this builder.  Logs are in `attest/checks/`.

- **The round**: nine guests, 313 to 563 s for eight of them and 1465 s for the zip.  Every output equals SBCL's, both
  report verifiers pass, and all nine reports carry one MEASUREMENT and one HOST_DATA.  In every guest the scan found the keys
  before the erase and none after.
- **An older release**: this builder also made `modus-linux-x64` from `20261227`'s archive, byte for byte the one published.
- **As an SEV-SNP guest**: the injections; eight wrong inputs, each refused; two build scripts that take a real exception, each the
  end of the guest; forging commands typed at its serial port all its life; and stage 0 against a hostile host, 56 checks.
- **On a machine of ours that plays the host and AMD's security processor**: 54 cases, among them the cipher and the end of the keys an
  instruction at a time.  And 20,000 random messages against another implementation of the cipher.
- **The three compilers and the proof**, as in step 3.
- **The programs were run**, on one test script whose answers SBCL also gave: Linux x64, Linux arm64 (under `qemu-user`),
  the three Windows programs (under Wine), the Linux builder, and the web image (under Node, without threads or
  files).  `modus-windows-x64.exe` passes the 19 checks of `test/win64/run-wine.sh`, and `modus-linux-x64` the upstream ANSI test
  suite: 21,944 of 21,944.  From the zip, `repl.sh` starts and loads libraries from the zip's own `src/`, and `desk.sh` answers a web browser's
  request and a VNC viewer's.

## Open

- **The machine's firmware**, as said at the top.
- The entry shim and the builder's kernel are not proved.
- A host can see the guest's encrypted memory change.  We know of nothing left in it that gives a key away; that is argued and
  tested, not proved.
- `modus-macos-arm64` has not been run: we had no Mac for this round.  The Windows programs ran under Wine, not on Windows, the arm64 one
  under emulation.  The launchers for Windows and macOS were not run.
- `modus.mvmw` has no threads: starting one stops it with a fault.
- A report says these files are this source.  It does not say the source is free of bugs or malice.

More: modus `docs/attested-release.md`, `docs/snp-stage0.md` and `proof/stage0/README.md`.

## Source

`attest/repos.txt` has the nine repositories the programs are built from; `attest/src-repos.txt` has all 74 in the zip:
every repository of modus-lisp but `dist`, which holds the releases, and `modus-lisp.github.io`, the website.
Each is at the commit named.
