@echo off
cd /d "%~dp0"
set SteamAppId=3585490
set SteamGameId=3585490
Standard_Procedures.exe --xr-mode on --rendering-driver vulkan --log-file spvr.log
