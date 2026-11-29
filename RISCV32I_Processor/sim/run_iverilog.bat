@echo off
setlocal
title RV32I Processor - Icarus Verilog Test
cd /d "%~dp0.."

echo ==========================================
echo       RV32I PROCESSOR TEST RUNNER
echo ==========================================
echo.

where iverilog >nul 2>&1
if errorlevel 1 (
    echo ERROR: Icarus Verilog was not found.
    echo Install Icarus Verilog and add its bin folder to PATH.
    echo Then reopen this window and run this file again.
    pause
    exit /b 1
)

where vvp >nul 2>&1
if errorlevel 1 (
    echo ERROR: vvp was not found. Check your Icarus Verilog installation.
    pause
    exit /b 1
)

if not exist build mkdir build

echo [1/2] Compiling processor and testbench...
iverilog -g2012 -Wall -o build\riscv_test rtl\riscv_core.v tb\tb_riscv_core.v
if errorlevel 1 goto failed

echo.
echo [2/2] Running testbench...
vvp build\riscv_test
if errorlevel 1 goto failed

echo.
echo ==========================================
echo TEST RUN FINISHED
echo Check the PASS/FAIL result above.
echo Waveform: riscv_core.vcd
echo ==========================================
pause
exit /b 0

:failed
echo.
echo TEST FAILED. Read the compiler or simulation error above.
pause
exit /b 1
