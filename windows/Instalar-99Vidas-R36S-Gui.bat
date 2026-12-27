@echo off
rem 99Vidas no R36S - instalador com janela (Windows Forms). Duplo clique neste arquivo.
setlocal
cd /d "%~dp0"
start "" powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File "%~dp0Instalar-99Vidas-R36S-Gui.ps1"
endlocal
