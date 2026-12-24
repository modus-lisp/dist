# modus 20261223: one attested builder for many releases

> **Two notes, 2026-12-24, from a review of the builder.**
>
> **Check this release with the verifier in a modus checkout, not with one that came with it**:
> `modus/scripts/release-verify.sh DIR 20261223`.  The `attest/verify.sh` shipped here read the
> measurement and the archive hash it trusted from this same directory, so an altered copy of the
> release naming the withdrawn builder of `20261222` would have passed it.  The release itself is
> unchanged and passes the new verifier, which takes both from the modus repository.
>
> **What the attestation does not yet rule out: a host that injects exceptions.**  The builder's #VC
> exception handler acts on what the hypervisor tells it without checking that the interrupted
> instruction could have caused it (the class of attack published as WeSee, IEEE S&P 2024).  A host
> able to mount it could plausibly obtain a report the builder did not mean to make.  We have not
> demonstrated it, and it is far from typing a line at a serial port, but the CPU's report should
> not be read as proof against such a host.  A builder that closes this is being made.  That the
> programs are SBCL's bytes for this source does not depend on it.

> **Superseded by [`20261223b`](../20261223b/).**  This release's attestations are sound, but its
> builder compiles a release with its own compiler, so it reproduces SBCL only for releases whose
> compiler matches its own.  `20261223b`'s builder loads each release's compiler from source; use
> its builder and measurement for later releases.

Source: `modus-lisp/modus` commit `d05ff4c8a65bfd11a10f063d516bdb3c2ecf40dc` (on `main`, merged as `85f19498`).
Build ID `218496844` (`$((16#d05ff4c))`).  Builder: modus `2ac795c254f8a1aa381aa35deaf732355425bce9`
(the commit before; `d05ff4c8` changes only `docs/`, so the builder's image source is the release's).

Each of the eight programs below was built inside an AMD SEV-SNP confidential VM by a bare-metal
modus with no operating system under it, and comes with a report signed by the CPU.  What is new is
which builder that is, and what its reports can say.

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

No release zip this round (it is not attested, and is made from these programs and the org tree by
`scripts/make-release-zip.lisp` as before).

## The hole this closes

The builders of `20261216` and `20261222` dropped into the CL REPL on COM1 when their round was
done.  COM1 belongs to the host.  So the host could type one form at it --
`(snp-attestation-report <any 64 bytes>)` -- and get back a report signed by the CPU, under the
builder's own measurement, with any REPORT_DATA it liked: a "report" for a manifest the builder
never wrote, for programs it never built.  We did it to the published `linux-x64` builder of
`20261222`.  **Do not rely on reports from those two releases' builders** (their programs are withdrawn; see their RELEASE.md): every one of their
programs is still byte-identical to SBCL's build of its commit (step 4 there still holds), but the
reports prove nothing a host could not have forged.

The LTS builder:

- **asks the PSP for a report exactly twice**: at start, to read its own HOST_DATA (with a fixed
  REPORT_DATA text), and at the end, over SHA-512 of the manifest.  A third request refuses.
- **then erases the keys** the guest needs to ask (VMPCK0..3: the secrets page, and the copies a
  request and AES-GCM's key schedule made), and **scans all of its RAM for them** -- 2688 MB, before
  the erase (which must find the secrets page, so the scan is known to work) and after (which must
  find nothing).  Only if nothing is left does it bring up a network card.  With no key, no code in
  the guest can get another report, whatever it runs.
- **has no REPL and reads nothing from the serial port.**  Output goes to COM1; input is never read
  (a read stops the machine).
- **serves files and nothing else**: GET of its manifest, report and outputs; any other method
  is 405, any other path 404.
- **refuses and halts for good** -- no build, no second report -- on any problem: see below.

## One builder, many releases

The builder knows nothing about a release.  Its launch measurement covers stage 0 (our 64 KB
firmware) and one blob, entry shim + builder, and is the same for every release:

```
builder (attest/modus-uefi-builder.efi)  46,611,456 bytes  sha256 5dfe79280e6f936f0f655a542db3ad313bb62a1626f29e22b5b0d5115b15a1dc
blob    (attest/builder.blob)            46,667,808 bytes  sha256 e5b03501d7a42e71299d7a89e04932622216423aa6d3368b19dd6abdb33ff885
ROM     (attest/stage0.rom)                  65,536 bytes  sha256 20816ff91dc1eab257d8b8d489e5af849f391c69a03d64f9d6dd02d519ea770d
MEASUREMENT  0ae8c9ddbf4450ea10b5b16836c260f4603fd2004d6839268239354328ea8f07e36ea8bde10c62080b3a5c3b48e1b420
             (1 vCPU EPYC-Milan, guest RAM 2688 MB, policy 0x30000)
```

A release is one archive, `attest/release.tar` (29,112,320 bytes), made deterministically from git
objects by `scripts/make-release-archive.py`: every checkout the eight targets read at a recorded
commit (`attest/repos.txt`), and `build/recipe.sexp` naming each target's script, environment and
output.  Its SHA-256

```
H = 1d7383a036f7a7d287cac5f73ffddb4c506c68ea61c9a82cfce84b5c00f35307
```

is given to the guest as HOST_DATA (QEMU `sev-snp-guest,host-data=`), which the host sets at launch,
the guest cannot change, and every report carries.  The archive itself and the target's name come
in over fw_cfg.  One guest per target.  The guest refuses unless HOST_DATA is non-zero and equals
the SHA-256 of its own private copy of the archive, checked before it reads anything in it; and
unless the target is in the archive's recipe.  The manifest names H, the target, the script, every
environment setting and each output's hash; the report's REPORT_DATA is the manifest's SHA-512.

## Check it

**1. The reports** (a minute).  With a checkout of modus at the commit above:

```sh
git clone https://github.com/modus-lisp/modus     # a current checkout
modus/scripts/release-verify.sh DIR 20261223         # DIR: this directory, downloaded
```

`release.tar` is H; `recipe.sexp` is the archive's; with `sev-snp-measure` installed, `stage0.rom`
measures to `expected-measurement.hex`; and for every program: its hash is its manifest's; the
manifest says `result ok`, names its directory's target, `host-data H` and `inputs` the archive;
the report's MEASUREMENT is the builder's, HOST_DATA is H, REPORT_DATA is the manifest's SHA-512,
debug is off, VMPL is 0, chip_id is `attest/CHIP_ID`, reported TCB >= `attest/MIN_TCB`, and it is
signed by a VCEK that chains to AMD's root (fetched from AMD's KDS).  An independent verifier,
`test/snp/verify-builder-report.lisp` on cl-sev-snp, checks the same; its output for each program is
`attest/*/verify-cl.txt`.

**2. The archive is the source you audited.**  Remake it from the org's repositories:

```sh
python3 scripts/make-release-archive.py OUT.tar --repo modus=MODUS.git@d05ff4c8... \
  --repo vessel=...@a5efc407... ...        # one --repo per line of attest/repos.txt
sha256sum OUT.tar                           # == H
```

**3. The builder is what its source says** (about 20 minutes per host):

```sh
SOURCE_COMMIT=2ac795c254f8a1aa381aa35deaf732355425bce9 \
EXPECT=5dfe79280e6f936f0f655a542db3ad313bb62a1626f29e22b5b0d5115b15a1dc \
BLOBS=e5b03501d7a42e71299d7a89e04932622216423aa6d3368b19dd6abdb33ff885 \
  scripts/ddc-builder.sh WORK            # modus at 2ac795c2; vessel a5efc407 and natrium d0b1b4c8 beside it
```

SBCL 2.2.9, CCL 1.12.2 and ABCL 1.9.2 each compile the builder, and all three give its
46,611,456 bytes, the same 21,712-byte entry shim, and the same ROM as `attest/stage0.rom`.  This
is done once per builder, not per release.

**4. Without trusting AMD at all.**  Every program is byte-identical to SBCL's build of the same
commit (`sbcl --dynamic-space-size 16384 --script SCRIPT` from the archive's `modus/`, with
`MODUS_FASL=0` and the environment in its manifest, the output variable pointed where you like).

## What it does not say

- It does not say the source is free of bugs or malice.  It says these programs are this source.
  Between its two requests the builder runs the archive's build scripts with full guest privilege,
  so a report is worth as much as the audit of the archive it names: a malicious archive could ask
  for a report of its own, or print the keys to COM1 for the host to ask with.  Either report would
  still carry HOST_DATA = H, so it can only be about that archive.
- What compiles is the builder's compiler, not the archive's.  On a modus host the build reads
  `mvm/` and `boot/` from the running image (lib/load-mvm.lisp), so this builder's output for a
  release equals SBCL's build of it only while that release's compiler emits what the builder's
  does.  For this release it does.  For modus `257d1314` (release `20261222`) it does not: the
  same builder, same measurement, built `257d1314`'s linux-x64 as 46,015,565 bytes, sha256
  `80b9a83ccb0ce76d5d6d353d398df403bd749229e376224eba3aca1f246763b6`, where SBCL's (and the
  published) is 45,973,613 bytes, `d6245a825d655830bf0ae783c8740faa8f93233dda1acddb8392767bbcd5caee`.
  The hosted builder CLI of the same compiler gives the guest's bytes; the published hosted
  builder of `257d1314` gives SBCL's.  The report for that build is valid and says exactly that:
  this builder, that archive, those bytes.
- The builder runs on AMD's firmware and silicon; step 1 trusts them.
- All eight reports carry one chip_id (`attest/CHIP_ID`), an EPYC 7C13 in a two-socket machine.
- The macOS program was made around a Darwin image compiled in the same guest; that image is not
  shipped, and has no line of its own in the manifest.
- The new programs were not tested beyond: they are SBCL's bytes, and `modus-linux-x64` evaluates.
  `modus-linux-x64` is 9.3 MB smaller than `20261222`'s (36,706,403 bytes); SBCL makes the same.

## Tested

- All eight targets: built in the guest, equal to SBCL's build of `d05ff4c8`, both verifiers PASS,
  the same MEASUREMENT in all eight reports (`attest/*/round.log`).
- `attest/verify.sh` PASSes, and fails a truncated program, another target's report, an edited
  manifest and a changed `release.tar`.
- Refusals, each a guest on this host's SNP that says AB-REFUSED, erases its keys (scan: 1 before,
  0 after), halts, makes no second request and answers no HTTP: the archive changed by one byte;
  a wrong HOST_DATA; zero HOST_DATA; a target not in the recipe; an archive over the 128 MB slot
  (`attest/checks/refusals/`).
- The REPL hole, `drive.py`'s approach against this builder (`test/snp/builder-hole-test.py`):
  the forging form, `%ab-psp-report`, `%ab-stop`, ^C, `:q`, `(sb-ext:quit)` typed at COM1 every
  3 s for the guest's whole life, with a NIC and without, and against a refused guest.  No report
  came back; COM1 took 71-85 bytes in five minutes (the guest never reads its UART, so QEMU lets in
  only a FIFO's worth); the PSP was asked exactly twice (once when refused); the key scan found the
  keys before the erase and none after.  With the NIC: the index's 5 files came back with the index's
  bytes; POST, PUT, DELETE, PATCH, HEAD, OPTIONS, CONNECT, TRACE, EVAL and `get` were 405; 13 hostile
  paths (`/build/recipe.sexp`, `..`, `%2e%2e`, `//`, a NUL, 3000 bytes) were 404; a 70 KB request
  was dropped and the server kept answering (`attest/checks/hole-*`).
- DDC of the builder: SBCL, CCL, ABCL (step 3).
- Checked again separately before publishing: a new replay typing the forging form, the builder's own report
  function, ^C and `(+ 1 2)` at COM1 every 3 s for an hour against the `web` guest (nothing evaluated, no
  forged report, two PSP requests, keys 4 before the erase and 0 after); `attest/verify.sh` PASS with
  `sev-snp-measure`; and `modus-linux-x64` rebuilt by plain SBCL from a clean git checkout of `d05ff4c8`:
  `2017c7bc...`, identical.
- Gate on the merge into main (`85f19498`): 31 builds, ANSI 21944/21944, DDC x64/aarch64/riscv32 PASS.

Guest: 1 vCPU EPYC-Milan, 2688 MB, policy `0x30000` (no debugging, no migration agent), VMPL 0,
under QEMU 11.1.3 with our stage 0.  Design: modus `docs/attested-release.md` ("The LTS builder
under stage 0") and `docs/snp-stage0.md`.

## Source

`attest/repos.txt`: the repositories in the archive, each at the commit named.
