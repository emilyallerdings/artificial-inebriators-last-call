@echo off
rem For a copy made with "git clone": gets the newest version from GitHub, prepares it, starts the game.
rem Your own changes are never thrown away: if they get in the way, the update is skipped and the game starts as it is.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\release\play.ps1" %*
if errorlevel 1 pause
