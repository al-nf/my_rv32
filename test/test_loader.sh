#!/bin/sh
set -eu

vvp=${VVP:-vvp}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM

printf '\n  00500093\r\nABCDef01\n' > "$tmp/valid.hex"
"$vvp" build/tb_imem +PROG="$tmp/valid.hex" +EXPECT0=00500093 +EXPECT1=abcdef01
printf '00500093' > "$tmp/single.hex"
"$vvp" build/tb_imem_single +PROG="$tmp/single.hex" +EXPECT0=00500093
: > "$tmp/empty.hex"
"$vvp" build/tb_imem_single +PROG="$tmp/empty.hex"

reject() {
    simulator=$1
    path=$2
    message=$3
    if "$vvp" "$simulator" +PROG="$path" > "$tmp/error.log" 2>&1; then
        echo "FAIL: accepted $path" >&2
        exit 1
    fi
    if ! grep -q "$message" "$tmp/error.log"; then
        cat "$tmp/error.log" >&2
        exit 1
    fi
}
for invalid in 123 0000000g 0000001300000013 '0000 0013' '@0000000' '// comment'; do
    printf '%s\n' "$invalid" > "$tmp/invalid.hex"
    reject build/tb_imem "$tmp/invalid.hex" 'expected an 8-digit'
done
reject build/tb_imem_single "$tmp/valid.hex" 'exceeds configured memory'
reject build/tb_imem "$tmp/missing.hex" 'cannot open'
reject build/tb_imem_zero "$tmp/empty.hex" 'SIZE must be positive'

# The synthesis ROM packer must preserve words and fill only unused entries.
awk -f scripts/pad_rom.awk "$tmp/valid.hex" > "$tmp/padded.hex"
awk 'NR == 1 && $0 != "00500093" { exit 1 }
     NR == 2 && $0 != "ABCDef01" { exit 1 }
     NR > 2 && $0 != "00000013" { exit 1 }
     END { if (NR != 1024) exit 1 }' "$tmp/padded.hex"
if awk -f scripts/pad_rom.awk "$tmp/invalid.hex" > "$tmp/padded.hex" 2> "$tmp/error.log"; then
    echo 'FAIL: ROM packer accepted invalid input' >&2
    exit 1
fi
awk 'BEGIN { for (i = 0; i < 1025; i++) print "00000013" }' > "$tmp/large.hex"
if awk -f scripts/pad_rom.awk "$tmp/large.hex" > "$tmp/padded.hex" 2> "$tmp/error.log"; then
    echo 'FAIL: ROM packer accepted oversized input' >&2
    exit 1
fi
echo '[program loader] PASS'
