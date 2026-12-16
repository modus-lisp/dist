#!/bin/bash
# rebuild-roms.sh WORKSPACE WORK -- remake every stage0.rom here from public source, and compare.
#
# A ROM holds the SHA-256 of the one blob it will run: entry shim + builder + inputs archive.  So
# an equal ROM means the attested guest ran exactly this builder on exactly these sources.
# WORKSPACE holds clean checkouts of modus-lisp repositories side by side, at RELEASE.md's
# commits: modus vessel kiln cairn seal conch cram natrium cl-transport.
# Needs python3, sbcl, GNU as, objcopy and llvm-mc.  About 5 minutes the first time.
set -u
WS=$(cd "${1:?usage: rebuild-roms.sh WORKSPACE WORK}" && pwd) || exit 2
W=${2:?usage: rebuild-roms.sh WORKSPACE WORK}; mkdir -p "$W"; W=$(cd "$W" && pwd)
A=$(cd "$(dirname "$0")" && pwd); cd "$WS/modus" || exit 2
export SNP_STAGE0_CACHE=${SNP_STAGE0_CACHE:-$W/cache}
PIN="--env MODUS_SOURCE_COMMIT=c398bd4f736e0dc36af13085f2d9dd49e95a0dc9 --env MODUS_BUILD_ID=205097940"
NET="--ip 10.0.2.15 --gw 10.0.2.2 --port 8000"
BLD="--env MODUS_BUILDER=1 --env MODUS_NARROW_STRINGS=1"
fail=0
rom() { # TARGET SCRIPT OUTPUT OUT-VAR [more arguments]
  local t=$1 s=$2 o=$3 v=$4; shift 4
  python3 scripts/make-builder-input.py "$W/$t.tar" --script $s --output $o --out-var $v $PIN "$@" $NET > "$W/$t.log" 2>&1 \
    && sh scripts/snp-stage0-builder.sh "$A/modus-uefi-builder.efi" "$W/$t.tar" "$W/$t.blob" >> "$W/$t.log" 2>&1 \
    && sh scripts/snp-stage0.sh "$W/$t.blob" "$W/$t.rom" >> "$W/$t.log" 2>&1 \
    && cmp "$W/$t.rom" "$A/$t/stage0.rom" && echo "ok   $t" || { echo "FAIL $t ($W/$t.log)"; fail=1; }
  rm -f "$W/$t.blob"
}
CLI=mvm/build-generic-cli.lisp; WIN=mvm/build-win64-cli.lisp
rom linux-x64           $CLI modus-linux-x64 MODUS_CLI_OUT
rom windows-x64         $WIN modus-windows-x64.exe MODUS_WIN64_OUT
rom linux-arm64         mvm/build-aarch64-cli.lisp modus-linux-arm64 MODUS_CLI_OUT
rom web                 mvm/build-web.lisp modus.mvmw MODUS_WEB_OUT --env MODUS_NO_JIT=1
rom builder-linux-x64   $CLI modus-builder-linux-x64 MODUS_CLI_OUT $BLD
rom builder-windows-x64 $WIN modus-builder-windows-x64.exe MODUS_WIN64_OUT $BLD
rom macos-arm64         ../vessel/host/build/build-macos-cli.lisp modus-macos-arm64 MODUS_MACOS_OUT \
                        --repo vessel=../vessel --repo natrium=../natrium
rom kiln-windows-x64    mvm/build-kiln-windows.lisp modus-kiln-windows-x64.exe MODUS_KILN_OUT $BLD \
                        --repo kiln=../kiln --repo cairn=../cairn --repo seal=../seal --repo conch=../conch \
                        --repo cram=../cram --repo natrium=../natrium --repo cl-transport=../cl-transport \
                        --also scripts/ape-segments.lisp
[ $fail = 0 ] && echo PASS || { echo FAIL; exit 1; }
