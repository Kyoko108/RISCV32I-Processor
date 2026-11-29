#!/usr/bin/env bash
set -e
cd "$(dirname "$0")/.."
mkdir -p build
iverilog -g2012 -Wall -o build/riscv_test rtl/riscv_core.v tb/tb_riscv_core.v
vvp build/riscv_test
