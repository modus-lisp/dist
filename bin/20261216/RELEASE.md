# modus release 2026-12-16: the first attested release

> **WITHDRAWN 2026-12-23: these attestations prove nothing about what was built.**
> The builder used for this release finished its round by dropping into a Lisp REPL on its serial
> port, and the serial port belongs to the host.  Anyone able to launch a guest on the attesting
> CPU (chip_id in `attest/CHIP_ID`, the EPYC 7C13 that signed every report here) and type at that
> port can run `(snp-attestation-report <any 64 bytes>)` and get a report, signed by the CPU under
> this builder's measurement, over any REPORT_DATA they like.  So a report that passes
> `attest/verify.sh` shows only that this builder ran on that CPU, not which manifest it produced.
> Every report under these measurements, past or future, could have been made that way by whoever
> had access to that CPU, the host's administrator included.  We did it: `../20261222/attest/forged-report.bin`
> is a report from the published `20261222` linux-x64 builder over 64 bytes of `0x42`, and it
> passes the signature, chain, measurement and chip_id checks.
>
> The programs are withdrawn.  Their bytes were byte-identical to SBCL's build of the source commit
> below, which does not depend on the attestation, so a copy you already have and that matches
> `SHA256SUMS` is the program built from that source; but use [`20261224`](../20261224/), built by
> a builder with no REPL that asks the CPU for exactly two reports and then erases its keys.
> `attest/` stays as the record.

> **Threads are broken in this release's two arm64 programs.**  `modus-linux-arm64` and
> `modus-macos-arm64` usually crash or hang when a program starts a thread.  Use
> [`20261222`](../20261222/) instead; it fixes this and is attested the same way.  The x86-64
> programs, the web image and the zip's Linux and Windows programs are not affected.

Source: `modus-lisp/modus` commit `c398bd4f736e0dc36af13085f2d9dd49e95a0dc9`.  Build ID `205097940` (`$((16#c398bd4))`).

Each of the eight programs below was built inside an AMD SEV-SNP confidential VM, by a bare-metal
modus with no operating system under it, and comes with a report signed by the CPU.  The report
says which builder ran, on which source, and what it made.

| file | built by | environment |
|---|---|---|
| `modus-linux-x64` | `mvm/build-generic-cli.lisp` | |
| `modus-windows-x64.exe` | `mvm/build-win64-cli.lisp` | |
| `modus-macos-arm64` | vessel's `host/build/build-macos-cli.lisp` | |
| `modus-linux-arm64` (new) | `mvm/build-aarch64-cli.lisp` | |
| `modus.mvmw` (new: the web image) | `mvm/build-web.lisp` | `MODUS_NO_JIT=1` |
| `modus-builder-linux-x64` | `mvm/build-generic-cli.lisp` | `MODUS_BUILDER=1 MODUS_NARROW_STRINGS=1` |
| `modus-builder-windows-x64.exe` | `mvm/build-win64-cli.lisp` | `MODUS_BUILDER=1 MODUS_NARROW_STRINGS=1` |
| `modus-kiln-windows-x64.exe` | `mvm/build-kiln-windows.lisp` | `MODUS_BUILDER=1 MODUS_NARROW_STRINGS=1` |

`modus-20261216.zip` is not attested itself.  It holds three of the programs above, launchers, and
the source tree below, and anyone can make the same bytes:
`sbcl --script scripts/make-release-zip.lisp --release 20261216 --tree TREE/ --bin BIN/`
(SBCL and `modus-linux-x64` both did).

## Check it

**1. The signatures** (a minute).  With a checkout of modus at the commit above:

```sh
attest/verify.sh path/to/modus
```

For every program: its hash is the one in `manifest.txt`; the report's REPORT_DATA is the
manifest's SHA-512; its MEASUREMENT is the expected one; and it is signed by a key that chains to
the root certificate fetched from AMD.  With `sev-snp-measure` installed, it also computes each
measurement from `stage0.rom`.

**2. The measurement means this builder and this source** (about 5 minutes).

```sh
attest/rebuild-roms.sh WORKSPACE WORK     # checkouts at the commits listed below
```

The firmware, stage 0, holds the SHA-256 of the one blob it will run: a small entry shim, the
builder (`attest/modus-uefi-builder.efi`) and the archive of sources.  This remakes all eight
ROMs from public source and compares them.

**3. The builder is what its source says** (about 20 minutes).

```sh
SOURCE_COMMIT=c398bd4f736e0dc36af13085f2d9dd49e95a0dc9 \
EXPECT=a31365c4d245b675978e0d1fd3c0222df4775d83f625d716f238aba5703edf43 \
  scripts/ddc-builder.sh WORK             # modus at commit fb9dcff8 (see below)
```

Diverse double-compiling: SBCL 2.2.9, CCL 1.12.2 and ABCL 1.9.2 each compile the builder, and all
three give this release's 44,584,448 bytes.  They also give the same stage-0 ROMs and entry shim;
GNU `as` and LLVM assemble the ROMs to the same bytes again.  The script was written after the
release commit: `fb9dcff8` is that commit plus build-host files, scripts and docs, with the
image's source untouched.

**4. Without trusting AMD at all.**  Every program is also byte-identical to SBCL's build of the
same commit (`sbcl --dynamic-space-size 16384 --script SCRIPT`, with the environment above plus
`MODUS_SOURCE_COMMIT=c398bd4f736e0dc36af13085f2d9dd49e95a0dc9 MODUS_BUILD_ID=205097940 MODUS_FASL=0`
and the script's output variable, named in `manifest.txt`).

## What it does not say

- It does not say the source is free of bugs or malice.  It says these programs are this source.
- The builder runs on AMD's firmware and silicon; steps 1 and 2 trust them.
- All eight reports carry one chip_id (`attest/CHIP_ID`), an EPYC 7C13 in a two-socket machine.
  It names the chip that signed, not which socket ran the guest.
- The macOS program was made around a Darwin image compiled in the same guest; that image is not
  shipped, and has no line of its own in the manifest.
- The macOS program's structure and signature were checked on Linux (`check-macho.py`); it has not
  been run on a Mac.  The Windows programs were run under Wine, not on Windows.

Guest: 1 vCPU EPYC-Milan, 2.5 GB, policy `0x30000` (no debugging, no migration agent), VMPL 0,
under QEMU 11.1.3.  Design: modus `docs/snp-stage0.md` and `docs/attested-release.md`.

## New since `20261207`

- The attested build itself, with our own 64 KB launch firmware and no UEFI in the path.
- `modus-linux-arm64` and the web image join the release.
- Code generation fixes on x86-64 (operands read or stored from the wrong register in some
  `aref`, `setcar` and `aset` shapes) and in the interpreter's word arithmetic.
- Stricter keyword checking, as SBCL: a bad keyword list to `open`, `close`, `make-hash-table`,
  `make-pathname` and others is a `program-error`.
- `(gc)` from CL-USER; 5000 nested special bindings; faster reading, CLOS accessors and channels.
- `handler-case` and `throw` inside the runtime no longer catch what was meant for the caller.

## Tested

- `modus-linux-x64`, this file: the upstream ansi-test suite, 21,944 of 21,944 (`scripts/ansi-sweep.sh`).
- `modus-windows-x64.exe`: `test/win64/run-wine.sh`, 19 of 19.  Both other Windows programs start
  and evaluate under Wine.
- `modus-linux-arm64` under qemu-user, `modus-builder-linux-x64`, and `modus.mvmw` under Node
  evaluate.
- `test/run-release-zip.sh` on the zip: PASS.
- `attest/verify.sh` PASSes, and fails a truncated program, another target's report, an edited
  manifest and a wrong chip_id.

## Source tree

Every modus-lisp repository but dist, each a `git archive` of the commit named:

```
.github c603a97a2881ef6c72c11011106d625e707b7888
apothecary 4f2a6fcbb67e3aa197582e8c563f1b9fc21bb08a
beacon d91395bf36c30835e33e5349c7013763c70e7592
bobbin 67180e66f1dbd2d85f429ca6288e616193da82a1
brotli-pure b9d90dce23b345e3155fecdc3fd2d688c1e891f1
cabinet cdf844529f0f6127256d20822b6db05ba9ed3541
cairn b2f7d27f7586be6cd78fb3e55d2abd1dc98d8c4b
cassette a284a12250dabb3f8ab0f6c28ff8c9238d37de29
chirp 09035dfaa8587718cb7b12cf8357958add296c41
chord 767e8a913b041e3af7d4724792b46bbf3a2a7026
cl-consensus 2f0fede5d28d31435f1e364e29a1de985dfd6348
cl-deposits 3d6beb72a5013bd20a2cf68c169ad4ce4f2b5147
cl-fips 2b213d071118c74cb9d4d675367f5bd845a3c278
cl-frpc 0552ce6e5faadb3a71c58b355928f5e33d261d66
cl-marmot c06064900a622dd64a32c3f339cedd5e538718ec
cl-nostr ef17e8dc34de255e74662115a9aa5d73b0c58639
cl-payments bf5ba8d9c627c231e72077e833e8ecf354504d07
cl-sev-snp 81d3ce963771a0865ec6f41fe2b3d335090f98f4
cl-smb 6f53fa28cb8b5b2f7606f7a3b88458bd8f8d0478
cl-tor 04ad4d409a15ccd79345722c1e0749966d8dada0
cl-transport 19394b9ca11c128812ab45631c9e82eec31117b9
comb 4e4617b9e58c470c97972dcb807f5f05ace5a3ee
conch f3f96fed4d71f15312e5e382737e01f3cc88d02e
cram b5715949a63c2f630a64212450c455a71b4b7fd8
emissary b644db5ddabfb38b81020ba6d0b20b7aee196a16
ex-nihilo efb8027855962b8746c2938ebd243f4d04abf167
folio f1f881cabeee0cbcf56462df3325577347cab8b0
fs-apple c8e03f0e597657cf20c5750566e23486fc6f3c40
fs-ext4 60331fc80f160ac045e58866b39905c6f6aec0df
fs-fat e934e81a0d707790409d3e81be238e4f13402feb
gesso a8d3c1fb0148f51ca2c2885463aca35556ad8d7d
glass b26deb3f54b96e8b7e2015ceabb75023ae066af4
glass-mcclim d02c92fbf7b3eb832909bcc7a1c02d429e1eab2e
glass-sdl 5dc7f064feb5ee95046c6d5dfbf0ffd822dafac2
glass-webrtc 2e5cbd98c298feb16294398d2f56374b8e561b7c
illatio ac0a9f99c68459506b8749f87325e2594a816611
json-simple d0c93e8b5c6d391c3588a5e815d07c4c0b4102a7
kiln 23d2d5cbdef46cbeb92e059144993c911ac23d5b
loom 81d9874ffe0b68941f829171c181e8d0d056238d
mill fc68d84c3e37cf35efbced92f28d9f898893d561
modus c398bd4f736e0dc36af13085f2d9dd49e95a0dc9
modus-lisp.github.io 41b7b583fbd9b825f0f69939f530b323dae252cb
natrium d0b1b4c8cc7b2c5779c0b299efb15ddbfbe1901b
operandi f131a41ace683988127b77a8a5447d283a9f145f
operandi-gui 81bf5eb30f559d446226524fb5adcf58a1ef100c
pagetree 59c328b7c585bf7c26098ddde095afb2415766b2
pigment b15579186128ee3c7343279aca5475cdef10d037
png-pure 2b0bb2df14042045eef215ae0c5b3af804ae8bf0
quill 32fcea64e40f5f5ff487d9a1d4f54a8257b48e1d
reed fab5a534adc47de918084b62dce0ef492a514303
reel e3c5509f424197429076b0e1222d3e381ec6b462
scribe c3483303a2a12b08dfa91a4cf52011065cab99e0
seal cee7d39c0d9c016731a1d6f5c70d933e8e1b6aff
secp256k1-fast fe4946dff36990bdf9f3c2ce19388524cdb90b71
shuttle a8971af9352d0693c3af128389fd48a12492d9df
skep 8eda72b155bb2065f5d1d5707d734cff147baa55
spool 37c303da5d8f86087bb2dee17fc99bf385b52afb
sqlite-pure 7f01a45fdceba7f67205c74ac64ab0a5cfc1209d
stage 0816cb7df26ff9a965170627a80a2f6cdb85e64c
stave 765917553c158950983adf3059c22c8cb21dbb67
stencil 41b112ce191a01a18e4c547d3404ffb1e7472fc5
trellis 8f0e6ec0ad604faa04b0e4d464e496f2ce0a20e1
vessel decd23c834603f249ec5f1e2412042ffe758ca43
warp 92b31bd75990694aaab82d03ca02b78a3069fb8e
warren 761843c54440462beedc6d8339f95e57d5455a9e
wax 29877d869317e7a240d4cda070c37d72295ef766
webp-pure ccdd7df6b90efb3a550685c4c720e97805c9fda5
webrtc-data 8f17d3bd3e7cb0538a0b827fe88b2a05b8bb37c3
webrtc-media 99ad3d260f08b33a7940e7f0945f6eff5d55e3bc
weft b5c4b0c4062918dd4641cf92db8b2e335bff91ae
witness 16272a4c659533686a8ec86b7b153ea85e6b1a85
zstd-pure ce872bae94d8371ca78df858fb97e7db564afa57
```
