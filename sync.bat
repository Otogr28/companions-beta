@echo off
REM Double-click this file to sync the Custom Companions beta modpack.
REM It just runs sync.ps1 with PowerShell, bypassing the execution-policy prompt.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0sync.ps1" %*
