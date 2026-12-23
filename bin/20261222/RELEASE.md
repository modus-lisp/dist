# modus release 2026-12-22: threads on arm64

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
> `SHA256SUMS` is the program built from that source; but use [`20261223`](../20261223/), built by
> a builder with no REPL that asks the CPU for exactly two reports and then erases its keys.
> `attest/` stays as the record.

Source: `modus-lisp/modus` commit `257d131433b8d4df33dd768d5c6950f6c218c263`.  Build ID `39309617` (`$((16#257d131))`).

This release replaces [`20261216`](../20261216/) for the two arm64 programs: in `20261216`,
`modus-linux-arm64` and `modus-macos-arm64` usually crash or hang when a program starts a thread
(on a Raspberry Pi 5, `(sb-thread:make-thread ...)` came back 2 times in 6).  A new thread ran its
first Lisp on its parent's per-thread data and overwrote the parent's argument count.  The
x86-64 programs were not affected.

Like `20261216`, each of the eight programs below was built inside an AMD SEV-SNP confidential VM,
by a bare-metal modus with no operating system under it, and comes with a report signed by the CPU.
The report says which builder ran, on which source, and what it made.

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

`modus-20261222.zip` is not attested itself.  It holds three of the programs above, launchers, and
the source tree below, and anyone can make the same bytes:
`sbcl --script scripts/make-release-zip.lisp --release 20261222 --tree TREE/ --bin BIN/`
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
SOURCE_COMMIT=257d131433b8d4df33dd768d5c6950f6c218c263 \
EXPECT=6d7f995ceb49743de0292aee8b4f249954547c7c6ca6d05b93612614ab8a8ad6 \
  scripts/ddc-builder.sh WORK             # modus at the commit above, vessel beside it
```

Diverse double-compiling: SBCL 2.2.9, CCL 1.12.2 and ABCL 1.9.2 each compile the builder, and all
three give this release's 46,332,416 bytes.  They also give the same entry shim, and the same eight stage-0 ROMs
as `attest/*/stage0.rom`.

**4. Without trusting AMD at all.**  Every program is also byte-identical to SBCL's build of the
same commit (`sbcl --dynamic-space-size 16384 --script SCRIPT`, with the environment above plus
`MODUS_SOURCE_COMMIT=257d131433b8d4df33dd768d5c6950f6c218c263 MODUS_BUILD_ID=39309617 MODUS_FASL=0`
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


Guest: 1 vCPU EPYC-Milan, 2.5 GB, policy `0x30000` (no debugging, no migration agent), VMPL 0,
under QEMU 11.1.3.  Design: modus `docs/snp-stage0.md` and `docs/attested-release.md`.

## New since `20261216`

- **arm64 threads**: a new thread takes its own per-thread data before it runs any Lisp
  (`mvm/translate-aarch64.lisp`).  The release gate now starts threads on arm64 too.
- **The macOS wrapper**: where macOS refuses executable memory, the retry drops `MAP_JIT`, and the
  JIT arena's data part is replaced in one `mmap` (vessel `a5efc40`).
- x86-64 code generation: about twenty instruction shapes that read or overwrote a live register
  (checked arithmetic, `sap-ref`/`sap-set`, float conversion and comparison, `ldb` of 32 bits or
  more, `atomic-xchg`, `u8-set`, array element addressing).
- Threads: `terminate-thread`, a thread table that grows, `*debugger-hook*` for unhandled errors.
- CL and libraries: `call-next-method` with changed arguments, `defun` inside `flet`/`labels` and
  `let` closing over them, `&body` patterns, Gray streams for `read` and `listen`, more of UIOP,
  ASDF and CLOS introspection (enough for Lem), and fdlibm's argument reduction for `sin`/`cos`/`tan`.
- The 32-bit native tiers (arm32, ppc), the bare x64 desk and the UEFI loader, which these
  programs do not include.

## Tested

- `modus-linux-x64`, this file: the upstream ansi-test suite, 21,944 of 21,944 (`scripts/ansi-sweep.sh`).
- `modus-linux-arm64`, this file, on a Raspberry Pi 5: a thread started 30 times in 30.  A build of
  the same source passed `test/hosted-sb-thread.lisp`, `hosted-channel`, `hosted-dynbind`,
  `hosted-stw`, `main-dynb-gc` and `thread-bindings` 3 runs in 3 (the same source without the fix: 1 in 18).
- `modus-macos-arm64`, this file, on a Mac (macOS 26.6.2): a thread started 20 times in 20; the
  JIT; `hosted-channel` 61 of 61, `hosted-sb-thread` 44 of 44, `thread-bindings` exits 0.
- `modus-windows-x64.exe`: `test/win64/run-wine.sh`, 19 of 19.  Both other Windows programs start
  and evaluate under Wine.
- `modus-builder-linux-x64` evaluates.
- `test/run-release-zip.sh` on the zip: PASS.
- `attest/verify.sh` PASSes, and fails a truncated program, another target's report, an edited
  manifest and a wrong chip_id.  `attest/rebuild-roms.sh` remakes all eight ROMs.

## What it does not say

- It does not say the source is free of bugs or malice.  It says these programs are this source.
- The builder runs on AMD's firmware and silicon; steps 1 and 2 trust them.
- All eight reports carry one chip_id (`attest/CHIP_ID`), an EPYC 7C13 in a two-socket machine.
  It names the chip that signed, not which socket ran the guest.
- The macOS program was made around a Darwin image compiled in the same guest; that image is not
  shipped, and has no line of its own in the manifest.
- The Windows programs were run under Wine, not on Windows.
- On macOS a program's own dynamic bindings on the main thread are still stored in the global value
  while threads run (`thread-bindings` ends `(:GLOBAL :GLOBAL-Y 0)` there, `(:INNER :INNER-Y 0)` on
  Linux).

## Source tree

Every public modus-lisp repository but dist, each a `git archive` of the commit named:

```
.github c603a97a2881ef6c72c11011106d625e707b7888
apothecary 4f2a6fcbb67e3aa197582e8c563f1b9fc21bb08a
beacon feec551c6ea4950705dfa825b15179989d90cecb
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
cl-nostr e451b33714a6158777ed476325332d45a3272fbd
cl-payments bf5ba8d9c627c231e72077e833e8ecf354504d07
cl-sev-snp a17c5db659aaf64d4880cf034651f69436f3a936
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
fs-fat 7a6a75bbc9fd2290b4163f0148dfef40dc6f5d2d
gesso a8d3c1fb0148f51ca2c2885463aca35556ad8d7d
glass 8937fcda79fb3badaa88734ab178410b170f971c
glass-apps 9151946b6bd63dc3b839c25f50a1e9925e93555b
glass-mcclim d02c92fbf7b3eb832909bcc7a1c02d429e1eab2e
glass-sdl 5dc7f064feb5ee95046c6d5dfbf0ffd822dafac2
glass-webrtc 3429e0159c3ced5de33759013ad66d49b8fb4ea8
illatio ac0a9f99c68459506b8749f87325e2594a816611
json-simple d0c93e8b5c6d391c3588a5e815d07c4c0b4102a7
kiln be827e65bb23f8bf0ea2733c11245761677e4d3b
loom 8d76433dff50eb26c03adfc202e3889ebd0dc3fb
mill fc68d84c3e37cf35efbced92f28d9f898893d561
modus 257d131433b8d4df33dd768d5c6950f6c218c263
modus-lisp.github.io 6e21df30fb321fd365328b95fc7f090908aeeded
modus-swank fc38db545a310683b7b5ff1d7f4963bd2eb44c11
natrium d9776f98c7b807f82ad324cc507e92c5c457c45c
operandi f131a41ace683988127b77a8a5447d283a9f145f
operandi-gui 81bf5eb30f559d446226524fb5adcf58a1ef100c
pagetree 59c328b7c585bf7c26098ddde095afb2415766b2
pigment b15579186128ee3c7343279aca5475cdef10d037
png-pure 2b0bb2df14042045eef215ae0c5b3af804ae8bf0
quill 32fcea64e40f5f5ff487d9a1d4f54a8257b48e1d
reed fab5a534adc47de918084b62dce0ef492a514303
reel e3c5509f424197429076b0e1222d3e381ec6b462
scribe c3483303a2a12b08dfa91a4cf52011065cab99e0
seal fc004a7ab7321e742f4c8edfb1e990a8c14f1c56
secp256k1-fast fe4946dff36990bdf9f3c2ce19388524cdb90b71
shuttle a8971af9352d0693c3af128389fd48a12492d9df
skep 8eda72b155bb2065f5d1d5707d734cff147baa55
snpfw 5e869d9d60e758886aa894c14dcc4fd193f90667
spool 37c303da5d8f86087bb2dee17fc99bf385b52afb
sqlite-pure 7f01a45fdceba7f67205c74ac64ab0a5cfc1209d
stage 0816cb7df26ff9a965170627a80a2f6cdb85e64c
stave 765917553c158950983adf3059c22c8cb21dbb67
stencil 41b112ce191a01a18e4c547d3404ffb1e7472fc5
trellis 8f0e6ec0ad604faa04b0e4d464e496f2ce0a20e1
vessel a5efc407beadda21b0f7fa67547c1190d00c088c
warp 1fe7db427e0c11cb3c804f4f351dff157b5a6d85
warren 17e4d581fa54a356eca5867c6dbbd99d014bf937
wax 29877d869317e7a240d4cda070c37d72295ef766
webp-pure ccdd7df6b90efb3a550685c4c720e97805c9fda5
webrtc-data 8f17d3bd3e7cb0538a0b827fe88b2a05b8bb37c3
webrtc-media 99ad3d260f08b33a7940e7f0945f6eff5d55e3bc
weft b5c4b0c4062918dd4641cf92db8b2e335bff91ae
witness 16272a4c659533686a8ec86b7b153ea85e6b1a85
zstd-pure ce872bae94d8371ca78df858fb97e7db564afa57
```
