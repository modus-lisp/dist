# modus 20261223b: the builder compiles with the release's compiler

> **Two notes, 2026-12-24, from a review of the builder.**
>
> **Check this release with the verifier in a modus checkout, not with one that came with it**:
> `modus/scripts/release-verify.sh DIR 20261223b`.  The `attest/verify.sh` shipped here read the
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

Source: `modus-lisp/modus` commit `8ca1cbc962e9b523d941b27c72833253f3b81cab` (on `main`).
Build ID `147463356` (`$((16#8ca1cbc))`).  Builder: modus `8ca1cbc9` itself (made from a clean
`git archive` of that commit, vessel at its `vessel.pin` `66931465`, natrium `d0b1b4c8` beside it).

Each of the eight programs below was built inside an AMD SEV-SNP confidential VM by a bare-metal
modus with no operating system under it, and comes with a report signed by the CPU.  The guest, the
reports and the checks are those of `20261223` (see its RELEASE.md for the design: two PSP requests,
the keys erased and RAM scanned for them, no REPL, GET only, halt on any refusal).  What is new is
which compiler the builder runs.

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

## What changed since 20261223

**The builder compiles a release with the release's own compiler.**  Through `20261223`, a modus
host running a build script did not load `mvm/` or `boot/` from the tree: the running image's
compiler compiled the archive's source.  So a builder reproduced SBCL's bytes only for releases
whose compiler emitted what its own did.  `20261223`'s builder, given modus `257d1314`, built a
linux-x64 that was not SBCL's (`80b9a83c...` against `d6245a82...`); its RELEASE.md said so.

Now a builder runs a build script the way SBCL does: as a generic Common Lisp host that loads the
tree's compiler from source and calls the tree's own `BUILD-IMAGE`.  The tree's packages are
loaded in an overlay beside the image's own, so the builder's evaluator, JIT and runtime keep
running on their own definitions while the release's compiler builds the release (modus
`docs/attested-release.md`, "What compiles is the release's compiler").

So **one builder and one launch measurement serve releases whose compiler differs from the
builder's**, as long as the builder can run the release's build scripts, the same portability
condition SBCL, CCL and ABCL meet.  Checked with modus `257d1314` below.

The rest of the 77 commits since `d05ff4c8` are compiler and runtime work (handler-case, x64
code generation, the 32-bit native tiers, PowerPC Mac) that changes the programs' bytes, not how
they are attested.

## One builder, many releases

```
builder (attest/modus-uefi-builder.efi)  42,037,248 bytes  sha256 054dc9b287cc6dc103bb4fb16a6b02d7f63ef50f1cadfb5643eec66141672a8c
blob    (attest/builder.blob)            42,093,968 bytes  sha256 8fe314adb0484c8af9df34e5e43f20d31f8d428299bcddec1de05fb10049e0ab
ROM     (attest/stage0.rom)                  65,536 bytes  sha256 91f62278c35c5ab5fc49d251b635bca8f25e7a78eda46a84291cc2c931ade3eb
MEASUREMENT  95781e9ab7293d90c0e1b37539390c191e4298f8b82bb3b35577cfa2143ac42b719e4309bbe237002db813508abc41c0
             (1 vCPU EPYC-Milan, guest RAM 2688 MB, policy 0x30000)
```

This is a new builder: `20261223`'s measurement (`0ae8c9dd...`) cannot run the release's compiler.

The release is `attest/release.tar` (29,245,440 bytes), made from git objects by
`scripts/make-release-archive.py` at the commits in `attest/repos.txt`.  Its SHA-256, the guests'
HOST_DATA:

```
H = fdf87398eecea33b32d339b1f73b751dc6913e201f5737186a119b3789c20784
```

## The same builder, an older release: modus 257d1314

With the same builder (same measurement, `95781e9a...`), one guest built modus `257d1314`'s
linux-x64 from that release's archive (H `caf876ac9cbcac3d464051e61b6f7994323609e339df4bc2bb357867643fa222`,
the archive `20261223` used for the same check): 45,973,613 bytes, sha256
`d6245a825d655830bf0ae783c8740faa8f93233dda1acddb8392767bbcd5caee` -- SBCL's build of `257d1314`
and the published `20261222` program.  Both report verifiers PASS (MEASUREMENT this builder's,
HOST_DATA that archive's), the keys erased (4 copies before, 0 after).  `20261223`'s builder made
`80b9a83c...` from the same archive.  The record is `attest/checks/release-257d1314/` (the archive
itself is not shipped: remake it from its README and `20261222`'s repos).

## Check it

**1. The reports** (a minute), with a checkout of modus at the commit above:

```sh
git clone https://github.com/modus-lisp/modus     # a current checkout
modus/scripts/release-verify.sh DIR 20261223b         # DIR: this directory, downloaded
```

It checks `release.tar` is H, `recipe.sexp` is the archive's, `stage0.rom` measures to
`expected-measurement.hex` (with `sev-snp-measure`), and for every program its manifest, its
report (MEASUREMENT, HOST_DATA = H, REPORT_DATA = SHA-512(manifest), debug off, VMPL 0, chip_id,
TCB) and AMD's chain.  `test/snp/verify-builder-report.lisp` (cl-sev-snp) checks the same
independently: `attest/*/verify-cl.txt`.

**2. The archive is the source you audited.**

```sh
python3 scripts/make-release-archive.py OUT.tar --repo modus=MODUS.git@8ca1cbc9... \
  --repo vessel=...@66931465... ...        # one --repo per line of attest/repos.txt
sha256sum OUT.tar                           # == H
```

**3. The builder is what its source says** (about 15 minutes per host):

```sh
SOURCE_COMMIT=8ca1cbc962e9b523d941b27c72833253f3b81cab \
EXPECT=054dc9b287cc6dc103bb4fb16a6b02d7f63ef50f1cadfb5643eec66141672a8c \
BLOBS=8fe314adb0484c8af9df34e5e43f20d31f8d428299bcddec1de05fb10049e0ab \
  scripts/ddc-builder.sh WORK            # modus at 8ca1cbc9; vessel 66931465 and natrium d0b1b4c8 beside it
```

SBCL 2.2.9, CCL 1.12.2 and ABCL 1.9.2 each compile the builder; all three give its 42,037,248
bytes, the same 21,712-byte entry shim (sha256 `48be8cee...7f767474`) and the same ROM as `attest/stage0.rom` (`attest/checks/ddc.log`).

**4. Without trusting AMD.**  Every program is byte-identical to SBCL's build of `8ca1cbc9`
(`sbcl --dynamic-space-size 16384 --script SCRIPT` from the archive's `modus/`, `MODUS_FASL=0` and
the environment in its manifest).

## What it does not say

- It does not say the source is free of bugs or malice; it says these programs are this source.
  Between its two requests the builder runs the archive's build scripts with full guest privilege,
  so a malicious archive could ask for a report of its own or print the keys to COM1; any such
  report still carries HOST_DATA = H, so it can only be about that archive.
- **"Many releases" has a condition.**  The builder reproduces a release's bytes when the release's
  build scripts run on the builder's Lisp, as they must on CCL and ABCL.  A release that needs
  something this builder's runtime lacks needs a new builder (and its DDC).  Shown for two
  compilers so far: `8ca1cbc9` (its own) and `257d1314` (linux-x64 only); the other seven
  `257d1314` targets and other releases were not run against this builder.
- The builder now runs the release's code more deeply than before: the release's compiler, not
  only its build scripts, runs inside the guest.  That changes nothing in what the report proves
  (the archive is H either way), and nothing in the privilege it already had.
- The builder runs on AMD's firmware and silicon; step 1 trusts them.
- All reports carry one chip_id (`attest/CHIP_ID`), an EPYC 7C13 in a two-socket machine.
- The macOS program was made around a Darwin image compiled in the same guest; that image is not
  shipped and has no line of its own in the manifest.
- The programs were not tested beyond: they are SBCL's bytes, and `modus-linux-x64` evaluates.
- vessel moves to `66931465` (modus's `vessel.pin`); the other repositories are at the commits
  `20261223` used.

## Tested

- All eight targets: built in the guest (377-558 s each, eight guests at once), equal to SBCL's
  build of `8ca1cbc9`, both verifiers PASS, the same MEASUREMENT in all eight reports, every guest's
  key scan 4 copies of VMPCK0..3 before the erase and 0 after (`attest/*/round.log`).
- `attest/verify.sh` PASS (8 artifacts, with `sev-snp-measure`).
- A refusal: the archive with one byte changed (HOST_DATA the real archive's) -- AB-REFUSED, keys
  erased (4 before, 0 after), halted, no second report, no HTTP (`attest/checks/refusals/`).  The
  other refusals and the COM1 replay of `20261223` were not repeated against this builder: since
  then `lib/bare-build-host.lisp` changed only in its build step (`%AB-RUN-BUILD` now goes through
  the tree's compiler and makes `/bin/chmod` a no-op); the checks before the build, the report
  requests, the key erase, the serial port and the server are the same code.
- The 257d1314 check above.
- DDC of the builder: SBCL, CCL, ABCL (step 3).

Guest: 1 vCPU EPYC-Milan, 2688 MB, policy `0x30000`, VMPL 0, under QEMU 11.1.3 with our stage 0.
Design: modus `docs/attested-release.md` and `docs/snp-stage0.md`.

- Checked again separately before publishing: the COM1 replay against this builder (the forging
  form, the builder's own report function, ^C and `(+ 1 2)` every 3 s for the guest's whole life and a
  minute past its halt, 70 sends; nothing evaluated, no forged report, the PSP asked once for the
  manifest, keys 4 copies before the erase and 0 after); `attest/verify.sh` PASS with `sev-snp-measure`;
  and `modus-linux-x64` rebuilt by plain SBCL from a clean git checkout of `8ca1cbc9`: `3ce8ab4e...`,
  identical.
- Gate on `8ca1cbc9` (the merge into main): 31 builds, ANSI 21944/21944, DDC x64/aarch64/riscv32 PASS.

## Source

`attest/repos.txt`: the repositories in the archive, each at the commit named.
