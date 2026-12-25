#!/bin/sh
# Runs tb.v with Icarus Verilog on rtl/verilog and prints how long each port holds CLK low.
set -e
here=$(cd "$(dirname "$0")" && pwd)
rtl=$here/../../../rtl/verilog
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
iverilog -g2005 -I"$rtl" -o "$work/tb.vvp" -s tb "$here/tb.v" "$rtl/ps2_top.v" "$rtl/ps2_wb_if.v" \
    "$rtl/ps2_io_ctrl.v" "$rtl/ps2_keyboard.v" "$rtl/ps2_mouse.v" "$rtl/ps2_translation_table.v"
vvp -n "$work/tb.vvp" | grep CLK
