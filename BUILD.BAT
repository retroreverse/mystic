@echo off
rem Build Mystic BBS v1.05 (MYSTIC.EXE + MYSTIC.OVR)
rem Requires: Borland Turbo Pascal 7.0 (Oct 5, 1992) on PATH (or set TPC=path\to\TPC.EXE)
set OUTDIR=%1
if .%OUTDIR%==. set OUTDIR=BUILD
set COMP=%TPC%
if .%COMP%==. set COMP=TPC
if not exist %OUTDIR%\NUL mkdir %OUTDIR%
%COMP% /B /L /$G+ /$O+ /E%OUTDIR% /U%OUTDIR%;SRC /ISRC /OSRC SRC\MYSTIC.PAS
if errorlevel 1 goto fail
echo.
echo Build succeeded: %OUTDIR%\MYSTIC.EXE and %OUTDIR%\MYSTIC.OVR
goto done
:fail
echo.
echo Build FAILED. Ensure Borland Turbo Pascal 7.0 (Oct 5, 1992) TPC.EXE is on PATH or set TPC=path\to\TPC.EXE
:done
set OUTDIR=
set COMP=
