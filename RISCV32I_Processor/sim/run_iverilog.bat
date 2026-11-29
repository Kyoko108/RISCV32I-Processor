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

echo [1/4] Compiling smoke test...
iverilog -g2012 -Wall -o build\smoke rtl\riscv_core.v tb\tb_riscv_core.v
if errorlevel 1 goto failed

echo [2/4] Running smoke test...
vvp build\smoke
if errorlevel 1 goto failed

echo.
echo [3/4] Compiling directed RV32I regression...
iverilog -g2012 -Wall -o build\regression rtl\riscv_core.v tb\tb_rv32i_regression.v
if errorlevel 1 goto failed

echo [4/4] Running directed RV32I regression...
vvp build\regression
if errorlevel 1 goto failed

echo.
echo ==========================================
echo TEST RUN FINISHED
echo Check the PASS/FAIL result above.
echo Waveforms: riscv_core.vcd and rv32i_regression.vcd
echo ==========================================
pause
exit /b 0

:failed
echo.
echo TEST FAILED. Read the compiler or simulation error above.
pause
exit /b 1
