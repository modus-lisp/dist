#!/bin/sh
# verify.sh MODUS -- check this release's attestations.  MODUS is a checkout of
# https://github.com/modus-lisp/modus (for test/snp/verify-report.py).  Run it from anywhere.
# Needs sha256sum, sha512sum, curl, python3 with `cryptography'; with sev-snp-measure installed
# it also works out each launch measurement from stage0.rom.
#
# For every artifact: its hash is the one in its manifest; the manifest says `result ok'; the
# report's REPORT_DATA is the manifest's SHA-512; its MEASUREMENT is the expected one; its
# chip_id is CHIP_ID; and it is signed by a key that chains to the root AMD serves today.
M=${1:?usage: verify.sh MODUS}; M=$(cd "$M" && pwd) || exit 2
cd "$(dirname "$0")" || exit 2
T=$(mktemp -d) || exit 2; trap 'rm -rf "$T"' EXIT
curl -fsS --retry 5 -o "$T/amd.pem" https://kdsintf.amd.com/vcek/v1/Milan/cert_chain || { echo "cannot fetch AMD's certificates"; exit 2; }
command -v sev-snp-measure > /dev/null || echo "note: no sev-snp-measure here; trusting expected-measurement.hex"
fail=0; n=0
for d in */manifest.txt; do
  t=$(dirname "$d"); n=$((n + 1)); ok=1; bad() { echo "  $t: $*"; ok=0; }
  f=$(sed -n 's/^output \/out\/\([^ ]*\) .*/\1/p' "$d"); want=$(sed -n 's/^output .* sha256:\([0-9a-f]*\)$/\1/p' "$d")
  [ -n "$want" ] && [ "$(sha256sum < "../$f" | cut -c1-64)" = "$want" ] || bad "$f is not the file in the manifest"
  grep -qx 'result ok' "$d" || bad "the manifest does not say result ok"
  meas=$(cat "$t/expected-measurement.hex")
  if command -v sev-snp-measure > /dev/null; then
    [ "$(sev-snp-measure --mode snp --vcpus 1 --vcpu-type EPYC-Milan --ovmf "$t/stage0.rom")" = "$meas" ] \
      || bad "stage0.rom does not measure to expected-measurement.hex"
  fi
  python3 "$M/test/snp/verify-report.py" "$t/report.bin" --vcek vcek.pem --chain "$T/amd.pem" \
    --measurement "$meas" --report-data "$(sha512sum < "$d" | cut -c1-128)" --chip-id "$(cat CHIP_ID)" \
    > "$T/out" 2>&1 && grep -q '^VERDICT PASS' "$T/out" || { bad "the report"; sed 's/^/    /' "$T/out"; }
  [ $ok = 1 ] && echo "ok   $f" || { echo "FAIL $f"; fail=1; }
done
[ $n -gt 0 ] && [ $fail = 0 ] && echo "PASS: $n artifacts" || { echo FAIL; exit 1; }
