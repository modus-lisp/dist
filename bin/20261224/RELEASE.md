# modus 20261224: the builder is hardened against its own host

> **Note, 2026-12-28.  These reports should not be relied on against someone who controls the machine that made
> them.**  Its processor firmware predates AMD's fixes for known attacks on SEV-SNP (it runs microcode `0x0A0011D5`;
> AMD's fix for [loading malicious microcode](https://www.amd.com/en/resources/product-security/bulletin/amd-sb-3019.html)
> starts at `0x0A0011DB`), and a review found weaknesses in the builder.  We know of no forged report.  The
> programs are byte for byte SBCL's builds of the published source, which you can check without trusting the
> reports.  [`20261228`](../20261228/) has a new builder; the firmware can't be updated for now, as the board has no newer
> BIOS, so the same caveat holds there.  How the earlier releases came to be withdrawn is in [This Week in Modus No. 42](https://modus-lisp.github.io/issues/2026-12-26/).

> **Corrected 2026-12-24, after another review.  The programs and reports are unchanged.**
> **Update your modus checkout before checking any release**: the earlier `release-verify.sh` could
> probably have been made to run commands by a maliciously prepared copy of a release (this one is safe
> to check).  Step 3 below used a script that did not tie its result to the reports' measurement; the
> new one does.  That review did not finish the low-level guest code (stage 0, memory, exceptions,
> keys), so that part has had one independent reviewer, not two.
>
> **Signed 2026-12-25** by modus's release key, which also signs the peas and the verifier's trusted list:
> `npub1xthgtlmzyzdr47q0uc3vwje2epnj79kxfnclfjmrfsdmey2jcqmqyv9t4t`.  `release.sig` covers every file here,
> this one included.  Compare the npub with a copy from somewhere other than this site and our GitHub.

> **This release replaces `20261223` and `20261223b`, which are withdrawn.**  Their builders have the
> holes described under "What changed", and their measurements are revoked in modus's
> `scripts/release-pins.txt`: the verifier refuses any report made under them.  Take the programs here.

Source: `modus-lisp/modus` commit `9bf290ffc9b4140468ade5a992c9bda1ace026b2` (on `main`).
Build ID `163522831` (`$((16#9bf290f))`).  Builder: modus `9bf290ff` itself (made from a clean
`git archive` of that commit, vessel at its `vessel.pin` `af2d462f`, natrium `d0b1b4c8` beside it).

Each of the eight programs below was built inside an AMD SEV-SNP confidential VM by a bare-metal
modus with no operating system under it, and comes with a report signed by the CPU.  Each is also
byte for byte what plain SBCL builds from the same source.

| file | built by | environment |
|---|---|---|
| `modus-linux-x64` | `mvm/build-generic-cli.lisp` | |
| `modus-windows-x64.exe` | `mvm/build-win64-cli.lisp` | |
| `modus-macos-arm64` | vessel's `host/build/build-macos-cli.lisp` | |
| `modus-linux-arm64` | `mvm/build-aarch64-cli.lisp` | |
| `modus.mvmw` (the web image) | `mvm/build-web.lisp` | `MODUS_NO_JIT=1` |
| `modus-builder-linux-x64` | `mvm/build-generic-cli.lisp` | `MODUS_BUILDER=1 MODUS_NARROW_STRINGS=1` |
| `modus-builder-windows-x64.exe` | `mvm/build-win64-cli.lisp` | `MODUS_BUILDER=1 MODUS_NARROW_STRINGS=1` |
| `modus-kiln-windows-x64.exe` | `mvm/build-kiln-windows.lisp` | `MODUS_BUILDER=1 MODUS_NARROW_STRINGS=1` |

No release zip this round (it is not attested).

## What changed since 20261223b

The machine that runs the guest is not trusted: that is the point of the attestation.  A review found
that such a host had ways into the builders of `20261223` and `20261223b`.  It could inject exceptions
that the builder acted on, and it could influence what our launch firmware, stage 0, concluded about
whether it was running under SEV-SNP.  Either might have led to a report the builder did not mean to make.
Nobody has shown an attack, but those reports should not be read as proof against a host that tries, and
both releases are withdrawn.  This builder closes both.

- **Every exception ends the guest.**  A host can deliver any exception or interrupt at any
  instruction.  The old builder handled some and carried on.  This one handles none: all 256
  vectors lead to one routine that zeroes the keys, the registers and RAM, asks the hypervisor to
  end the guest, and halts for good.  The builder no longer does anything that needs an exception
  handler: it talks to the serial port by explicit request, reads CPU features from the page the
  CPU's security processor checked, and programs no device.  An exception in the first moments, before
  the builder's own table is in place, also ends the guest, but zeroes less (see below).
- **Stage 0 runs only as an SEV-SNP guest.**  Our 64 KB firmware used to look whether it was
  running under SEV-SNP, and a host could have influenced the answer.  Now anything but "yes" stops it,
  and it checks that memory encryption really is on before it relies on it.  Tests on ordinary
  machines use a different, marked ROM with a different measurement, which the release scripts refuse.
- **The requests to the security processor use constant-time cryptography.**  The AES-GCM that seals
  them is now the CPU's own AES and carry-less multiply instructions, with no table look-up and no
  branch that depends on the key.  The key is never a Lisp object, and its working copies are zeroed.
- **Results leave through shared memory; there is no network code.**  The network drivers, TCP and the
  HTTP server are gone from the builder.  When the keys are erased and a scan of RAM finds none left, the
  guest copies its results to a region it shares with the host, and halts.  The host reads them there.
- The check that the archive is the one HOST_DATA names is made three times, not once.

It is a **new builder with a new measurement**.

The programs themselves are 67 commits newer: float locals and hot variables in registers, smaller
`handler-case`, threading fixes, RISC-V 64 and PowerPC Mac work, among others.

## The builder and the release

```
builder (attest/modus-uefi-builder.efi)  39,862,272 bytes  sha256 8eb5ef695adb48396d1e870a8c419aa35e55ecfcdfa5af086b485b86026f6255
blob    (attest/builder.blob)            39,918,608 bytes  sha256 b92a740fb95a8c5b5a1d07f57b77897edf776b633db7910ed69a7460e08dc5b1
  its entry shim                             27,504 bytes  sha256 b18641b65b866bd6c2c13a32c773437e8bf7171542dca58af2bbc6de4d68902f
ROM     (attest/stage0.rom)                  65,536 bytes  sha256 cce778082109dee954fb060f2ee696bbc76e7d2abbcc93034c5191d65d0b95be
MEASUREMENT  30b7f65c2f9ae3bed1cfe71c71c9a6f7bfdbb23b13a6527e1a7a691f9c6f510df98e5d05e04e93582056038dc02540bf
             (1 vCPU EPYC-Milan, guest RAM 2800 MB, policy 0x30000)
```

The release is `attest/release.tar` (29,245,440 bytes), made from git objects by
`scripts/make-release-archive.py` at the commits in `attest/repos.txt`.  Its SHA-256, the guests'
HOST_DATA:

```
H = 1a5cb93b343b97a4256f47e91db5ef2915ac9bdec66f16698e51d9f30e3eab30
```

## Check it

**1. The reports** (a minute), from a modus checkout, never with a script that came with a release:

```sh
git clone https://github.com/modus-lisp/modus     # a current checkout
modus/scripts/release-verify.sh DIR 20261224      # DIR: this directory, downloaded
```

The measurement and H it trusts are in the checkout's `scripts/release-pins.txt`.  Nothing in this
directory is believed, **but the checkout is**: step 1 is as good as your copy of the modus repository.
The list of trusted values in it is signed by the key above (the scripts are not); if you have the key from
elsewhere, say so: `SIGNER=npub1... modus/scripts/release-verify.sh DIR 20261224`.  Steps 2 and 3 replace that trust with your own work: they remake H and the
measurement from source.  It needs python3 with `cryptography`, and the network for AMD's
certificates; with `sev-snp-measure` it also works the measurement out of `attest/stage0.rom`.  With
`release.sig` it also checks that every file in this directory is the one signed for.

A copy from any Blossom server is as good as one from here:
`modus/scripts/release-fetch.py SERVER 20261224 release.sig DIR`.

**2. The archive is the source you audited.**

```sh
python3 scripts/make-release-archive.py OUT.tar --repo modus=MODUS.git@9bf290ff... \
  --repo vessel=...@af2d462f... ...        # one --repo per line of attest/repos.txt
sha256sum OUT.tar                           # == H
```

**3. The builder is what its source says** (about 25 minutes for three compilers):

```sh
# modus-src/modus from 9bf290ff, with vessel af2d462f and natrium d0b1b4c8 beside it
mkdir -p modus-src/modus; git -C modus archive 9bf290ff | tar -x -C modus-src/modus
TREE=$PWD/modus-src/modus SOURCE_COMMIT=9bf290ffc9b4140468ade5a992c9bda1ace026b2 \
  modus/scripts/ddc-builder.sh WORK        # the script from a current checkout
```

SBCL 2.2.9, CCL 1.12.2 and ABCL 1.9.2 each compile the builder, its entry shim (which holds the stop
routine and the cryptography) and stage 0.  From each compiler's own output the script puts the blob
together, builds stage 0 for it and works out the measurement, which must be `30b7f65c...`.  All three
give it, and the same bytes throughout.  That rules out a backdoor in one of the compilers.  It does not
rule out malice in the source all three compile, or in the small Python tools that join the blob.

**4. Without trusting AMD.**  Every program is byte-identical to SBCL's build of `9bf290ff`
(`sbcl --dynamic-space-size 16384 --script SCRIPT` from the archive's `modus/`, `MODUS_FASL=0` and
the environment in its manifest).

## The same builder, an older release: modus 257d1314

With the same builder (same measurement, `30b7f65c...`), one guest built modus `257d1314`'s linux-x64
from the archive `20261223` and `20261223b` used for this check (H
`caf876ac9cbcac3d464051e61b6f7994323609e339df4bc2bb357867643fa222`, remade from git): 45,973,613 bytes,
sha256 `d6245a825d655830bf0ae783c8740faa8f93233dda1acddb8392767bbcd5caee`.  That is SBCL's build of
`257d1314`, made again for this check, and the program `20261222` published.  Both report verifiers
PASS.  The record, with the archive's repositories, is `attest/checks/release-257d1314/`.

## Tested

On an EPYC 7C13, QEMU 11.1.3, Linux 6.14, all with the builder above.  Logs are in `attest/checks/`.

As a real SEV-SNP guest:

- **All eight targets**, eight guests at once, 367-548 s each: every output equals SBCL's, both report
  verifiers PASS, one MEASUREMENT and one HOST_DATA in all eight reports.  In every guest the scan
  found the keys before the erase and none after (`attest/*/round.log`).  No guest took an exception.
- **Refusals** (`refusals/`): an archive with one byte changed, a wrong HOST_DATA, no HOST_DATA, an unknown
  target, no target, a 65-character target, no archive, an oversize archive.  Each was refused before
  anything was built; keys erased, no results, no second report.
- **The serial port** (`hole.log`, `hole-refuse.log`): the form that forged reports from the `20261222`
  builder, offered at COM1 for the guest's whole life and a minute past its halt.  No forged report; the
  security processor was asked twice in a build and once in a refused run.  The guest never reads the
  port, so only the first 71 bytes got as far as its serial chip.
- **Real exceptions** (`builder-snp-fault-test.log`): a page fault and a CPUID, each inside a Lisp
  error handler.  Both guests stopped, and neither handler ran.
- **Stage 0 against a lying host** (`stage0-cpuid-count.log`): an empty CPU-feature page, and page tables
  without the encryption bit.  Stage 0 stopped each time, silently.

Without SEV-SNP, on the same machine (as plain KVM guests, or as programs):

- `builder-stop-test.log`: 682 exceptions, interrupts and forged exception frames at four points of the
  builder's life.  Every one ended in a halted guest with its keys zeroed.  32 controls, handlers made to
  resume on purpose, were seen to resume.
- `gcm-test.log`: 20,000 random messages against Python's `cryptography`, each also with one bit changed.
- `stage0-offline.log`: the ROM builds the same twice, QEMU's own parser reads it, and two programs agree
  on its measurement.
- `builder-plain-test.log`: builds that fail in various ways are never reported as `ok`.

The verifier: `release-verify.log` (this directory, with H and the measurement from our own builds, not
from here) and `release-verify-test.log` (the same directory altered in various ways is refused).

## Argued, not tested

- That an exception the *hypervisor* injects under SEV-SNP ends as the guest's own does.  The gates and
  the code are the same, but we have not mounted the attack.
- That a fault injected at the moment stage 0 asks whether it is an SEV-SNP guest stops it.
- That the cryptography's time does not depend on the key.  It follows from the code; it was not measured.
- That a host learns no key from what a stopped guest leaves in its encrypted memory.  An exception
  before the builder's own table is in place stops the guest without zeroing everything.

## What a hostile host can still do

- **Stop, stall or starve the guest.**  It gets no report, or no results.
- **Give it nothing, or garbage.**  A wrong archive is refused; a failed request gives no report.
- **Change the results after the guest wrote them.**  The report no longer matches, and the check fails.
- **Watch from the other hardware thread, or time the caches.**  The machine runs two threads per core (SMT;
  the reports say so).  The requests to the security processor are written not to depend on the key; the
  rest of the builder is not written that way.
- **Watch the encrypted memory.  This is open.**  The same data at the same address always encrypts to the
  same bytes, and a host that stops the guest after every instruction can compare them (the attack published
  as CipherLeaks).  The key's working copies are in memory while a request is sealed, and nothing here
  masks them.  We have not tried it.
- **Use a flaw in the CPU or its security processor's firmware, or attack the hardware physically.**

If any of that matters to you, use step 4, which trusts neither AMD nor the host.

## What it does not say

- It does not say the source is free of bugs or malice; it says these programs are this source.  The
  builder runs the archive's build scripts with full guest privilege, so a malicious archive could ask for
  a report of its own; any such report still carries HOST_DATA = H, so it can only be about that archive.
- One builder serves many releases as long as their build scripts run on its Lisp.  Shown for `9bf290ff`
  (all eight targets) and `257d1314` (linux-x64 only).
- All reports carry one chip_id (`attest/CHIP_ID`), an EPYC 7C13 in a two-socket machine.
- The macOS program was made around a Darwin image compiled in the same guest; that image is not
  shipped and has no line of its own in the manifest.
- The programs were not run beyond `modus-linux-x64` evaluating two expressions.

Guest: 1 vCPU EPYC-Milan, 2800 MB, policy `0x30000`, VMPL 0, under QEMU 11.1.3 with our stage 0.
Design: modus `docs/attested-release.md` and `docs/snp-stage0.md`.

## Source

`attest/repos.txt`: the repositories in the archive, each at the commit named.  vessel moves to
`af2d462f` (modus's `vessel.pin`); the others are at the commits `20261223b` used.
