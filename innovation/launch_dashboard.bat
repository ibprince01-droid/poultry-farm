@echo off
title Poultry Farm Live Oracle Dashboard
echo Starting Poultry Farm Live Oracle Dashboard on http://localhost:8085/ ...
start "" http://localhost:8085/
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0start_dashboard.ps1"
pause
