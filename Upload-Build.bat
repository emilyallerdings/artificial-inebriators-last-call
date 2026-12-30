@echo off
rem Builds the game on this PC and uploads it for everybody. Normally GitHub does that by itself after every push; this is for when it should be quick.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\release\local.ps1" %*
pause
