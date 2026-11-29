@echo off
setlocal
title RISC-V Processor - GitHub Commit
color 0B

echo ==========================================
echo       RISC-V PROCESSOR GITHUB UPLOADER
echo ==========================================
echo.

cd /d "%~dp0"

git --version >nul 2>&1
if errorlevel 1 (
    echo ERROR: Git is not installed or not in PATH.
    pause
    exit /b 1
)

echo This will configure the commit identity ONLY for this project.
echo Use the name and email you want displayed on GitHub commits.
echo You can find your GitHub email in GitHub Settings ^> Emails.
echo.
set /p "GIT_NAME=Enter your commit author name: "
if "%GIT_NAME%"=="" (
    echo ERROR: Name cannot be blank.
    goto error
)
set /p "GIT_EMAIL=Enter your GitHub commit email: "
if "%GIT_EMAIL%"=="" (
    echo ERROR: Email cannot be blank.
    goto error
)

git config user.name "%GIT_NAME%"
if errorlevel 1 goto error
git config user.email "%GIT_EMAIL%"
if errorlevel 1 goto error

if not exist ".git" (
    git init
    if errorlevel 1 goto error
)

git branch -M main
if errorlevel 1 goto error

git add -A
if errorlevel 1 goto error

git diff --cached --quiet
if not errorlevel 1 (
    echo No new changes to commit.
) else (
    git commit -m "Add RV32I RISC-V Processor"
    if errorlevel 1 goto error
)

git remote get-url origin >nul 2>&1
if errorlevel 1 (
    git remote add origin "https://github.com/Kyoko108/RISCV32I-Processor.git"
) else (
    git remote set-url origin "https://github.com/Kyoko108/RISCV32I-Processor.git"
)
if errorlevel 1 goto error

echo.
echo Pushing project to:
echo https://github.com/Kyoko108/RISCV32I-Processor
echo.
git push -u origin main
if errorlevel 1 goto error

echo.
echo ==========================================
echo SUCCESS: PROJECT PUSHED TO GITHUB!
echo ==========================================
echo Repository: https://github.com/Kyoko108/RISCV32I-Processor
pause
exit /b 0

:error
echo.
echo ERROR: A Git operation failed.
echo Review the message above. Your files have not been intentionally deleted.
echo If push was rejected because the remote has existing commits, do not force-push.
pause
exit /b 1
