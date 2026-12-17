#!/bin/sh
# Build Install.adf for Chapter 0: the tools AsmPro needs, fetched from Aminet.
# Nothing is shipped with the book; this script only automates the steps in Chapter 0.
#
#   sh tools/make-install-adf.sh [output.adf] [download-folder]
#
# Needs: curl, unzip, and xdftool (pip install amitools).
set -eu

OUT=${1:-Install.adf}
DL=${2:-aminet-downloads}
mkdir -p "$DL"

fetch() {  # fetch <aminet path> : download once, keep it in $DL
    f="$DL/$(basename "$1")"
    [ -s "$f" ] || curl -fL -o "$f" "https://aminet.net/$1"
}
fetch util/arc/lha.run
fetch util/libs/ReqToolsUsr.lha
fetch dev/asm/ASMPro1.22.lha
fetch dev/asm/AsmPro1.18src.zip

# The 1.18 package is a zip, which Workbench 3.1 can't open: take the 4 files we need here.
unzip -o -j -q "$DL/AsmPro1.18src.zip" \
    AsmPro/AsmPro.guide AsmPro/AsmPro.guide.info AsmPro/AsmPro.info AsmPro/RegsData \
    -d "$DL/asmpro118"

rm -f "$OUT"
xdftool "$OUT" create + format Install ffs \
    + write "$DL/lha.run" \
    + write "$DL/ReqToolsUsr.lha" \
    + write "$DL/ASMPro1.22.lha" \
    + write "$DL/asmpro118/AsmPro.guide" \
    + write "$DL/asmpro118/AsmPro.guide.info" \
    + write "$DL/asmpro118/AsmPro.info" \
    + write "$DL/asmpro118/RegsData"
xdftool "$OUT" list
echo "Built $OUT"
