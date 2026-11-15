@echo off
setlocal EnableDelayedExpansion

:: -------------------------------------------------------------------------
:: Check for silent mode (called by MSI Custom Action or automated scripts)
:: -------------------------------------------------------------------------
set "SILENT_MODE=0"
if /i "%~1"=="--silent" set "SILENT_MODE=1"
if /i "%~1"=="/quiet" set "SILENT_MODE=1"
if /i "%~1"=="-s" set "SILENT_MODE=1"

if "%SILENT_MODE%"=="0" (
    title Secure Byte - Publisher Trust Certificate Setup
    echo ======================================================================
    echo   Secure Byte Cryptographic Technologies - Publisher Certificate Setup
    echo ======================================================================
    echo.
)

:: -------------------------------------------------------------------------
:: 1. Check if the certificate is ALREADY installed and trusted.
::    If already present in both Root and TrustedPublisher, SKIP immediately!
:: -------------------------------------------------------------------------
certutil -verifystore "Root" "Secure Byte Security Systems" >nul 2>&1
set "ROOT_PRESENT=%errorlevel%"

certutil -verifystore "TrustedPublisher" "Secure Byte Security Systems" >nul 2>&1
set "TP_PRESENT=%errorlevel%"

if "%ROOT_PRESENT%"=="0" (
    if "%TP_PRESENT%"=="0" (
        if "%SILENT_MODE%"=="0" (
            echo [SKIPPED] Publisher certificate "Secure Byte Security Systems" is
            echo           ALREADY installed and trusted in Windows LocalMachine stores.
            echo           No action required.
            echo ======================================================================
            echo.
            timeout /t 2 >nul 2>&1
        )
        exit /b 0
    )
)

:: -------------------------------------------------------------------------
:: 2. Check for Administrator Elevation (if not already elevated by MSI)
:: -------------------------------------------------------------------------
net session >nul 2>&1
if %errorlevel% neq 0 (
    if "%SILENT_MODE%"=="0" (
        echo [REQUESTING ADMIN PRIVILEGES]
        echo Administrator rights are required to install LocalMachine certificates.
        echo Prompting User Account Control elevation...
        powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process cmd -ArgumentList '/c \"\"%~f0\"\" %*' -Verb RunAs"
    )
    exit /b
)

:: -------------------------------------------------------------------------
:: 3. Locate Certificate File
:: -------------------------------------------------------------------------
set "CER_PATH=%~dp0SecureBytePublisher.cer"
if not exist "%CER_PATH%" (
    if exist "%~dp0..\certs\SecureBytePublisher.cer" set "CER_PATH=%~dp0..\certs\SecureBytePublisher.cer"
)
if not exist "%CER_PATH%" (
    if exist "%~dp0certs\SecureBytePublisher.cer" set "CER_PATH=%~dp0certs\SecureBytePublisher.cer"
)
if not exist "%CER_PATH%" (
    if exist "%~dp0installer\certs\SecureBytePublisher.cer" set "CER_PATH=%~dp0installer\certs\SecureBytePublisher.cer"
)

if not exist "%CER_PATH%" (
    if "%SILENT_MODE%"=="0" (
        echo [ERROR] Certificate file not found: "%CER_PATH%"
        pause
    )
    exit /b 1
)

:: -------------------------------------------------------------------------
:: 4. Install Certificate into LocalMachine Stores
:: -------------------------------------------------------------------------
if "%SILENT_MODE%"=="0" echo [1/2] Adding certificate to Trusted Root store...
certutil -addstore -f "Root" "%CER_PATH%" >nul 2>&1

if "%SILENT_MODE%"=="0" echo [2/2] Adding certificate to TrustedPublisher store...
certutil -addstore -f "TrustedPublisher" "%CER_PATH%" >nul 2>&1

:: -------------------------------------------------------------------------
:: 5. Verify Installation
:: -------------------------------------------------------------------------
certutil -verifystore "Root" "Secure Byte Security Systems" >nul 2>&1
if %errorlevel% equ 0 (
    if "%SILENT_MODE%"=="0" (
        echo.
        echo ======================================================================
        echo  [OK] Publisher certificate successfully installed and verified.
        echo ======================================================================
        timeout /t 2 >nul 2>&1
    )
    exit /b 0
) else (
    if "%SILENT_MODE%"=="0" (
        echo.
        echo [WARN] Certificate registration completed with warning code: %errorlevel%
    )
    exit /b 0
)
