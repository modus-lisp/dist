# modus release 2026-12-07

Source: `modus-lisp/modus` commit `811b9fd16abe6393e8010965e1059ee0cc8dac63`.  Build ID `135379453` (`$((16#811b9fd))`).

New since `20261128`:

- **Windows from a fresh install, with no git or bash.**
  `modus-kiln-windows-x64.exe --kiln sync` and `--kiln windows` work on a new Windows
  Server 2022 with nothing else installed.  Four fixes make that so:
  - seal: TLS with the `:system` trust store asks Windows to fetch a root it does not
    have yet (a fresh install holds only a few, and fills the rest in on demand).
  - cl-transport and modus's sb-bsd-sockets shim: a non-blocking `connect` still under
    way on Windows (WSAEWOULDBLOCK) is "in progress", not an error.
  - `uiop:delete-directory-tree` takes a `C:/...` path as absolute.
  - kiln: `--kiln windows` clears old cores file by file, keeps its failure marker until
    the core is saved, and its errors print their message.
- **The REPL reads like SBCL's**: values print with `prin1` (`:A`, not `A`), errors as
  their report, `(exit)` and `(quit)` work in `CL-USER`, and a UTF-8 byte-order mark at
  the start of piped input is skipped.
- **`machine-type`, `machine-version`, `machine-instance`** describe the machine the
  image runs on (CPUID on x86, `MIDR_EL1` on AArch64), not the build machine.
- The builders are from current main, so `--kiln windows` can build it: the `20261128`
  builder rejects code that main has added since.
- Not in these binaries but on main: bare-metal boards for the Kindle Paperwhite 4,
  iPhone 3G (S5L8900), Nokia 105 (SC6531E) and Psion 5mx, and an arm32 native tier.

| file | built by | how |
|---|---|---|
| `modus-linux-x64` | compiled | `mvm/build-generic-cli.lisp` |
| `modus-windows-x64.exe` | compiled | `mvm/build-win64-cli.lisp` |
| `modus-builder-linux-x64` | compiled | `MODUS_BUILDER=1 MODUS_NARROW_STRINGS=1 mvm/build-generic-cli.lisp` |
| `modus-builder-windows-x64.exe` | compiled | `MODUS_BUILDER=1 MODUS_NARROW_STRINGS=1 mvm/build-win64-cli.lisp` |
| `modus-macos-arm64` | compiled | vessel's `host/build/build-macos-cli.lisp` around the Darwin image (below) |
| `modus-20261207.zip` | derived | `scripts/make-release-zip.lisp` from the three CLIs and the source tree below |
| `modus-kiln-windows-x64.exe` | derived | `kiln/boot/bundle.lisp modus-builder-windows-x64.exe OUT` over the source tree below |

One more file was compiled as a step and is not shipped on its own:

| file | sha256 | how |
|---|---|---|
| `modus-darwin-arm64.elf` (inside `modus-macos-arm64`) | `aca95c64d5f9af805245d44e50befb7d1fb63b12170f292e049c19b89fd7df46` | `MODUS_DARWIN=1 MODUS_CODE_BASE=7000010000 MODUS_CONV_DELTA=7040000000 MODUS_HEAP_BASE=7080000000 MODUS_JIT_ARENA_BASE=7100000000 mvm/build-aarch64-cli.lisp` |

Every compiled file was built twice, on two hosts, and the two are byte-identical:

1. SBCL (`sbcl --dynamic-space-size 16384 --script SCRIPT`);
2. `modus-builder-linux-x64` from step 1, on Linux.

This time there was no third build with the Windows builder under Wine.

Each with

```sh
MODUS_SOURCE_COMMIT=811b9fd16abe6393e8010965e1059ee0cc8dac63 MODUS_BUILD_ID=135379453 MODUS_FASL=0
MODUS_NATRIUM=<natrium at the commit below>      # the Mach-O's code signature (SHA-256)
```

and vessel `8551a19` for the Mach-O wrapper (the hosted CLIs need no vessel checkout).

The zip is the same bytes made by SBCL and by `modus-linux-x64`; `test/run-release-zip.sh`
passes on it.  The kiln exe is the same bytes made by SBCL and by `modus-builder-linux-x64`.
It holds 133 files: kiln's `boot/` files and `repos.lock`, and the `.asd` files,
`LICENSE` and `src/` of cairn, seal, conch, cram, natrium and cl-transport.

```sh
sbcl --script scripts/make-release-zip.lisp --release 20261207 --tree TREE/ --bin BIN/   # or modus-linux-x64 --script
cd TREE && sbcl --script kiln/boot/bundle.lisp modus-builder-windows-x64.exe modus-kiln-windows-x64.exe
```

Source tree (every modus-lisp repository but dist: 69, each a `git archive` of the commit
named):

```
.github c603a97a2881ef6c72c11011106d625e707b7888
beacon 95fcfbaebb592ae4ba13cf66ea7f2e3fbbc46cf4
bobbin bd70224d68fa7507abc614c3a80bd6c7e5dc7c4b
brotli-pure b9d90dce23b345e3155fecdc3fd2d688c1e891f1
cabinet cdf844529f0f6127256d20822b6db05ba9ed3541
cairn b2f7d27f7586be6cd78fb3e55d2abd1dc98d8c4b
cassette a284a12250dabb3f8ab0f6c28ff8c9238d37de29
chirp 09035dfaa8587718cb7b12cf8357958add296c41
chord 46bf525f3c4c5ad2e1082ce9bb5ab206c8844040
cl-consensus 2f0fede5d28d31435f1e364e29a1de985dfd6348
cl-deposits 3d6beb72a5013bd20a2cf68c169ad4ce4f2b5147
cl-fips 2b213d071118c74cb9d4d675367f5bd845a3c278
cl-frpc 0552ce6e5faadb3a71c58b355928f5e33d261d66
cl-marmot c06064900a622dd64a32c3f339cedd5e538718ec
cl-nostr 1d32427184ee1889ad9962125c8ca17c9eb3150e
cl-payments bf5ba8d9c627c231e72077e833e8ecf354504d07
cl-sev-snp 81d3ce963771a0865ec6f41fe2b3d335090f98f4
cl-smb 8864fe0cbe7010418e34f25daeb91a075be64a79
cl-tor 04ad4d409a15ccd79345722c1e0749966d8dada0
cl-transport 19394b9ca11c128812ab45631c9e82eec31117b9
comb 4e4617b9e58c470c97972dcb807f5f05ace5a3ee
conch f3f96fed4d71f15312e5e382737e01f3cc88d02e
cram fc76f58ce6cbcf17a9738af84ed2192c32ac68ee
emissary 351abd285015e5bba3548ad779ce5ed1952072b7
ex-nihilo efb8027855962b8746c2938ebd243f4d04abf167
folio f1f881cabeee0cbcf56462df3325577347cab8b0
fs-apple c8e03f0e597657cf20c5750566e23486fc6f3c40
fs-fat e934e81a0d707790409d3e81be238e4f13402feb
gesso 83b478cd2b8ac25baa90cf3c568d28d49a63a9d0
glass 593765b4faa62cdb271f238dc8ad6f5a6ff18153
glass-mcclim d02c92fbf7b3eb832909bcc7a1c02d429e1eab2e
glass-sdl 5dc7f064feb5ee95046c6d5dfbf0ffd822dafac2
glass-webrtc 48483596fef8bdbf6d6c7c3185e2a60b8b66a1a7
illatio ad70ce7f2b948fe4899148717f8f2e696ed75cfb
json-simple d0c93e8b5c6d391c3588a5e815d07c4c0b4102a7
kiln 4c956743ed02c92f08bbee7ba183153d9c61aed4
loom a8a42e7f9b62716c55215f8330565dac3b0710ae
mill fc68d84c3e37cf35efbced92f28d9f898893d561
modus 811b9fd16abe6393e8010965e1059ee0cc8dac63
modus-lisp.github.io ec19bac095aea0bd48262d17ccb14147869585df
natrium 82888a3e592fb69f5fe05aa7d9814f7d79971c6c
operandi f131a41ace683988127b77a8a5447d283a9f145f
operandi-gui 81bf5eb30f559d446226524fb5adcf58a1ef100c
pagetree 59c328b7c585bf7c26098ddde095afb2415766b2
pigment b15579186128ee3c7343279aca5475cdef10d037
png-pure 2b0bb2df14042045eef215ae0c5b3af804ae8bf0
quill 32fcea64e40f5f5ff487d9a1d4f54a8257b48e1d
reed fab5a534adc47de918084b62dce0ef492a514303
reel e3c5509f424197429076b0e1222d3e381ec6b462
scribe c3483303a2a12b08dfa91a4cf52011065cab99e0
seal bebd4c25a7cc6835dcecc7fe4143c22486853918
secp256k1-fast 021634d1cf18e485d4c0f389cc25432f03a3615a
shuttle a8971af9352d0693c3af128389fd48a12492d9df
skep 8eda72b155bb2065f5d1d5707d734cff147baa55
spool 37c303da5d8f86087bb2dee17fc99bf385b52afb
sqlite-pure 7f01a45fdceba7f67205c74ac64ab0a5cfc1209d
stave 765917553c158950983adf3059c22c8cb21dbb67
stencil 41b112ce191a01a18e4c547d3404ffb1e7472fc5
trellis 8f0e6ec0ad604faa04b0e4d464e496f2ce0a20e1
vessel 8551a19671c8271a4ede99d0f06d18ccd7fd6e4c
warp 92b31bd75990694aaab82d03ca02b78a3069fb8e
warren 24c2ffc632b531f663cdabefc42b00656b729741
wax 29877d869317e7a240d4cda070c37d72295ef766
webp-pure ccdd7df6b90efb3a550685c4c720e97805c9fda5
webrtc-data 8f17d3bd3e7cb0538a0b827fe88b2a05b8bb37c3
webrtc-media 99ad3d260f08b33a7940e7f0945f6eff5d55e3bc
weft b5c4b0c4062918dd4641cf92db8b2e335bff91ae
witness 16272a4c659533686a8ec86b7b153ea85e6b1a85
zstd-pure ce872bae94d8371ca78df858fb97e7db564afa57
```

Tested:

- Every compiled file: built by SBCL and by this release's Linux builder, byte-identical.
- `test/run-release-zip.sh` on the zip: PASS (layout, `repl.sh`, `desk.sh --help`).
- `modus-linux-x64`: a piped REPL session that starts with a byte-order mark gives `3`,
  `ERROR: The value 1 is not of type LIST.`, `:A`, and `(exit)` exits 0.
- Before this release, the fixes above were checked on a fresh Windows Server 2022 VM with no
  git or bash: `--kiln sync` cloned 54 repos, and `--kiln run cairn` and the REPL worked.
