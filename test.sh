#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ -n ${TOOLS:-} ]]; then export PATH="$TOOLS/bin:$PATH"; fi
mkdir -p build
iverilog -g2012 -s terminal_tb -o build/terminal.vvp sim/terminal_tb.sv rtl/terminal_screen.sv rtl/terminal/*.v
vvp build/terminal.vvp
