@echo off
title RISC-V Processor - GitHub Commit
color 0B

echo ==========================================
echo       RISC-V PROCESSOR GITHUB UPLOADER
echo ==========================================
echo.

:: Check Git installation
git --version >nul 2>&1
if errorlevel 1 (
    echo ERROR: Git is not installed.
    echo Install Git from https://git-scm.com/
    pause
    exit /b 1
)

:: Move to the batch file's directory
cd /d "%~dp0"

:: Initialize repository if necessary
if not exist ".git" (
    git init
    if errorlevel 1 goto error
)

:: Configure branch
git branch -M main
if errorlevel 1 goto error

:: Add all extracted project files
git add -A
if errorlevel 1 goto error

:: Commit only if staged changes exist
git diff --cached --quiet
if not errorlevel 1 (
    echo No new changes to commit.
    goto push
)

git commit -m "Add RV32I RISC-V Processor"
if errorlevel 1 goto error

:push
:: Add GitHub remote if missing
git remote get-url origin >nul 2>&1
if errorlevel 1 (
    echo.
    set /p REPO=Enter your GitHub repository URL: 
    git remote add origin "%REPO%"
    if errorlevel 1 goto error
)

:: Push to GitHub
echo.
echo Uploading project to GitHub...
git push -u origin main
if errorlevel 1 goto error

echo.
echo ==========================================
echo SUCCESS: PROJECT PUSHED TO GITHUB!
echo ==========================================
pause
exit /b 0

:error
echo.
echo ERROR: Git operation failed.
echo Check your repository URL, permissions and authentication.
pause
exit /b 1
