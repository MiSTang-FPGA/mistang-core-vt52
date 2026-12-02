#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ -n ${TOOLS:-} ]]; then export PATH="$TOOLS/bin:$TOOLS/lib:$PATH"; fi
mkdir -p build
yosys -q -l build/synth.log -m slang -p 'read_slang --compat vcs --allow-use-before-declare --top vt52_top rtl/board/gowin_prims.v rtl/terminal/*.v rtl/*.sv rtl/hdmi/*.sv; synth_gowin -family gw2a -top vt52_top -json build/core.json'
nextpnr-himbaechel -q -l build/pnr.log --json build/core.json --write build/routed.json --device GW2AR-LV18QN88C8/I7 --vopt family=GW2A-18C --vopt cst=rtl/board/nano20k.cst --sdc rtl/board/clocks.sdc --pre-pack rtl/board/place.py
gowin_pack -d GW2A-18C --mspi_as_gpio --multiboot_address 0 -o build/vt52.fs build/routed.json
python3 tools/mkcore.py build/vt52.fs --id vt52 --name "DEC VT52" -o build/MiSTang/cores
