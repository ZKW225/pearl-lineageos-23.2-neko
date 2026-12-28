@echo off
setlocal EnableExtensions
cd /d "%~dp0"

set "CLEAN=0"
set "NOREBOOT=0"
set "FORCE=0"

:parse
if "%~1"=="" goto :parsed
if /I "%~1"=="--clean" set "CLEAN=1"
if /I "%~1"=="--no-reboot" set "NOREBOOT=1"
if /I "%~1"=="--force" set "FORCE=1"
if /I "%~1"=="--help" goto :usage
shift
goto :parse
:parsed

where fastboot >nul 2>nul || (echo ERROR: fastboot not found in PATH. & goto :fail)

for %%F in (boot.img vendor_boot.img dtbo.img vbmeta.img vbmeta_system.img vbmeta_vendor.img super_empty.img system.img system_ext.img product.img vendor.img odm.img vendor_dlkm.img odm_dlkm.img) do (
  if not exist "%%F" (echo ERROR: missing image %%F & goto :fail)
)

echo === Checking fastboot device ===
fastboot devices | findstr /R "." >nul || (echo ERROR: no fastboot device found. Boot the phone into fastboot mode. & goto :fail)
fastboot getvar is-userspace 2>&1 | findstr /C:"is-userspace: yes" >nul
if not errorlevel 1 (
  echo Device is in fastbootd; rebooting to bootloader...
  fastboot reboot bootloader
  timeout /t 5 /nobreak >nul
)

echo === 1/3 Flashing bootloader-stage images ===
for %%F in (boot vendor_boot dtbo vbmeta) do (
  fastboot flash %%F %%F.img || goto :fail
)
fastboot flash vbmeta_system vbmeta_system.img
if errorlevel 1 echo WARNING: vbmeta_system was not flashed, continuing.
fastboot flash vbmeta_vendor vbmeta_vendor.img
if errorlevel 1 echo WARNING: vbmeta_vendor was not flashed, continuing.

echo === 2/3 Rebooting into fastbootd ===
fastboot reboot fastboot || goto :fail
set /a WAIT=0
:waitfastbootd
set /a WAIT+=1
if %WAIT% GTR 60 (echo ERROR: device did not enter fastbootd. & goto :fail)
timeout /t 2 /nobreak >nul
fastboot getvar is-userspace 2>&1 | findstr /C:"is-userspace: yes" >nul
if errorlevel 1 goto :waitfastbootd

echo === 3/3 Resetting super and flashing logical partitions ===
fastboot wipe-super super_empty.img || goto :fail
for %%F in (system system_ext product vendor odm vendor_dlkm odm_dlkm) do (
  fastboot flash %%F %%F.img || goto :fail
)

if "%CLEAN%"=="1" (
  echo === 4/4 Clean install: erasing user data ===
  fastboot erase userdata
  fastboot erase metadata
  echo.
  echo NEXT STEP: Lineage recovery will open. Choose "Factory data reset" and confirm.
  if "%NOREBOOT%"=="0" fastboot reboot recovery
) else (
  echo.
  echo User data was NOT erased.
  echo If coming from stock or another ROM, boot Lineage recovery and choose "Factory data reset".
  if "%NOREBOOT%"=="0" fastboot reboot
)
echo Done.
goto :eof

:usage
echo Usage:
echo   flash_all.bat              flash and keep user data
echo   flash_all.bat --clean      flash, erase userdata/metadata, reboot to recovery
echo   flash_all.bat --no-reboot  flash without rebooting
echo   flash_all.bat --force      allow a non-pearl product string
echo   flash_all.bat --help
goto :eof

:fail
echo.
echo Flashing failed. Check the message above and retry.
exit /b 1
