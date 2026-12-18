@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0SyncGame.ps1"
if errorlevel 1 (
    pause
    exit /b 1
)
set SteamAppId=3585490
set SteamGameId=3585490
set SPVR_SHARE=1
Standard_Procedures.exe --xr-mode on --rendering-driver vulkan --log-file spvr.log

